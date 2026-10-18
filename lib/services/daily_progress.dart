part of 'database_service.dart';

String localDay(DateTime time) {
  final d = time.toLocal();
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

DateTime _dailyEnd(DateTime time) {
  final d = time.toLocal();
  return DateTime(d.year, d.month, d.day, 23, 59, 59);
}

DateTime? _reminderInstant(Task task, DateTime now) {
  if (task.questType == QuestType.daily ||
      task.dueDate == null ||
      !task.dueDate!.isAfter(now)) {
    return null;
  }
  final early = task.dueDate!.subtract(const Duration(minutes: 15));
  return early.isAfter(now) ? early : now;
}

Future<void> _createDailyTables(DatabaseExecutor db, DateTime now) async {
  await db.execute(
      "ALTER TABLE tasks ADD COLUMN quest_type TEXT NOT NULL DEFAULT 'main'");
  await db.execute('ALTER TABLE tasks ADD COLUMN occurrence_day TEXT');
  await db.execute('ALTER TABLE tasks ADD COLUMN reminder_at TEXT');
  // Old custom descriptions do not reliably identify recurrence. Only migrate
  // the exact legacy default marker; never guess from a deadline or priority.
  await db.rawUpdate(
      "UPDATE tasks SET quest_type = 'daily', occurrence_day = ? WHERE description = 'Daily Habit / Routine'",
      [localDay(now)]);
  await db.rawUpdate(
      "UPDATE tasks SET quest_type = 'side' WHERE description = 'Personal Skill / Certificate'");
  await db.execute('''CREATE TABLE daily_entries (
    task_id INTEGER NOT NULL, user_id INTEGER NOT NULL, day TEXT NOT NULL,
    title TEXT NOT NULL, status TEXT NOT NULL, completed_at TEXT,
    PRIMARY KEY(task_id, day))''');
  // Deliberately no task FK: deleting a quest must not delete earned history.
  await db.execute(
      'CREATE INDEX idx_daily_user_day ON daily_entries(user_id, day)');
  await db.execute('''CREATE TABLE reminder_notices (
    id INTEGER PRIMARY KEY AUTOINCREMENT, task_id INTEGER NOT NULL,
    user_id INTEGER NOT NULL, title TEXT NOT NULL, due_at TEXT NOT NULL,
    available_at INTEGER NOT NULL, read_at INTEGER, active INTEGER NOT NULL DEFAULT 1)''');
  await db.execute(
      'CREATE INDEX idx_notice_user_time ON reminder_notices(user_id, active, available_at)');
  final rows = await db.query('tasks');
  for (final row in rows) {
    if (row['quest_type'] == 'daily') {
      // An old completion belongs to its original day, not today's score.
      final earned = DateTime.tryParse(row['completed_at']?.toString() ?? '');
      final status = earned != null && localDay(earned) == localDay(now)
          ? 'completed'
          : 'pending';
      await db.update(
          'tasks',
          {
            'status': status,
            'completed_at': status == 'completed' ? row['completed_at'] : null,
            'due_date': _dailyEnd(now).toIso8601String()
          },
          where: 'id = ?',
          whereArgs: [row['id']]);
      await _syncDailyEntry(db, {
        for (final entry in row.entries)
          if (!['tracking', 'target', 'unit', 'quantity'].contains(entry.key))
            entry.key: entry.value,
        'status': status,
        'completed_at': status == 'completed' ? row['completed_at'] : null
      });
      // Retain old reward totals/streak in a historical entry before restarting.
      if (earned != null && localDay(earned) != localDay(now)) {
        await db.insert(
            'daily_entries',
            {
              'task_id': row['id'],
              'user_id': row['user_id'],
              'day': localDay(earned),
              'title': row['title'],
              'status': 'completed',
              'completed_at': row['completed_at']
            },
            conflictAlgorithm: ConflictAlgorithm.ignore);
        await db.delete('task_rewards',
            where: 'task_id = ?', whereArgs: [row['id']]);
      }
    } else {
      final due = DateTime.tryParse(row['due_date']?.toString() ?? '');
      if (due == null || !due.isAfter(now) || row['status'] != 'pending') {
        continue;
      }
      final early = due.subtract(const Duration(minutes: 15));
      final at = early.isAfter(now) ? early : now;
      await db.update('tasks', {'reminder_at': at.toIso8601String()},
          where: 'id = ?', whereArgs: [row['id']]);
      await _syncNotice(db, {...row, 'reminder_at': at.toIso8601String()}, now);
    }
  }
}

Future<void> _syncDailyEntry(
    DatabaseExecutor db, Map<String, Object?> row) async {
  if (row['quest_type'] != 'daily') return;
  await db.insert(
      'daily_entries',
      {
        'task_id': row['id'],
        'user_id': row['user_id'],
        'day': row['occurrence_day'],
        'title': row['title'],
        'status': row['status'],
        'completed_at': row['completed_at'],
        if (row.containsKey('tracking')) 'tracking': row['tracking'],
        if (row.containsKey('target')) 'target': row['target'],
        if (row.containsKey('unit')) 'unit': row['unit'],
        if (row.containsKey('quantity')) 'quantity': row['quantity'],
      },
      conflictAlgorithm: ConflictAlgorithm.replace);
}

Future<void> _cancelDailyEntry(
    DatabaseExecutor db, int id, int user, DateTime now) async {
  await db.update('daily_entries', {'status': 'cancelled'},
      where: "task_id = ? AND user_id = ? AND day = ? AND status = 'pending'",
      whereArgs: [id, user, localDay(now)]);
}

Future<void> _cancelFutureNotices(
    DatabaseExecutor db, int id, int user, DateTime now) async {
  await db.update('reminder_notices', {'active': 0},
      where: 'task_id = ? AND user_id = ? AND available_at > ?',
      whereArgs: [id, user, now.millisecondsSinceEpoch]);
}

Future<void> _syncNotice(
    DatabaseExecutor db, Map<String, Object?> row, DateTime now) async {
  final at = DateTime.tryParse(row['reminder_at']?.toString() ?? '');
  final existing = await db.query('reminder_notices',
      where: 'task_id = ? AND user_id = ? AND active = 1',
      whereArgs: [row['id'], row['user_id']]);
  final valid =
      row['quest_type'] != 'daily' && row['status'] == 'pending' && at != null;
  for (final notice in existing) {
    if ((!valid || notice['due_at'] != row['due_date']) &&
        (notice['available_at'] as int) > now.millisecondsSinceEpoch) {
      await db.update('reminder_notices', {'active': 0},
          where: 'id = ?', whereArgs: [notice['id']]);
    }
  }
  if (!valid) return;
  final matching = existing.where((n) => n['due_at'] == row['due_date']);
  if (matching.isNotEmpty) {
    for (final n in matching) {
      if ((n['available_at'] as int) > now.millisecondsSinceEpoch) {
        await db.update('reminder_notices', {'title': row['title']},
            where: 'id = ?', whereArgs: [n['id']]);
      }
    }
    return;
  }
  if (!at.isAfter(now)) return;
  await db.insert('reminder_notices', {
    'task_id': row['id'],
    'user_id': row['user_id'],
    'title': row['title'],
    'due_at': row['due_date'],
    'available_at': at.millisecondsSinceEpoch
  });
}

// Shared lifecycle operations live on an extension alongside LocalProgress.
extension DailyProgress on DatabaseService {
  /// Transactional catch-up by local calendar dates, not 24-hour durations.
  /// No background process is required while the app is closed.
  Future<void> reconcileDailyQuests() async {
    final db = await database;
    final today = localDay(clock());
    await db.transaction((txn) async {
      final rows = await txn.query('tasks',
          where: "user_id = ? AND quest_type = 'daily' AND occurrence_day < ?",
          whereArgs: [currentUserId, today]);
      final affectedGoals = <int>{};
      for (final row in rows) {
        final batch = txn.batch();
        var day = DateTime.parse(row['occurrence_day'] as String);
        var first = true;
        while (localDay(day).compareTo(today) < 0) {
          batch.insert(
              'daily_entries',
              {
                'task_id': row['id'],
                'user_id': currentUserId,
                'day': localDay(day),
                'title': row['title'],
                'tracking': row['tracking'],
                'target': row['target'],
                'unit': row['unit'],
                'quantity': first ? row['quantity'] : 0.0,
                'status': first && row['status'] == 'completed'
                    ? 'completed'
                    : 'missed',
                'completed_at': first ? row['completed_at'] : null
              },
              conflictAlgorithm: ConflictAlgorithm.ignore);
          batch.rawUpdate(
              "UPDATE daily_entries SET status = 'missed' WHERE task_id = ? AND day = ? AND status = 'pending'",
              [row['id'], localDay(day)]);
          first = false;
          day = DateTime(day.year, day.month, day.day + 1);
        }
        await batch.commit(noResult: true);
        final reset = {
          ...row,
          'quantity': 0.0,
          'status': 'pending',
          'completed_at': null,
          'occurrence_day': today,
          'due_date': _dailyEnd(clock()).toIso8601String(),
          'reminder_at': null,
          'reminder_sent': 0
        };
        await txn.update(
            'tasks',
            {
              'quantity': 0.0,
              'status': 'pending',
              'completed_at': null,
              'occurrence_day': today,
              'due_date': reset['due_date'],
              'reminder_at': null,
              'reminder_sent': 0
            },
            where: 'id = ?',
            whereArgs: [row['id']]);
        // Yesterday's reward stays in player totals; today's award is independent.
        await txn.delete('task_rewards',
            where: 'task_id = ?', whereArgs: [row['id']]);
        await _syncDailyEntry(txn, reset);
        affectedGoals.add(row['goal_id'] as int);
      }
      for (final goal in affectedGoals) {
        await _recalculateAndRecordGoalProgress(txn, goal);
      }
    });
  }

  Future<List<Map<String, Object?>>> dailyStats(
      {String? start, String? end}) async {
    await reconcileDailyQuests();
    return (await database).rawQuery('''SELECT day, COUNT(*) AS scheduled,
      SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) AS completed,
      SUM(CASE WHEN status = 'missed' THEN 1 ELSE 0 END) AS missed,
      100.0 * SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) / COUNT(*) AS score
      FROM daily_entries WHERE user_id = ? AND status != 'cancelled'
      ${start == null ? '' : 'AND day >= ?'} ${end == null ? '' : 'AND day < ?'}
      GROUP BY day ORDER BY day DESC''',
        [currentUserId, if (start != null) start, if (end != null) end]);
  }

  Future<List<Map<String, Object?>>> reminderInbox() async {
    return (await database).query('reminder_notices',
        where: 'user_id = ? AND active = 1 AND available_at <= ?',
        whereArgs: [currentUserId, clock().millisecondsSinceEpoch],
        orderBy: 'available_at DESC, id DESC');
  }

  Future<void> readReminder(int id) async {
    await (await database).update(
        'reminder_notices', {'read_at': clock().millisecondsSinceEpoch},
        where: 'id = ? AND user_id = ? AND available_at <= ?',
        whereArgs: [id, currentUserId, clock().millisecondsSinceEpoch]);
  }
}
