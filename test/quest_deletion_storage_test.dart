import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseService db;
  late Directory directory;
  late int goal;
  var now = DateTime(2026, 10, 21, 12);
  Future<Task> create(QuestType type, TrackingMethod method) =>
      db.createTask(Task(
          id: 0,
          goalId: goal,
          userId: db.currentUserId,
          title: 'Build a habit',
          questType: type,
          tracking: method,
          target: 2,
          unit: method == TrackingMethod.quantity ? 'pages' : '',
          dueDate: type == QuestType.daily
              ? null
              : now.add(const Duration(days: 3))));
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 10, 21, 12);
    directory = await Directory.systemTemp.createTemp('progrpg-delete-');
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    await db.saveLocalProfile('Darren');
    goal = (await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Quest log',
            status: 'active')))
        .id;
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });

  for (final type in QuestType.values) {
    for (final method in TrackingMethod.values.where(
        (m) => m != TrackingMethod.milestones || type == QuestType.main)) {
      test(
          'delete completed ${type.name}/${method.name} preserves rewards/history and backup',
          () async {
        final task = await create(type, method);
        if (method == TrackingMethod.quantity) {
          await db.saveProgress(
              taskId: task.id, amount: 2, date: now, requestKey: 'amount');
        } else if (method == TrackingMethod.milestones) {
          await db.milestoneCommand(task.id, 'add',
              title: 'Finish', requestKey: 'stage');
          final stage = (await db.milestones(task.id)).single;
          await db.milestoneCommand(task.id, 'toggle',
              id: stage['id'] as int,
              revision: stage['revision'] as int,
              done: true);
        } else {
          await db.setTaskCompletion(task.id, true,
              expectedDay: task.occurrenceDay);
        }
        final before = await db.getPlayerState();
        expect(before['xp'], greaterThan(0));
        final sql = await db.database;
        final events = await sql
            .query('quest_events', where: 'task_id = ?', whereArgs: [task.id]);
        final game = GamificationProvider(db);
        await game.ready;
        final cancellations = <int>[];
        final tasks = TaskProvider(db, game, cancelReminder: (id) async {
          cancellations.add(id);
        });
        await tasks.fetchTasks();
        expect(await tasks.deleteTask(task.id), isTrue);
        expect(cancellations, [task.id]);
        expect(tasks.tasks, isEmpty);
        expect(await db.getTask(task.id), isNull);
        expect((await db.getPlayerState())['xp'], before['xp']);
        expect(
            await sql.query('quest_events',
                where: 'task_id = ?', whereArgs: [task.id]),
            events);
        expect(
            await sql.query('task_milestones',
                where: 'task_id = ?', whereArgs: [task.id]),
            isEmpty);
        if (method == TrackingMethod.quantity) {
          expect(
              await sql.query('progress_entries',
                  where: 'task_id = ?', whereArgs: [task.id]),
              hasLength(1));
        }
        now = now.add(const Duration(days: 2));
        await db.reconcileDailyQuests();
        expect(await db.getTasks(), isEmpty);
        final backup = await db.exportBackup();
        expect((await db.inspectBackup(backup)).questCount, 0);
        await db.restoreBackup(backup);
        expect(await db.getTasks(), isEmpty);
        expect((await db.getPlayerState())['xp'], before['xp']);
        tasks.dispose();
        game.dispose();
      });
    }
  }

  test('pending Daily deletion cancels today without inventing future misses',
      () async {
    final task = await create(QuestType.daily, TrackingMethod.quantity);
    await db.saveProgress(
        taskId: task.id, amount: 1, date: now, requestKey: 'partial');
    await db.deleteTask(task.id);
    final sql = await db.database;
    expect(
        (await sql.query('daily_entries',
                where: 'task_id = ?', whereArgs: [task.id]))
            .single['status'],
        'cancelled');
    now = now.add(const Duration(days: 3));
    await db.reconcileDailyQuests();
    expect(
        await sql
            .query('daily_entries', where: 'task_id = ?', whereArgs: [task.id]),
        hasLength(1));
    expect(
        await sql.query('progress_entries',
            where: 'task_id = ?', whereArgs: [task.id]),
        hasLength(1));
    expect((await db.getPlayerState())['xp'], 0);
  });

  test('future notices cancel; a notification failure does not undo deletion',
      () async {
    final task = await create(QuestType.side, TrackingMethod.checkbox);
    final sql = await db.database;
    expect(
        await sql.query('reminder_notices',
            where: 'task_id = ? AND active = 1', whereArgs: [task.id]),
        isNotEmpty);
    final game = GamificationProvider(db);
    await game.ready;
    var fail = true;
    final tasks = TaskProvider(db, game, cancelReminder: (_) async {
      if (fail) throw StateError('Notification service unavailable');
    });
    expect(await tasks.deleteTask(task.id), isTrue);
    expect(
        tasks.errorMessage, contains('phone reminder could not be cancelled'));
    expect(await db.getTask(task.id), isNull);
    expect(
        await sql.query('reminder_notices',
            where: 'task_id = ? AND active = 1', whereArgs: [task.id]),
        isEmpty);
    fail = false;
    expect(await tasks.deleteTask(task.id), isTrue);
    expect(tasks.errorMessage, isNull);
    tasks.dispose();
    game.dispose();
  });

  test('running, paused and break links block deletion; ended effort survives',
      () async {
    final task = await create(QuestType.main, TrackingMethod.quantity);
    final session = await db.startTimer(TimerMode.open, taskId: task.id);
    await expectLater(
        db.deleteTask(task.id), throwsA(isA<DatabaseException>()));
    await db.timerCommand(session.id, 'pause');
    await expectLater(
        db.deleteTask(task.id), throwsA(isA<DatabaseException>()));
    await db.timerCommand(session.id, 'resume');
    await db.timerCommand(session.id, 'break',
        breakTarget: const Duration(minutes: 5));
    await expectLater(
        db.deleteTask(task.id), throwsA(isA<DatabaseException>()));
    await db.timerCommand(session.id, 'resume');
    now = now.add(const Duration(minutes: 2));
    await db.timerCommand(session.id, 'end');
    await db.deleteTask(task.id);
    expect((await db.questEffortSummary(task.id)).single['milliseconds'],
        greaterThan(0));
    await db.inspectBackup(await db.exportBackup());
    // Missing/already deleted quests are an idempotent success.
    await db.deleteTask(task.id);
  });
}
