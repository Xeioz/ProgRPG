part of 'database_service.dart';

Future<void> _upgradeRefinements(DatabaseExecutor db) async {
  final tasks = await db.rawQuery('PRAGMA table_info(tasks)');
  if (!tasks.any((c) => c['name'] == 'daily_reminder_minute')) {
    await db
        .execute('ALTER TABLE tasks ADD COLUMN daily_reminder_minute INTEGER');
  }
  final sessions = await db.rawQuery('PRAGMA table_info(timer_sessions)');
  if (!sessions.any((c) => c['name'] == 'activity_open')) {
    await db.execute(
        'ALTER TABLE timer_sessions ADD COLUMN activity_open INTEGER NOT NULL DEFAULT 1');
    // Preserve the old latest-session card without flooding the new saved list
    // with every historical record from earlier prototypes.
    await db.execute(
        'UPDATE timer_sessions SET activity_open = 0 WHERE id NOT IN (SELECT MAX(id) FROM timer_sessions GROUP BY user_id)');
  }
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_saved_activity ON timer_sessions(user_id, activity_open, active, id)');
}

void _validateDailyReminder(Task task) {
  final minute = task.dailyReminderMinute;
  if (minute != null &&
      (minute < 0 || minute > 1439 || task.questType != QuestType.daily)) {
    throw DatabaseException(
        'Daily reminders need a Daily quest and a valid local time.');
  }
}

extension SavedActivityStorage on DatabaseService {
  Future<TimerSession?> timerRecord(int id) async {
    final rows = await (await database).query('timer_sessions',
        where: 'id = ? AND user_id = ?', whereArgs: [id, currentUserId]);
    return rows.isEmpty ? null : TimerSession.fromRow(rows.single);
  }

  Future<int> savedActivityCount() async =>
      Sqflite.firstIntValue(await (await database).rawQuery(
          'SELECT COUNT(*) FROM timer_sessions WHERE user_id = ? AND active = 0 AND activity_open = 1',
          [currentUserId])) ??
      0;

  Future<List<Map<String, Object?>>> savedActivities(
          {int offset = 0, int limit = 20}) async =>
      (await database).rawQuery(
          '''SELECT s.*, COALESCE(NULLIF(s.label, ''), l.title, UPPER(s.mode) || ' activity') AS activity_title,
      l.title AS linked_title FROM timer_sessions s LEFT JOIN timer_quest_links l ON l.session_id = s.id AND l.user_id = s.user_id
      WHERE s.user_id = ? AND s.active = 0 AND s.activity_open = 1 ORDER BY s.id DESC LIMIT ? OFFSET ?''',
          [currentUserId, limit.clamp(1, 100), offset.clamp(0, 1 << 31)]);

  Future<void> setActivitySaved(int id, bool saved) async {
    final changed = await (await database).update(
        'timer_sessions', {'activity_open': saved ? 1 : 0},
        where: 'id = ? AND user_id = ? AND active = 0',
        whereArgs: [id, currentUserId]);
    if (changed != 1) {
      throw DatabaseException(
          'End the session before managing its saved activity.');
    }
  }
}
