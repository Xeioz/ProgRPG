part of 'database_service.dart';

Future<void> _createQuestStatistics(DatabaseExecutor db) async {
  // No task FK: deleting a completed quest must not erase its achievement.
  await db.execute('''CREATE TABLE quest_completions (
    task_id INTEGER PRIMARY KEY, user_id INTEGER NOT NULL,
    quest_type TEXT NOT NULL, completed_at TEXT, active INTEGER NOT NULL)''');
  await db.execute(
      'CREATE INDEX idx_completion_user ON quest_completions(user_id, active)');
  await db.execute('''INSERT INTO quest_completions
    (task_id, user_id, quest_type, completed_at, active)
    SELECT id, user_id, quest_type, completed_at, 1 FROM tasks
    WHERE quest_type != 'daily' AND status = 'completed' AND completed_at IS NOT NULL''');
}

extension QuestStatistics on DatabaseService {
  Future<List<Map<String, Object?>>> questCompletions(
          {DateTime? start, DateTime? end}) async =>
      (await database).query('quest_completions',
          where:
              "user_id = ? AND active = 1 AND completed_at IS NOT NULL ${start == null ? '' : 'AND completed_at >= ?'} ${end == null ? '' : 'AND completed_at < ?'}",
          whereArgs: [
            currentUserId,
            if (start != null) start.toIso8601String(),
            if (end != null) end.toIso8601String()
          ]);
}
