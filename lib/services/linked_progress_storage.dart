part of 'database_service.dart';

Future<void> _createPlanningTables(DatabaseExecutor db) async {
  // Snapshots survive quest deletion and preserve attribution for ended sessions.
  await db.execute('''CREATE TABLE IF NOT EXISTS timer_quest_links (
    session_id INTEGER PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    task_id INTEGER NOT NULL, title TEXT NOT NULL, tracking TEXT NOT NULL, unit TEXT NOT NULL,
    quest_type TEXT NOT NULL, linked_at TEXT NOT NULL, applied INTEGER NOT NULL DEFAULT 0)''');
  await db.execute('''CREATE TABLE IF NOT EXISTS timer_contributions (
    session_id INTEGER NOT NULL, day TEXT NOT NULL, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    task_id INTEGER NOT NULL, title TEXT NOT NULL, mode TEXT NOT NULL, milliseconds INTEGER NOT NULL,
    amount REAL, unit TEXT NOT NULL, progress_entry_id INTEGER, PRIMARY KEY(session_id, day))''');
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_contribution_task ON timer_contributions(user_id, task_id, day)');
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_milestone_completed ON task_milestones(user_id, done, completed_at)');
  await db.execute('''CREATE TABLE IF NOT EXISTS weekly_targets (
    id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    week_start TEXT NOT NULL, metric TEXT NOT NULL, task_id INTEGER NOT NULL DEFAULT 0,
    title TEXT NOT NULL, unit TEXT NOT NULL, target REAL NOT NULL, revision INTEGER NOT NULL DEFAULT 1,
    UNIQUE(user_id, week_start, metric, task_id))''');
  await db.execute('''CREATE TABLE IF NOT EXISTS weekly_reviews (
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, week_start TEXT NOT NULL,
    wins TEXT NOT NULL, blockers TEXT NOT NULL, next_step TEXT NOT NULL, updated_at TEXT NOT NULL,
    revision INTEGER NOT NULL DEFAULT 1, PRIMARY KEY(user_id, week_start))''');
  await db.execute('''CREATE TABLE IF NOT EXISTS progress_badges (
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, badge TEXT NOT NULL,
    earned_at TEXT NOT NULL, PRIMARY KEY(user_id, badge))''');
}

double? timerUnitMilliseconds(String unit) => Task.timeUnitMilliseconds(unit);

Future<void> _linkTimerQuest(DatabaseExecutor txn, int session, int user,
    int taskId, DateTime now) async {
  final tasks = await txn.query('tasks',
      where: "id = ? AND user_id = ?", whereArgs: [taskId, user]);
  if (tasks.isEmpty ||
      (tasks.single['status'] != 'pending' &&
          !Task.fromJson(tasks.single).isTimerDriven)) {
    throw DatabaseException(
        'Choose a pending quest or a timer-driven target before starting.');
  }
  final task = tasks.single;
  await txn.insert('timer_quest_links', {
    'session_id': session,
    'user_id': user,
    'task_id': taskId,
    'title': task['title'],
    'tracking': task['tracking'],
    'unit': task['unit'],
    'quest_type': task['quest_type'],
    'linked_at': now.toIso8601String(),
    'applied': 0
  });
}

Future<void> _applyTimerQuest(DatabaseService service, DatabaseExecutor txn,
    Map<String, Object?> session, DateTime now) async {
  final links = await txn.query('timer_quest_links',
      where: 'session_id = ? AND user_id = ? AND applied = 0',
      whereArgs: [session['id'], session['user_id']]);
  if (links.isEmpty) return;
  final link = links.single;
  final taskId = link['task_id'] as int, user = link['user_id'] as int;
  final tasks = await txn.query('tasks',
      where: 'id = ? AND user_id = ?', whereArgs: [taskId, user]);
  final task = tasks.isEmpty ? null : tasks.single;
  final divisor = timerUnitMilliseconds(link['unit'] as String);
  final compatible = task != null &&
      link['tracking'] == 'quantity' &&
      divisor != null &&
      task['tracking'] == link['tracking'] &&
      task['unit'] == link['unit'] &&
      task['quest_type'] == link['quest_type'];
  final days = await txn.rawQuery(
      "SELECT day, SUM(milliseconds) AS milliseconds FROM timer_daily WHERE session_id = ? AND user_id = ? AND mode != 'break' GROUP BY day ORDER BY day",
      [session['id'], user]);
  for (final record in days) {
    final ms = record['milliseconds'] as int;
    if (ms <= 0) continue;
    final day = record['day'] as String;
    int? entryId;
    double? amount;
    if (compatible) {
      var scheduled = true;
      if (task['quest_type'] == 'daily') {
        final entries = await txn.query('daily_entries',
            where:
                "task_id = ? AND user_id = ? AND day = ? AND status != 'cancelled' AND tracking = 'quantity' AND unit = ?",
            whereArgs: [taskId, user, day, link['unit']]);
        scheduled = entries.isNotEmpty;
      }
      final measured = ((ms / divisor) * 100).roundToDouble() / 100;
      if (scheduled && measured > 0 && measured <= maxProgressAmount) {
        amount = measured;
        entryId = await txn.insert('progress_entries', {
          'task_id': taskId,
          'user_id': user,
          'amount': amount,
          'day': day,
          'note':
              'Linked ${session['mode']} timer #${session['id']} • active time only',
          'request_key': 'timer:${session['id']}:$day',
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String()
        });
        await _refreshQuantity(service, txn, taskId, day, now);
      }
    }
    await txn.insert('timer_contributions', {
      'session_id': session['id'],
      'day': day,
      'user_id': user,
      'task_id': taskId,
      'title': link['title'],
      'mode': session['mode'],
      'milliseconds': ms,
      'amount': amount,
      'unit': link['unit'],
      'progress_entry_id': entryId
    });
  }
  if (task != null && days.isNotEmpty) {
    final active =
        days.fold<int>(0, (sum, r) => sum + (r['milliseconds'] as int));
    await _appendQuestEvent(
        txn,
        task,
        'timer',
        '${session['mode'].toString().toUpperCase()} session #${session['id']}: ${formatQuantity(active / 60000)} active minutes. Breaks excluded.',
        now);
  }
  await txn.update('timer_quest_links', {'applied': 1},
      where: 'session_id = ?', whereArgs: [session['id']]);
}

extension LinkedProgressStorage on DatabaseService {
  Future<Map<String, Object?>> timerContributionSummary(int sessionId) async =>
      (await (await database).rawQuery(
              'SELECT COALESCE(SUM(milliseconds),0) AS milliseconds, COALESCE(SUM(amount),0) AS amount FROM timer_contributions WHERE session_id = ? AND user_id = ?',
              [sessionId, currentUserId]))
          .single;

  Future<List<Map<String, Object?>>> questEffortSummary(int taskId) async =>
      (await database).rawQuery(
          'SELECT mode, SUM(milliseconds) AS milliseconds, COUNT(DISTINCT session_id) AS sessions FROM timer_contributions WHERE user_id = ? AND task_id = ? GROUP BY mode',
          [currentUserId, taskId]);

  Future<List<Task>> linkableQuests(
      {String search = '',
      int offset = 0,
      bool quantityOnly = false,
      bool pendingOnly = false}) async {
    await reconcileDailyQuests();
    return (await (await database).query('tasks',
            where:
                "user_id = ? AND ${pendingOnly ? "status = 'pending'" : quantityOnly ? "tracking = 'quantity'" : "(status = 'pending' OR (tracking = 'quantity' AND lower(trim(unit)) IN ('minute','minutes','min','mins','hour','hours','hr','hrs')))"} AND instr(lower(title), lower(?)) > 0",
            whereArgs: [currentUserId, search.trim()],
            orderBy: 'id DESC',
            limit: 100,
            offset: offset))
        .map(_taskFromRow)
        .toList();
  }

  Future<Map<String, Object?>?> timerQuestLink(int sessionId) async {
    final rows = await (await database).query('timer_quest_links',
        where: 'session_id = ? AND user_id = ?',
        whereArgs: [sessionId, currentUserId]);
    return rows.isEmpty ? null : rows.single;
  }

  Future<List<Map<String, Object?>>> questTimerContributions(int taskId,
          {int offset = 0}) async =>
      (await database).query('timer_contributions',
          where: 'task_id = ? AND user_id = ?',
          whereArgs: [taskId, currentUserId],
          orderBy: 'day DESC, session_id DESC',
          limit: 100,
          offset: offset);
}
