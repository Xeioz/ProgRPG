import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  late DatabaseService db;
  late Directory directory;
  late DateTime now;
  late int goal;
  Future<Task> create(String title, QuestType type,
          {TrackingMethod tracking = TrackingMethod.checkbox,
          double target = 1,
          String unit = ''}) =>
      db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal,
          title: title,
          questType: type,
          tracking: tracking,
          target: target,
          unit: unit));
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('progrpg-refinement-');
    now = DateTime(2026, 10, 23, 12);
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
      'Daily history survives midnight and deletion; categories paginate independently',
      () async {
    final daily = await create('Daily snapshot', QuestType.daily);
    final main = await create('Main mission', QuestType.main);
    final side = await create('Side adventure', QuestType.side);
    await db.completeTask(daily.id);
    await db.completeTask(main.id);
    await db.completeTask(side.id);
    now = now.add(const Duration(days: 1));
    expect((await db.getTask(daily.id))!.status, TaskStatus.pending);
    final dailyHistory = await db.completionHistoryPage(QuestType.daily);
    expect(dailyHistory.single['title'], 'Daily snapshot');
    expect(dailyHistory.single['day'], '2026-10-23');
    expect((await db.completionHistoryPage(QuestType.main)).single['title'],
        'Main mission');
    expect((await db.completionHistoryPage(QuestType.side)).single['title'],
        'Side adventure');
    await db.completeTask(daily.id);
    expect(
        (await db.completionHistoryPage(QuestType.daily, limit: 1))
            .single['day'],
        '2026-10-24');
    expect(
        (await db.completionHistoryPage(QuestType.daily, limit: 1, offset: 1))
            .single['day'],
        '2026-10-23');
    await db.deleteTask(daily.id);
    expect((await db.completionHistoryPage(QuestType.daily)).length, 2);
    expect(await db.completionHistoryPage(QuestType.main, offset: 1), isEmpty);
    db.setCurrentUserId(999);
    for (final type in QuestType.values) {
      expect(await db.completionHistoryPage(type), isEmpty);
    }
    db.setCurrentUserId(1);
  });

  test(
      'continuation creates a new record, excludes breaks and does not duplicate old rewards',
      () async {
    final task = await create('Read', QuestType.daily,
        tracking: TrackingMethod.quantity, target: 10, unit: 'minutes');
    final first = await db.startTimer(TimerMode.focus,
        target: linkedQuestDuration(task), taskId: task.id);
    final ended = await db.timerCommand(first.id, 'end', focusDeltaMs: 570000);
    final fresh = (await db.getTask(task.id))!;
    expect(fresh.quantity, 9.5);
    expect(linkedQuestDuration(fresh), const Duration(seconds: 30));
    final firstXp = (await db.getPlayerState())['xp'];
    final second = await db.startTimer(TimerMode.focus,
        target: linkedQuestDuration(fresh), taskId: fresh.id);
    expect(second.id, isNot(first.id));
    expect(second.activeMs, 0);
    await db.timerCommand(second.id, 'tick', focusDeltaMs: 30000);
    expect((await db.getTask(task.id))!.quantity, 10);
    final xpAfter = (await db.getPlayerState())['xp'];
    expect((xpAfter as int) > (firstXp as int), isTrue);
    await db.timerCommand(first.id, 'end', focusDeltaMs: 600000);
    await db.timerCommand(second.id, 'end', focusDeltaMs: 600000);
    expect((await db.getPlayerState())['xp'], xpAfter);
    final records =
        await (await db.database).query('timer_sessions', orderBy: 'id');
    expect(records.length, 2);
    expect(records.first['active_ms'], ended.activeMs);
    expect(records.first['xp'], ended.xp);
  });

  test(
      'automatic target supports fractional hours, completion, capped blocks and non-time units',
      () {
    Task task(double target, double quantity, String unit) => Task(
        id: 1,
        goalId: goal,
        userId: db.currentUserId,
        title: 'Target',
        tracking: TrackingMethod.quantity,
        target: target,
        quantity: quantity,
        unit: unit);
    expect(linkedQuestDuration(task(1, .75, 'hours')),
        const Duration(minutes: 15));
    expect(linkedQuestDuration(task(10, 9.5, 'minutes')),
        const Duration(seconds: 30));
    expect(linkedQuestDuration(task(10, 12, 'minutes')), Duration.zero);
    expect(
        linkedQuestDuration(task(8, 0, 'hours')), const Duration(minutes: 180));
    expect(linkedQuestDuration(task(20, 5, 'pages')), isNull);
  });
}
