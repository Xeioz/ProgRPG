import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide DatabaseException;
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/notification_service.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/goal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseService db;
  late DateTime now;
  late int goal;
  Future<Task> create({QuestType type = QuestType.daily, DateTime? due}) =>
      db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal,
          title: 'Study',
          questType: type,
          dueDate: due));
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 10, 7, 12);
    db = DatabaseService(databasePath: inMemoryDatabasePath)..clock = () => now;
    await db.saveLocalProfile('Darren');
    goal = (await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Study goals',
            status: 'active')))
        .id;
  });
  tearDown(() async => (await db.database).close());

  test(
      'midnight resets once, preserves completed reward, records missed days offline',
      () async {
    final task = await create();
    await db.setTaskCompletion(task.id, true, expectedDay: task.occurrenceDay);
    expect((await db.dailyStats()).single['score'], 100.0);
    now = DateTime(2026, 10, 10);
    await Future.wait([db.reconcileDailyQuests(), db.reconcileDailyQuests()]);
    final fresh = (await db.getTasks()).single;
    expect(fresh.status, TaskStatus.pending);
    expect(fresh.occurrenceDay, '2026-10-10');
    final rows = await db.dailyStats();
    expect(rows.length, 4);
    expect(rows[1]['missed'], 1);
    expect(rows[2]['missed'], 1);
    expect(rows[3]['completed'], 1);
    expect((await db.getPlayerState())['xp'], 75);
    await db.setTaskCompletion(task.id, true, expectedDay: fresh.occurrenceDay);
    expect((await db.getPlayerState())['xp'], 150);
    await db.setTaskCompletion(task.id, false,
        expectedDay: fresh.occurrenceDay);
    expect((await db.getPlayerState())['xp'], 75);
    expect((await db.dailyStats()).last['completed'], 1);
  });

  test('stale completion cannot complete a new daily occurrence', () async {
    final t = await create();
    now = DateTime(2026, 10, 8);
    await expectLater(
        db.setTaskCompletion(t.id, true, expectedDay: t.occurrenceDay),
        throwsA(isA<DatabaseException>()));
    expect((await db.getTasks()).single.status, TaskStatus.pending);
    expect((await db.getPlayerState())['xp'], 0);
  });

  test('four of five completed gives 80 percent with no double penalty',
      () async {
    for (var i = 0; i < 5; i++) {
      final t = await create();
      if (i < 4) await db.completeTask(t.id);
    }
    now = DateTime(2026, 10, 8);
    final yesterday = (await db.dailyStats()).last;
    expect(yesterday['score'], 80.0);
    expect(yesterday['missed'], 1);
    expect(yesterday['scheduled'], 5);
  });

  test('main and side remain overdue and never enter daily denominator',
      () async {
    await create(type: QuestType.main, due: now.add(const Duration(hours: 1)));
    await create(type: QuestType.side, due: now.add(const Duration(hours: 2)));
    now = DateTime(2026, 10, 9);
    expect(await db.dailyStats(), isEmpty);
    expect(
        (await db.getTasks()).every(
            (t) => t.status == TaskStatus.pending && t.dueDate!.isBefore(now)),
        isTrue);
  });

  test('read badge follows scheduled instant and does not complete quest',
      () async {
    final t = await create(
        type: QuestType.side, due: now.add(const Duration(hours: 1)));
    expect(await db.reminderInbox(), isEmpty);
    expect(t.reminderAt, now.add(const Duration(minutes: 45)));
    now = now.add(const Duration(minutes: 45));
    final notice = (await db.reminderInbox()).single;
    expect(notice['read_at'], isNull);
    await db.readReminder(notice['id'] as int);
    await db.readReminder(notice['id'] as int);
    expect((await db.reminderInbox()).single['read_at'], isNotNull);
    expect((await db.getTasks()).single.status, TaskStatus.pending);
  });

  test('deadline edit and completion cancel future inbox entries', () async {
    final t = await create(
        type: QuestType.main, due: now.add(const Duration(hours: 1)));
    final edited = await db.updateTask(
        t.id, t.copyWith(dueDate: now.add(const Duration(hours: 2))));
    now = now.add(const Duration(minutes: 50));
    expect(await db.reminderInbox(), isEmpty);
    await db.completeTask(edited.id);
    now = now.add(const Duration(hours: 2));
    expect(await db.reminderInbox(), isEmpty);
  });

  test(
      'short deadlines remind at deadline; repeated reads do not move reminder',
      () async {
    final t = await create(
        type: QuestType.main, due: now.add(const Duration(minutes: 10)));
    expect(t.reminderAt, t.dueDate);
    expect(reminderTimeFor(t, now), t.dueDate);
    final normal = await create(
        type: QuestType.side, due: now.add(const Duration(hours: 1)));
    now = now.add(const Duration(minutes: 50));
    expect(reminderTimeFor(normal, now), isNull);
    expect(
        (await db.getTasks()).firstWhere((x) => x.id == normal.id).reminderAt,
        normal.reminderAt);
  });

  test('delete retains past misses, cancels today and stops future recurrence',
      () async {
    final t = await create();
    now = DateTime(2026, 10, 8);
    await db.deleteTask(t.id);
    now = DateTime(2026, 10, 10);
    final stats = await db.dailyStats();
    expect(stats.length, 1);
    expect(stats.single['missed'], 1);
    expect(stats.single['day'], '2026-10-07');
  });

  test('delete goal preserves history and cancels future reminders', () async {
    await create();
    now = DateTime(2026, 10, 8);
    await create(type: QuestType.main, due: now.add(const Duration(hours: 1)));
    await db.deleteGoal(goal);
    now = DateTime(2026, 10, 9);
    expect((await db.dailyStats()).single['missed'], 1);
    expect(await db.reminderInbox(), isEmpty);
  });

  test('completed days still count toward streak after rollover', () async {
    final t = await create();
    await db.completeTask(t.id);
    now = DateTime(2026, 10, 8, 8);
    await db.reconcileDailyQuests();
    expect(await db.activityStreak(now: now), 1);
    await db.completeTask(t.id);
    expect(await db.activityStreak(now: now), 2);
  });

  test('calendar stepping crosses month boundary without duplicate days',
      () async {
    now = DateTime(2026, 10, 31, 23, 59);
    await create();
    now = DateTime(2026, 11, 2);
    expect((await db.dailyStats()).map((r) => r['day']),
        ['2026-11-02', '2026-11-01', '2026-10-31']);
    expect((await db.dailyStats()).length, 3);
  });

  test('version two migration keeps data and starts recurrence today only',
      () async {
    final dir = await Directory.systemTemp.createTemp('progrpg_v2_');
    final old = DatabaseService(databasePath: '${dir.path}/old.db')
      ..clock = () => now;
    await old.saveLocalProfile('Existing');
    final g = await old.createGoal(Goal(
        id: 0, userId: old.currentUserId, title: 'Keep me', status: 'active'));
    await old.createTask(Task(
        id: 0,
        goalId: g.id,
        userId: old.currentUserId,
        title: 'Legacy habit',
        description: 'Daily Habit / Routine'));
    final raw = await old.database;
    await raw.execute('DROP TABLE timer_daily');
    await raw.execute('DROP TABLE timer_sessions');
    await raw.execute('DROP TABLE quest_completions');
    await raw.execute('DROP TABLE daily_entries');
    await raw.execute('DROP TABLE reminder_notices');
    for (final c in ['quest_type', 'occurrence_day', 'reminder_at']) {
      await raw.execute('ALTER TABLE tasks DROP COLUMN $c');
    }
    await raw.setVersion(2);
    await raw.close();
    now = DateTime(2026, 10, 20);
    final upgraded = DatabaseService(databasePath: '${dir.path}/old.db')
      ..clock = () => now;
    await upgraded.restoreLocalProfile();
    final t = (await upgraded.getTasks()).single;
    expect(t.title, 'Legacy habit');
    expect(t.questType, QuestType.daily);
    expect(t.occurrenceDay, '2026-10-20');
    expect((await upgraded.dailyStats()).single['missed'], 0);
    await (await upgraded.database).close();
    await dir.delete(recursive: true);
  });
}
