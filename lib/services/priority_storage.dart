part of 'database_service.dart';

String _priorityKey(int user) => 'priority_quest_$user';

Future<Map<String, dynamic>?> _reconcilePriority(
    DatabaseExecutor txn, int user, DateTime now) async {
  final rows = await txn
      .query('app_metadata', where: 'key = ?', whereArgs: [_priorityKey(user)]);
  if (rows.isEmpty) return null;
  try {
    final pin =
        jsonDecode(rows.single['value'] as String) as Map<String, dynamic>;
    if (pin['task_id'] is! int ||
        (pin['task_id'] as int) <= 0 ||
        (pin['milestone_id'] != null && pin['milestone_id'] is! int) ||
        (pin['day'] != null && pin['day'] is! String)) {
      throw const FormatException('Invalid priority preference');
    }
    final tasks = await txn.query('tasks',
        where: 'id = ? AND user_id = ? AND status = ?',
        whereArgs: [pin['task_id'], user, 'pending']);
    if (tasks.isNotEmpty) {
      final task = tasks.single;
      final validDay = task['quest_type'] == 'daily'
          ? pin['day'] == localDay(now)
          : pin['day'] == null;
      if (validDay) {
        if (pin['milestone_id'] == null) return pin;
        if (task['tracking'] == 'milestones' &&
            (await txn.query('task_milestones',
                    where:
                        'id = ? AND task_id = ? AND user_id = ? AND done = 0',
                    whereArgs: [pin['milestone_id'], pin['task_id'], user]))
                .isNotEmpty) {
          return pin;
        }
      }
    }
  } on FormatException {
    // Invalid optional preference is cleared; database failures still propagate.
  } on TypeError {
    // Older or malformed JSON may have an incompatible shape.
  }
  await txn.delete('app_metadata',
      where: 'key = ?', whereArgs: [_priorityKey(user)]);
  return null;
}

extension PriorityStorage on DatabaseService {
  Future<PriorityQuest?> priorityQuest() async {
    await reconcileDailyQuests();
    return (await database).transaction((txn) async {
      final pin = await _reconcilePriority(txn, currentUserId, clock());
      if (pin == null) return null;
      final row = (await txn.query('tasks',
              where: 'id = ? AND user_id = ?',
              whereArgs: [pin['task_id'], currentUserId]))
          .single;
      String? title;
      if (pin['milestone_id'] != null) {
        title = (await txn.query('task_milestones',
                where: 'id = ?', whereArgs: [pin['milestone_id']]))
            .single['title'] as String;
      }
      return PriorityQuest(_taskFromRow(row),
          milestoneId: pin['milestone_id'] as int?, milestoneTitle: title);
    });
  }

  Future<void> pinPriority(int taskId,
      {int? milestoneId, int? expectedTaskId, int? expectedMilestoneId}) async {
    await reconcileDailyQuests();
    await (await database).transaction((txn) async {
      final previous = await _reconcilePriority(txn, currentUserId, clock());
      if (previous != null &&
          (previous['task_id'] != expectedTaskId ||
              previous['milestone_id'] != expectedMilestoneId)) {
        throw DatabaseException('Priority changed. Refresh and choose again.');
      }
      final rows = await txn.query('tasks',
          where: 'id = ? AND user_id = ? AND status = ?',
          whereArgs: [taskId, currentUserId, 'pending']);
      if (rows.isEmpty) throw DatabaseException('Choose an unfinished quest.');
      final row = rows.single;
      if (milestoneId != null &&
          (row['tracking'] != 'milestones' ||
              (await txn.query('task_milestones',
                      where:
                          'id = ? AND task_id = ? AND user_id = ? AND done = 0',
                      whereArgs: [milestoneId, taskId, currentUserId]))
                  .isEmpty)) {
        throw DatabaseException('Choose an unfinished milestone.');
      }
      await txn.insert(
          'app_metadata',
          {
            'key': _priorityKey(currentUserId),
            'value': jsonEncode({
              'task_id': taskId,
              'milestone_id': milestoneId,
              'day': row['quest_type'] == 'daily' ? localDay(clock()) : null
            })
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<void> unpinPriority() async => (await database).delete('app_metadata',
      where: 'key = ?', whereArgs: [_priorityKey(currentUserId)]);
}
