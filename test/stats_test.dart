import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/progress_stats.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/services/stats_service.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('period score weights occurrences and excludes future and empty days',
      () {
    final stats = ProgressStats(asOf: DateTime(2026, 10, 7), tasks: [], daily: [
      DailyStats(day: DateTime(2026, 10, 5), scheduled: 1, completed: 1),
      DailyStats(
          day: DateTime(2026, 10, 6), scheduled: 9, completed: 4, missed: 5),
      DailyStats(day: DateTime(2026, 10, 9), scheduled: 100, completed: 100),
    ]);
    final result =
        stats.summarize(StatsRange.forDate(stats.asOf, StatsPeriod.week));
    expect(result.score, 50);
    expect(result.scheduled, 10);
    expect(result.missed, 5);
    expect(result.days.length, 7);
    expect(result.inProgress, isTrue);
    expect(
        stats
            .summarize(StatsRange.forDate(DateTime(2026, 9), StatsPeriod.month))
            .score,
        isNull);
  });
  test('local calendar weeks and leap months have correct boundaries', () {
    final week = StatsRange.forDate(DateTime(2027, 1, 1), StatsPeriod.week);
    expect(week.start, DateTime(2026, 12, 28));
    expect(week.end, DateTime(2027, 1, 4));
    expect(
        StatsRange.forDate(DateTime(2028, 2, 10), StatsPeriod.month)
            .days
            .length,
        29);
    expect(week.contains(week.end), isFalse);
  });
  test(
      'main and side completions are separate; overdue is current not historical',
      () {
    final now = DateTime(2026, 10, 7, 12);
    final stats = ProgressStats(asOf: now, daily: [], tasks: [
      Task(
          id: 1,
          goalId: 1,
          userId: 1,
          title: 'Overdue',
          dueDate: DateTime(2026, 9, 1)),
    ], completions: [
      QuestCompletion(QuestType.main, now),
      QuestCompletion(QuestType.side, now),
      QuestCompletion(QuestType.main, DateTime(2026, 9, 1)),
    ]);
    final result = stats.summarize(StatsRange.forDate(now, StatsPeriod.day));
    expect(result.score, isNull);
    expect(result.mainCompleted, 1);
    expect(result.sideCompleted, 1);
    expect(result.overdue, 1);
  });
  test(
      'completion survives deletion, undo removes count, migration imports existing achievements',
      () async {
    SharedPreferences.setMockInitialValues({});
    final dir = await Directory.systemTemp.createTemp('progrpg_stats_');
    final path = '${dir.path}/stats.db';
    final now = DateTime(2026, 10, 7, 12);
    final db = DatabaseService(databasePath: path)..clock = () => now;
    await db.saveLocalProfile('Darren');
    final goal = await db.createGoal(Goal(
        id: 0, userId: db.currentUserId, title: 'Goals', status: 'active'));
    Future<Task> make(QuestType type) => db.createTask(Task(
        id: 0,
        goalId: goal.id,
        userId: db.currentUserId,
        title: 'Quest',
        questType: type));
    final main = await make(QuestType.main);
    final side = await make(QuestType.side);
    await db.completeTask(main.id);
    await db.completeTask(side.id);
    final range = StatsRange.forDate(now, StatsPeriod.month);
    expect((await StatsService(db).load()).summarize(range).mainCompleted, 1);
    await db.reopenTask(main.id);
    expect((await StatsService(db).load()).summarize(range).mainCompleted, 0);
    await db.completeTask(main.id);
    await db.completeTask(main.id);
    final raw = await db.database;
    await raw.execute('DROP TABLE timer_daily');
    await raw.execute('DROP TABLE timer_sessions');
    await raw.execute('DROP TABLE quest_completions');
    await raw.setVersion(3);
    await raw.close();
    final upgraded = DatabaseService(databasePath: path)..clock = () => now;
    await upgraded.restoreLocalProfile();
    await upgraded.deleteGoal(goal.id);
    final result = (await StatsService(upgraded).load()).summarize(range);
    expect(result.mainCompleted, 1);
    expect(result.sideCompleted, 1);
    expect(result.score, isNull);
    await (await upgraded.database).close();
    await dir.delete(recursive: true);
  });
}
