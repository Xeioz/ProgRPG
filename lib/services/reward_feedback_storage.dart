part of 'database_service.dart';

// Queued inside the first completion's existing reward transaction. Existing
// reward records are the durable receipt, so undo/recompletion cannot enqueue again.
Future<void> _queueQuestFeedback(
    DatabaseExecutor db, Map<String, Object?> task, String day) async {
  await db.insert(
      'app_metadata',
      {
        'key': 'audio.pending:${task['user_id']}:quest:${task['id']}:$day',
        'value': 'quest',
      },
      conflictAlgorithm: ConflictAlgorithm.ignore);
}

extension RewardFeedbackStorage on DatabaseService {
  /// Claim once after committed progress. Quiet startup/restore consumes stale
  /// cues and establishes the level high-water mark without replaying history.
  Future<({bool quest, bool level})> claimRewardFeedback(
      {bool quiet = false}) async {
    final user = currentUserId;
    return (await database).transaction((txn) async {
      final state = (await txn.query('player_state',
              columns: ['xp'], where: 'user_id = ?', whereArgs: [user]))
          .single;
      final level = (state['xp'] as int) ~/ 500 + 1;
      final key = 'audio.level.peak:$user';
      final peaks =
          await txn.query('app_metadata', where: 'key = ?', whereArgs: [key]);
      final peak = peaks.isEmpty
          ? level
          : int.tryParse(peaks.single['value'] as String) ?? level;
      final pending = await txn.query('app_metadata',
          columns: ['key'],
          where: 'key LIKE ?',
          whereArgs: ['audio.pending:$user:%'],
          limit: 1);
      if (pending.isNotEmpty) {
        await txn.delete('app_metadata',
            where: 'key LIKE ?', whereArgs: ['audio.pending:$user:%']);
      }
      if (peaks.isEmpty || level > peak) {
        await txn.insert('app_metadata',
            {'key': key, 'value': '${level > peak ? level : peak}'},
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      return (
        quest: !quiet && pending.isNotEmpty,
        level: !quiet && level > peak
      );
    });
  }
}
