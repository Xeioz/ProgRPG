part of 'database_service.dart';

const maxProgressAmount = 1000000000.0;
void _validateAmount(double value) {
  if (!value.isFinite ||
      value <= 0 ||
      value > maxProgressAmount ||
      (value * 100 - (value * 100).round()).abs() > .00001) {
    throw DatabaseException(
        'Enter an amount above zero, up to 1 billion, with at most 2 decimal places.');
  }
}

void _validateTracking(Task task) {
  if (task.isMilestone && task.questType != QuestType.main) {
    throw DatabaseException('Milestones are available for Main quests.');
  }
  if (task.isQuantity) {
    _validateAmount(task.target);
    if (task.unit.trim().isEmpty || task.unit.trim().length > 24) {
      throw DatabaseException('Enter a unit of 1–24 characters.');
    }
  }
}

Future<void> _createQuantityTables(DatabaseExecutor db) async {
  for (final table in ['tasks', 'daily_entries']) {
    final columns = (await db.rawQuery('PRAGMA table_info($table)'))
        .map((c) => c['name'])
        .toSet();
    for (final column in {
      'tracking': "TEXT NOT NULL DEFAULT 'checkbox'",
      'target': 'REAL NOT NULL DEFAULT 1',
      'unit': "TEXT NOT NULL DEFAULT ''",
      'quantity': 'REAL NOT NULL DEFAULT 0'
    }.entries) {
      if (!columns.contains(column.key)) {
        await db.execute(
            'ALTER TABLE $table ADD COLUMN ${column.key} ${column.value}');
      }
    }
  }
  // History deliberately survives quest deletion. User ownership is enforced.
  await db.execute('''CREATE TABLE IF NOT EXISTS progress_entries (
    id INTEGER PRIMARY KEY AUTOINCREMENT, task_id INTEGER NOT NULL,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    amount REAL NOT NULL CHECK(amount > 0 AND amount <= 1000000000),
    day TEXT NOT NULL, note TEXT NOT NULL DEFAULT '', revision INTEGER NOT NULL DEFAULT 1,
    request_key TEXT NOT NULL UNIQUE, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_progress_task_day ON progress_entries(user_id, task_id, day, id)');
  await db.execute('''CREATE TABLE IF NOT EXISTS progress_rewards (
    task_id INTEGER NOT NULL, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    day TEXT NOT NULL, xp INTEGER NOT NULL, gold INTEGER NOT NULL,
    active INTEGER NOT NULL, earned_at TEXT NOT NULL, PRIMARY KEY(task_id, day))''');
}

Future<void> _refreshQuantity(DatabaseService service, DatabaseExecutor db,
    int id, String day, DateTime now) async {
  final row =
      (await db.query('tasks', where: 'id = ?', whereArgs: [id])).single;
  final user = row['user_id'] as int;
  final daily = row['quest_type'] == 'daily';
  Map<String, Object?>? snapshot;
  if (daily) {
    final snapshots = await db.query('daily_entries',
        where: 'task_id = ? AND user_id = ? AND day = ?',
        whereArgs: [id, user, day]);
    if (snapshots.isEmpty || snapshots.single['status'] == 'cancelled') {
      throw DatabaseException('This quest was not scheduled on that date.');
    }
    snapshot = snapshots.single;
  }
  final totals = (await db.rawQuery(
          '''SELECT COALESCE(SUM(amount), 0) AS amount, MAX(day) AS last_day
    FROM progress_entries WHERE task_id = ? AND user_id = ? ${daily ? 'AND day = ?' : ''}''',
          [id, user, if (daily) day]))
      .single;
  final quantity =
      ((totals['amount'] as num).toDouble() * 100).roundToDouble() / 100;
  final target =
      ((daily ? snapshot!['target'] : row['target']) as num).toDouble();
  final done = quantity >= target;
  var earnedDay = daily ? day : totals['last_day'] as String? ?? localDay(now);
  if (done && !daily) {
    final days = await db.rawQuery(
        'SELECT day, SUM(amount) AS amount FROM progress_entries WHERE task_id = ? AND user_id = ? GROUP BY day ORDER BY day',
        [id, user]);
    var running = 0.0;
    for (final entry in days) {
      running += (entry['amount'] as num).toDouble();
      if ((running * 100).roundToDouble() / 100 >= target) {
        earnedDay = entry['day'] as String;
        break;
      }
    }
  }
  final earnedAt = earnedDay == localDay(now)
      ? now.toIso8601String()
      : '${earnedDay}T12:00:00.000';
  final rewardDay = daily ? day : '';
  final rewards = await db.query('progress_rewards',
      where: 'task_id = ? AND user_id = ? AND day = ?',
      whereArgs: [id, user, rewardDay]);
  final old = rewards.isEmpty ? null : rewards.single;
  final active = old?['active'] == 1;
  if (active != done) {
    final xp = old?['xp'] as int? ??
        ProgressionPolicy.questXp(row['priority'] as String);
    final gold = old?['gold'] as int? ??
        ProgressionPolicy.legacyGold(row['priority'] as String);
    await db.rawUpdate(
        'UPDATE player_state SET xp = MAX(0, xp + ?), gold = gold + ? WHERE user_id = ?',
        [done ? xp : -xp, done ? gold : -gold, user]);
    await db.insert(
        'progress_rewards',
        {
          'task_id': id,
          'user_id': user,
          'day': rewardDay,
          'xp': xp,
          'gold': gold,
          'active': done ? 1 : 0,
          'earned_at': earnedAt
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
    if (done && old == null) {
      await _queueQuestFeedback(db, row, daily ? day : '');
    }
    await _unlockLevelRewards(db, user);
  }
  if (done && active) {
    await db.update('progress_rewards', {'earned_at': earnedAt},
        where: 'task_id = ? AND user_id = ? AND day = ?',
        whereArgs: [id, user, rewardDay]);
  }
  if (daily) {
    await db.update(
        'daily_entries',
        {
          'quantity': quantity,
          'status': done
              ? 'completed'
              : day.compareTo(localDay(now)) < 0
                  ? 'missed'
                  : 'pending',
          'completed_at': done ? earnedAt : null
        },
        where: 'task_id = ? AND user_id = ? AND day = ?',
        whereArgs: [id, user, day]);
  } else {
    await db.insert(
        'quest_completions',
        {
          'task_id': id,
          'user_id': user,
          'quest_type': row['quest_type'],
          'completed_at': done ? earnedAt : null,
          'active': done ? 1 : 0
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }
  if (!daily || day == row['occurrence_day']) {
    final changed = {
      ...row,
      'quantity': quantity,
      'status': done ? 'completed' : 'pending',
      'completed_at': done ? earnedAt : null
    };
    await db.update(
        'tasks',
        {
          'quantity': quantity,
          'status': changed['status'],
          'completed_at': changed['completed_at'],
          'updated_at': now.toIso8601String()
        },
        where: 'id = ?',
        whereArgs: [id]);
    await _syncNotice(db, changed, now);
    await service._recalculateAndRecordGoalProgress(db, row['goal_id'] as int);
  }
}

extension QuantityStorage on DatabaseService {
  Future<List<Map<String, Object?>>> progressDaySummaries(
      int taskId, Iterable<String> days) async {
    final unique = days.toSet().toList();
    if (unique.isEmpty) return [];
    return (await database).query('daily_entries',
        where:
            'task_id = ? AND user_id = ? AND day IN (${List.filled(unique.length, '?').join(',')})',
        whereArgs: [taskId, currentUserId, ...unique]);
  }

  Future<List<Map<String, Object?>>> progressEntries(int taskId,
          {int offset = 0}) async =>
      (await database).query('progress_entries',
          where: 'task_id = ? AND user_id = ?',
          whereArgs: [taskId, currentUserId],
          orderBy: 'day DESC, id DESC',
          limit: 200,
          offset: offset);

  Future<int> saveProgress(
      {required int taskId,
      required double amount,
      required DateTime date,
      String note = '',
      required String requestKey,
      int? entryId,
      String? expectedDay,
      int? expectedRevision}) async {
    _validateAmount(amount);
    if (note.length > 1000 || requestKey.isEmpty || requestKey.length > 100) {
      throw DatabaseException('Progress note or request is invalid.');
    }
    if (requestKey.startsWith('timer:')) {
      throw DatabaseException(
          'Timer request keys are reserved for recorded sessions.');
    }
    await reconcileDailyQuests();
    await ensurePlayerState();
    final now = clock();
    final day = localDay(date);
    return (await database).transaction((txn) async {
      final rows = await txn.query('tasks',
          where: 'id = ? AND user_id = ?', whereArgs: [taskId, currentUserId]);
      if (rows.isEmpty || rows.single['tracking'] != 'quantity') {
        throw DatabaseException('This quantity quest no longer exists.');
      }
      final task = rows.single;
      if (expectedDay != null && expectedDay != task['occurrence_day']) {
        throw DatabaseException('A new day has started. Reopen this quest.');
      }
      final createdDay = localDay(DateTime.parse(task['created_at'] as String));
      if (day.compareTo(localDay(now)) > 0 || day.compareTo(createdDay) < 0) {
        throw DatabaseException(
            'Choose a date between quest creation and today.');
      }
      final existing = await txn.query('progress_entries',
          where: entryId == null
              ? 'request_key = ?'
              : 'id = ? AND task_id = ? AND user_id = ?',
          whereArgs: entryId == null
              ? [requestKey]
              : [entryId, taskId, currentUserId]);
      if (entryId == null && existing.isNotEmpty) {
        if (existing.single['task_id'] != taskId ||
            existing.single['user_id'] != currentUserId) {
          throw DatabaseException('Duplicate progress request.');
        }
        if (existing.single['amount'] != amount ||
            existing.single['day'] != day ||
            existing.single['note'] != note.trim()) {
          throw DatabaseException(
              'This request was already saved. Close and refresh the quest before adding another entry.');
        }
        return existing.single['id'] as int;
      }
      if (entryId != null && existing.isEmpty) {
        throw DatabaseException(
            'This entry no longer exists. Refresh and retry.');
      }
      if (entryId != null &&
          expectedRevision != null &&
          existing.single['revision'] != expectedRevision) {
        throw DatabaseException(
            'This entry changed. Close and reopen it before correcting.');
      }
      if (Task.fromJson(task).isTimerDriven) {
        if (entryId == null) {
          throw DatabaseException(
              'Use a linked timer to record time for this quest.');
        }
        if (day != existing.single['day'] ||
            amount > (existing.single['amount'] as num).toDouble()) {
          throw DatabaseException(
              'Recorded time can only be reduced on its original date.');
        }
      }
      final changes = <String, Object?>{
        'revision':
            entryId == null ? 1 : (existing.single['revision'] as int) + 1,
        'amount': amount,
        'day': day,
        'note': note.trim(),
        'updated_at': now.toIso8601String()
      };
      final id = entryId ??
          await txn.insert('progress_entries', {
            ...changes,
            'task_id': taskId,
            'user_id': currentUserId,
            'request_key': requestKey,
            'created_at': now.toIso8601String()
          });
      if (entryId != null) {
        await txn.update('progress_entries', changes,
            where: 'id = ?', whereArgs: [id]);
      }
      if (task['quest_type'] == 'daily' &&
          existing.isNotEmpty &&
          existing.single['day'] != day) {
        await _refreshQuantity(
            this, txn, taskId, existing.single['day'] as String, now);
      }
      await _refreshQuantity(
          this, txn, taskId, task['quest_type'] == 'daily' ? day : '', now);
      return id;
    });
  }

  Future<void> deleteProgress(int taskId, int entryId) async {
    await reconcileDailyQuests();
    await ensurePlayerState();
    final now = clock();
    await (await database).transaction((txn) async {
      final rows = await txn.query('progress_entries',
          where: 'id = ? AND task_id = ? AND user_id = ?',
          whereArgs: [entryId, taskId, currentUserId]);
      if (rows.isEmpty) return;
      final tasks = await txn.query('tasks',
          where: 'id = ? AND user_id = ?', whereArgs: [taskId, currentUserId]);
      if (tasks.isEmpty) {
        throw DatabaseException('This quest no longer exists.');
      }
      await txn
          .delete('progress_entries', where: 'id = ?', whereArgs: [entryId]);
      await _refreshQuantity(
          this,
          txn,
          taskId,
          tasks.single['quest_type'] == 'daily'
              ? rows.single['day'] as String
              : '',
          now);
    });
  }
}
