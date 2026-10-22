import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseService db;
  late Directory directory;
  late int goal;
  var now = DateTime(2026, 10, 22, 12);
  Future<Task> create(
          {QuestType type = QuestType.main,
          TrackingMethod method = TrackingMethod.checkbox}) =>
      db.createTask(Task(
          id: 0,
          goalId: goal,
          userId: db.currentUserId,
          title: 'Major project',
          questType: type,
          tracking: method));
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 10, 22, 12);
    directory = await Directory.systemTemp.createTemp('progrpg-priority-');
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    await db.saveLocalProfile('Darren');
    goal = (await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Projects',
            status: 'active')))
        .id;
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });
  test(
      'manual priority is unique, uses fresh quest values, preserves XP and checks replacement',
      () async {
    final a = await create(), b = await create(type: QuestType.side);
    final xp = (await db.getPlayerState())['xp'];
    await db.pinPriority(a.id);
    await expectLater(db.pinPriority(b.id), throwsA(isA<DatabaseException>()));
    await db.updateTask(a.id, a.copyWith(title: 'Revised project'));
    expect((await db.priorityQuest())!.task.title, 'Revised project');
    now = now.add(const Duration(days: 2));
    expect((await db.priorityQuest())!.task.id, a.id);
    await db.pinPriority(b.id, expectedTaskId: a.id);
    expect((await db.getDashboard())['priority_quest'], isNotNull);
    expect((await db.priorityQuest())!.task.id, b.id);
    await db.unpinPriority();
    expect(await db.priorityQuest(), isNull);
    expect((await db.getPlayerState())['xp'], xp);
  });
  test(
      'milestone completion clears preference even when reopened before reading',
      () async {
    final task = await create(method: TrackingMethod.milestones);
    await db.milestoneCommand(task.id, 'add',
        title: 'First stage', requestKey: 'one');
    await db.milestoneCommand(task.id, 'add',
        title: 'Second stage', requestKey: 'two');
    var stage = (await db.milestones(task.id)).first;
    await db.pinPriority(task.id, milestoneId: stage['id'] as int);
    expect((await db.priorityQuest())!.milestoneTitle, 'First stage');
    await db.milestoneCommand(task.id, 'toggle',
        id: stage['id'] as int, revision: stage['revision'] as int, done: true);
    stage = (await db.milestones(task.id)).first;
    await db.milestoneCommand(task.id, 'toggle',
        id: stage['id'] as int,
        revision: stage['revision'] as int,
        done: false);
    expect(await db.priorityQuest(), isNull);
    await db.pinPriority(task.id, milestoneId: stage['id'] as int);
    await db.deleteTask(task.id);
    expect(await db.priorityQuest(), isNull);
  });
  test(
      'Daily pin expires at midnight and completing/reopening does not restore a pin',
      () async {
    final task = await create(type: QuestType.daily);
    await db.pinPriority(task.id);
    now = now.add(const Duration(days: 1));
    expect(await db.priorityQuest(), isNull);
    final current = (await db.getTask(task.id))!;
    await db.pinPriority(task.id);
    await db.setTaskCompletion(task.id, true,
        expectedDay: current.occurrenceDay);
    await db.setTaskCompletion(task.id, false,
        expectedDay: current.occurrenceDay);
    expect(await db.priorityQuest(), isNull);
  });
  test(
      'backup round trip retains valid pin and safely clears malformed or deleted references',
      () async {
    final task = await create();
    await db.pinPriority(task.id);
    final backup = await db.exportBackup();
    await db.unpinPriority();
    await db.restoreBackup(backup);
    expect((await db.priorityQuest())!.task.id, task.id);
    final sql = await db.database;
    await sql.update('app_metadata', {'value': '{"task_id": [], "day":null}'},
        where: 'key = ?', whereArgs: ['priority_quest_${db.currentUserId}']);
    expect(await db.priorityQuest(), isNull);
    await db.pinPriority(task.id);
    await sql.delete('tasks', where: 'id = ?', whereArgs: [task.id]);
    expect(await db.priorityQuest(), isNull);
  });
}
