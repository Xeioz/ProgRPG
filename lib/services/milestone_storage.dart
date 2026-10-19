part of 'database_service.dart';

Future<void> _createMilestoneTables(DatabaseExecutor db) async {
  await db.execute('''CREATE TABLE IF NOT EXISTS task_milestones (
    id INTEGER PRIMARY KEY AUTOINCREMENT, task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, title TEXT NOT NULL, note TEXT NOT NULL DEFAULT '',
    position INTEGER NOT NULL, done INTEGER NOT NULL DEFAULT 0, revision INTEGER NOT NULL DEFAULT 1,
    completed_at TEXT, request_key TEXT NOT NULL UNIQUE)''');
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_milestone_task ON task_milestones(user_id, task_id, position)');
  await db.execute('''CREATE TABLE IF NOT EXISTS quest_events (
    id INTEGER PRIMARY KEY AUTOINCREMENT, task_id INTEGER NOT NULL, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    kind TEXT NOT NULL, title TEXT NOT NULL, note TEXT NOT NULL, occurred_at TEXT NOT NULL, request_key TEXT UNIQUE)''');
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_quest_events ON quest_events(user_id, task_id, occurred_at, id)');
}

Future<void> _appendQuestEvent(DatabaseExecutor db, Map<String, Object?> task,
    String kind, String note, DateTime now) async {
  await db.insert('quest_events', {
    'task_id': task['id'],
    'user_id': task['user_id'],
    'kind': kind,
    'title': task['title'],
    'note': note,
    'occurred_at': now.toIso8601String()
  });
}

Future<void> _refreshMilestones(DatabaseService service, DatabaseExecutor db,
    int taskId, DateTime now) async {
  final task =
      (await db.query('tasks', where: 'id = ?', whereArgs: [taskId])).single;
  final user = task['user_id'] as int;
  final milestones = await db.query('task_milestones',
      where: 'task_id = ? AND user_id = ?', whereArgs: [taskId, user]);
  final count = milestones.length;
  final doneCount = milestones.where((m) => m['done'] == 1).length;
  final done = count > 0 && count == doneCount;
  final dates = milestones
      .where((m) => m['completed_at'] != null)
      .map((m) => m['completed_at'] as String)
      .toList()
    ..sort();
  final earned = done ? dates.last : now.toIso8601String();
  final rewards = await db.query('progress_rewards',
      where: 'task_id = ? AND user_id = ? AND day = ?',
      whereArgs: [taskId, user, '']);
  final old = rewards.isEmpty ? null : rewards.single;
  if (done != (old?['active'] == 1)) {
    final xp = old?['xp'] as int? ??
        ProgressionPolicy.questXp(task['priority'] as String);
    final gold = old?['gold'] as int? ??
        ProgressionPolicy.legacyGold(task['priority'] as String);
    await db.rawUpdate(
        'UPDATE player_state SET xp = MAX(0, xp + ?), gold = gold + ? WHERE user_id = ?',
        [done ? xp : -xp, done ? gold : -gold, user]);
    await db.insert(
        'progress_rewards',
        {
          'task_id': taskId,
          'user_id': user,
          'day': '',
          'xp': xp,
          'gold': gold,
          'active': done ? 1 : 0,
          'earned_at': earned
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
    if (done && old == null) await _queueQuestFeedback(db, task, '');
    await _unlockLevelRewards(db, user);
  }
  if (done) {
    await db.update('progress_rewards', {'earned_at': earned},
        where: 'task_id = ? AND user_id = ? AND day = ?',
        whereArgs: [taskId, user, '']);
  }
  final changed = {
    ...task,
    'quantity': doneCount.toDouble(),
    'target': count.toDouble(),
    'unit': 'milestones',
    'status': done ? 'completed' : 'pending',
    'completed_at': done ? earned : null,
    'updated_at': now.toIso8601String()
  };
  await db.update(
      'tasks',
      {
        for (final key in [
          'quantity',
          'target',
          'unit',
          'status',
          'completed_at',
          'updated_at'
        ])
          key: changed[key]
      },
      where: 'id = ?',
      whereArgs: [taskId]);
  await db.insert(
      'quest_completions',
      {
        'task_id': taskId,
        'user_id': user,
        'quest_type': 'main',
        'completed_at': done ? earned : null,
        'active': done ? 1 : 0
      },
      conflictAlgorithm: ConflictAlgorithm.replace);
  if ((task['status'] == 'completed') != done) {
    await _appendQuestEvent(
        db,
        changed,
        done ? 'completed' : 'reopened',
        done
            ? 'All milestones completed. Quest completed.'
            : 'Milestone set is unfinished. Quest reopened.',
        now);
  }
  await _syncNotice(db, changed, now);
  await service._recalculateAndRecordGoalProgress(db, task['goal_id'] as int);
}

extension MilestoneStorage on DatabaseService {
  Future<List<Map<String, Object?>>> milestones(int taskId) async =>
      (await database).query('task_milestones',
          where: 'task_id = ? AND user_id = ?',
          whereArgs: [taskId, currentUserId],
          orderBy: 'position, id');
  Future<void> milestoneCommand(int taskId, String action,
      {int? id,
      String title = '',
      String note = '',
      bool? done,
      int? revision,
      int direction = 0,
      String requestKey = ''}) async {
    await ensurePlayerState();
    final now = clock();
    await (await database).transaction((txn) async {
      final tasks = await txn.query('tasks',
          where: 'id = ? AND user_id = ?', whereArgs: [taskId, currentUserId]);
      if (tasks.isEmpty ||
          tasks.single['tracking'] != 'milestones' ||
          tasks.single['quest_type'] != 'main') {
        throw DatabaseException('This Main milestone quest no longer exists.');
      }
      final task = tasks.single;
      final rows = await txn.query('task_milestones',
          where: 'task_id = ? AND user_id = ?',
          whereArgs: [taskId, currentUserId],
          orderBy: 'position, id');
      final matching = rows.where((r) => r['id'] == id).toList();
      if (action != 'add' &&
          (matching.isEmpty ||
              (revision != null && matching.single['revision'] != revision))) {
        throw DatabaseException('This milestone changed. Refresh and retry.');
      }
      var event = '';
      if (action == 'add' || action == 'edit') {
        if (title.trim().isEmpty ||
            title.trim().length > 100 ||
            note.length > 1000) {
          throw DatabaseException(
              'Use a title of 1–100 characters and a note up to 1000 characters.');
        }
      }
      switch (action) {
        case 'add':
          if (requestKey.isEmpty || requestKey.length > 100) {
            throw DatabaseException('Invalid milestone request.');
          }
          final duplicate = await txn.query('task_milestones',
              where: 'request_key = ?', whereArgs: [requestKey]);
          if (duplicate.isNotEmpty) {
            if (duplicate.single['task_id'] != taskId ||
                duplicate.single['user_id'] != currentUserId ||
                duplicate.single['title'] != title.trim() ||
                duplicate.single['note'] != note.trim()) {
              throw DatabaseException(
                  'This request was already saved. Refresh and retry.');
            }
            return;
          }
          if (rows.length >= 50) {
            throw DatabaseException('Use up to 50 milestones per quest.');
          }
          await txn.insert('task_milestones', {
            'task_id': taskId,
            'user_id': currentUserId,
            'title': title.trim(),
            'note': note.trim(),
            'position': rows.isEmpty ? 0 : (rows.last['position'] as int) + 1,
            'request_key': requestKey
          });
          event = 'Added milestone: ${title.trim()}';
        case 'edit':
          await txn.update(
              'task_milestones',
              {
                'title': title.trim(),
                'note': note.trim(),
                'revision': (matching.single['revision'] as int) + 1
              },
              where: 'id = ?',
              whereArgs: [id]);
          event = 'Updated milestone: ${title.trim()}';
        case 'toggle':
          if (done == null) {
            throw DatabaseException('Choose a milestone state.');
          }
          if ((matching.single['done'] == 1) == done) return;
          await txn.update(
              'task_milestones',
              {
                'done': done ? 1 : 0,
                'completed_at': done ? now.toIso8601String() : null,
                'revision': (matching.single['revision'] as int) + 1
              },
              where: 'id = ?',
              whereArgs: [id]);
          event =
              '${done ? 'Completed' : 'Reopened'} milestone: ${matching.single['title']}';
        case 'delete':
          await txn.delete('task_milestones', where: 'id = ?', whereArgs: [id]);
          event = 'Deleted milestone: ${matching.single['title']}';
        case 'move':
          if (direction != 1 && direction != -1) {
            throw DatabaseException('Invalid milestone order.');
          }
          final index = rows.indexWhere((r) => r['id'] == id),
              next = rows.indexWhere((r) => r['id'] == id) + direction;
          if (next < 0 || next >= rows.length) return;
          await txn.update(
              'task_milestones',
              {
                'position': rows[next]['position'],
                'revision': (rows[index]['revision'] as int) + 1
              },
              where: 'id = ?',
              whereArgs: [id]);
          await txn.update(
              'task_milestones',
              {
                'position': rows[index]['position'],
                'revision': (rows[next]['revision'] as int) + 1
              },
              where: 'id = ?',
              whereArgs: [rows[next]['id']]);
          event = 'Reordered milestone: ${matching.single['title']}';
        default:
          throw DatabaseException('Unsupported milestone action.');
      }
      await _appendQuestEvent(txn, task, 'milestone_$action', event, now);
      await _refreshMilestones(this, txn, taskId, now);
    });
  }

  Future<void> addQuestNote(int taskId, String note, String key) async {
    if (note.trim().isEmpty ||
        note.length > 1000 ||
        key.isEmpty ||
        key.length > 100) {
      throw DatabaseException('Use a note of 1–1000 characters.');
    }
    await (await database).transaction((txn) async {
      final tasks = await txn.query('tasks',
          where: 'id = ? AND user_id = ?', whereArgs: [taskId, currentUserId]);
      if (tasks.isEmpty) {
        throw DatabaseException('This quest no longer exists.');
      }
      final existing = await txn
          .query('quest_events', where: 'request_key = ?', whereArgs: [key]);
      if (existing.isNotEmpty) {
        if (existing.single['task_id'] != taskId ||
            existing.single['user_id'] != currentUserId ||
            existing.single['note'] != note.trim()) {
          throw DatabaseException(
              'This note was already saved. Refresh and retry.');
        }
        return;
      }
      await txn.insert('quest_events', {
        'task_id': taskId,
        'user_id': currentUserId,
        'kind': 'note',
        'title': tasks.single['title'],
        'note': note.trim(),
        'occurred_at': clock().toIso8601String(),
        'request_key': key
      });
    });
  }

  Future<List<Map<String, Object?>>> questTimeline(int taskId,
          {int offset = 0}) async =>
      (await database).rawQuery('''
    SELECT id, 'progress' AS kind, day || 'T12:00:00.000' AS occurred_at, day, amount, note, revision, updated_at, request_key
    FROM progress_entries WHERE user_id = ? AND task_id = ?
    UNION ALL SELECT id, kind, occurred_at, substr(occurred_at,1,10) AS day, NULL AS amount, note, NULL AS revision, NULL AS updated_at, request_key
    FROM quest_events WHERE user_id = ? AND task_id = ?
    ORDER BY occurred_at DESC, id DESC LIMIT 200 OFFSET ?''',
          [currentUserId, taskId, currentUserId, taskId, offset]);

  Future<List<Task>> calendarQuests(DateTime month,
      {bool completed = false, QuestType? type}) async {
    final start = DateTime(month.year, month.month),
        end = DateTime(month.year, month.month + 1);
    final rows = await (await database).rawQuery(
        '''SELECT * FROM tasks WHERE user_id = ? AND quest_type != 'daily'
      ${completed ? '' : "AND status = 'pending'"} ${type == null ? '' : 'AND quest_type = ?'}
      AND due_date IS NOT NULL AND julianday(due_date) >= julianday(?) AND julianday(due_date) < julianday(?) ORDER BY due_date, id''',
        [
          currentUserId,
          if (type != null) type.name,
          start.subtract(const Duration(days: 2)).toIso8601String(),
          end.add(const Duration(days: 2)).toIso8601String()
        ]);
    return rows.map(_taskFromRow).where((t) {
      final d = t.dueDate!.toLocal();
      return !d.isBefore(start) && d.isBefore(end);
    }).toList();
  }

  Future<List<Task>> unscheduledQuests(
          {bool completed = false, QuestType? type, int offset = 0}) async =>
      (await (await database).query('tasks',
              where:
                  "user_id = ? AND quest_type != 'daily' AND due_date IS NULL ${completed ? '' : "AND status = 'pending'"} ${type == null ? '' : 'AND quest_type = ?'}",
              whereArgs: [currentUserId, if (type != null) type.name],
              orderBy: 'id DESC',
              limit: 200,
              offset: offset))
          .map(_taskFromRow)
          .toList();
}
