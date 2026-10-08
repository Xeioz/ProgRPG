import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseService db;
  late GamificationProvider game;
  late TaskProvider tasks;
  late Task task;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = DatabaseService(databasePath: inMemoryDatabasePath);
    await db.saveLocalProfile('Darren');
    final goal = await db.createGoal(
      Goal(id: 0, userId: db.currentUserId, title: 'Project', status: 'active'),
    );
    task = await db.createTask(
      Task(id: 0, goalId: goal.id, userId: db.currentUserId, title: 'Study'),
    );
    game = GamificationProvider(db);
    await game.ready;
    tasks = TaskProvider(
      db,
      game,
      scheduleReminder: (_) async {},
      cancelReminder: (_) async {},
    );
  });
  tearDown(() async {
    tasks.dispose();
    game.dispose();
    await (await db.database).close();
  });

  test('750 XP is halfway through level two', () async {
    await (await db.database).rawUpdate('UPDATE player_state SET xp = 750');
    await game.reload();
    expect(game.level, 2);
    expect(game.levelProgress, .5);
  });
  test('short-deadline creation alerts once; title edits do not replay it',
      () async {
    final now = DateTime(2026, 10, 8, 12);
    db.clock = () => now;
    final immediate = <Task>[];
    final scheduled = <Task>[];
    tasks.dispose();
    tasks = TaskProvider(db, game,
        scheduleReminder: (t) async {
          scheduled.add(t);
        },
        cancelReminder: (_) async {},
        notifyTaskCreated: (_) async {},
        notifyDueSoon: (t) async {
          immediate.add(t);
        });
    expect(
        await tasks.createTask(
            goalId: task.goalId,
            title: 'Soon',
            dueDate: now.add(const Duration(minutes: 15))),
        true);
    expect(immediate.length, 1);
    expect(scheduled, isEmpty);
    final soon = (await db.getTasks()).firstWhere((t) => t.title == 'Soon');
    expect(soon.reminderAt, now);
    await tasks.updateTask(soon.copyWith(title: 'Renamed'));
    await tasks.refreshCurrentTasks();
    expect(immediate.length, 1);
    expect(
        await tasks.createTask(
            goalId: task.goalId,
            title: 'Later',
            dueDate: now.add(const Duration(hours: 1))),
        true);
    expect(immediate.length, 1);
    expect(scheduled.last.reminderAt, now.add(const Duration(minutes: 45)));
  });
  test('completion, reward and undo are consistent', () async {
    expect(await tasks.toggleTaskStatus(task), isTrue);
    expect(game.xp, 75);
    expect(game.gold, 120);
    expect((await db.getGoals()).single.progressPercentage, 100);
    expect(await tasks.toggleTaskStatus((await db.getTasks()).single), isTrue);
    expect(game.xp, 0);
    expect(game.gold, 0);
    expect((await db.getGoals()).single.progressPercentage, 0);
  });
  test('history failure rolls back status and rewards', () async {
    await (await db.database).execute(
      "CREATE TRIGGER fail_snapshot BEFORE INSERT ON progress_history BEGIN SELECT RAISE(ABORT, 'test failure'); END",
    );
    expect(await tasks.toggleTaskStatus(task), isFalse);
    expect((await db.getTasks()).single.status, TaskStatus.pending);
    expect((await db.getPlayerState())['xp'], 0);
    expect((await db.getPlayerState())['gold'], 0);
  });
  test('simultaneous and stale requests cannot duplicate awards', () async {
    final results = await Future.wait([
      tasks.toggleTaskStatus(task),
      tasks.toggleTaskStatus(task),
    ]);
    expect(results.where((v) => v).length, 1);
    expect(await tasks.toggleTaskStatus(task), isFalse);
    await db.completeTask(task.id);
    expect((await db.getPlayerState())['xp'], 75);
  });
  test('undo uses original award after priority is edited', () async {
    await db.completeTask(task.id);
    await db.updateTask(task.id, task.copyWith(priority: TaskPriority.high));
    final completed = (await db.getTasks()).single;
    expect(completed.status, TaskStatus.completed);
    await db.reopenTask(task.id);
    expect((await db.getPlayerState())['xp'], 0);
    expect((await db.getPlayerState())['gold'], 0);
  });
  test('spent gold cannot be farmed through undo and redo', () async {
    await db.completeTask(task.id);
    expect(await db.buyItem('test_reward', 100), isTrue);
    await db.reopenTask(task.id);
    expect((await db.getPlayerState())['gold'], -100);
    await db.completeTask(task.id);
    expect((await db.getPlayerState())['gold'], 20);
    expect(await db.buyItem('test_reward', 1), isFalse);
  });
  test('clearing deadline persists and cancels reminder', () async {
    final dated = await db.updateTask(
      task.id,
      task.copyWith(dueDate: DateTime.now().add(const Duration(days: 1))),
    );
    final cancelled = <int>[];
    tasks.dispose();
    tasks = TaskProvider(
      db,
      game,
      cancelReminder: (id) async {
        cancelled.add(id);
      },
      scheduleReminder: (_) async {},
    );
    expect(await tasks.updateTask(dated.copyWith(dueDate: null)), isTrue);
    expect((await db.getTasks()).single.dueDate, isNull);
    expect(cancelled, [task.id]);
  });
  test(
    'moving task updates both goals and returns persisted goal ID',
    () async {
      final second = await db.createGoal(
        Goal(id: 0, userId: db.currentUserId, title: 'Other', status: 'active'),
      );
      expect(second.id, greaterThan(0));
      await db.completeTask(task.id);
      await db.updateTask(task.id, task.copyWith(goalId: second.id));
      final goals = await db.getGoals();
      expect(goals.firstWhere((g) => g.id == task.goalId).status, 'active');
      expect(
        goals.firstWhere((g) => g.id == second.id).progressPercentage,
        100,
      );
    },
  );
  test('streak counts dates, undo removes an otherwise empty day', () async {
    await db.completeTask(task.id);
    expect(await db.activityStreak(), 1);
    await db.completeTask(task.id);
    expect(await db.activityStreak(), 1);
    await db.reopenTask(task.id);
    expect(await db.activityStreak(), 0);
  });
  test('notification failure does not reject saved completion', () async {
    tasks.dispose();
    tasks = TaskProvider(
      db,
      game,
      cancelReminder: (_) async => throw StateError('disabled'),
    );
    expect(await tasks.toggleTaskStatus(task), isTrue);
    expect(game.xp, 75);
    expect(tasks.errorMessage, contains('Task saved'));
  });
  test('name change and restoration preserve existing goals', () async {
    final id = db.currentUserId;
    await db.saveLocalProfile('Jet');
    expect(db.currentUserId, id);
    expect((await db.restoreLocalProfile())!['name'], 'Jet');
    expect((await db.getTasks()).length, 1);
    expect((await (await db.database).query('users')).length, 1);
  });
  test(
    'version-one migration preserves records and imports totals only once',
    () async {
      final dir = await Directory.systemTemp.createTemp('progress_migration_');
      final path = '${dir.path}/legacy.db';
      final legacy = DatabaseService(databasePath: path);
      await legacy.saveLocalProfile('Legacy');
      final oldGoal = await legacy.createGoal(
        Goal(
          id: 0,
          userId: legacy.currentUserId,
          title: 'Saved goal',
          status: 'active',
        ),
      );
      final oldDb = await legacy.database;
      await oldDb.execute('DROP TABLE task_rewards');
      await oldDb.execute('DROP TABLE player_state');
      await oldDb.execute('DROP TABLE app_metadata');
      await oldDb.execute('DROP TABLE timer_daily');
      await oldDb.execute('DROP TABLE timer_sessions');
      await oldDb.execute('DROP TABLE quest_completions');
      await oldDb.execute('DROP TABLE daily_entries');
      await oldDb.execute('DROP TABLE reminder_notices');
      await oldDb.execute('ALTER TABLE tasks DROP COLUMN quest_type');
      await oldDb.execute('ALTER TABLE tasks DROP COLUMN occurrence_day');
      await oldDb.execute('ALTER TABLE tasks DROP COLUMN reminder_at');
      await oldDb.setVersion(1);
      await oldDb.close();
      SharedPreferences.setMockInitialValues({
        'auth_user_id': legacy.currentUserId,
        'gam_xp': 750,
        'gam_gold': 140,
        'gam_owned': ['wizard_duck'],
      });
      final upgraded = DatabaseService(databasePath: path);
      await upgraded.restoreLocalProfile();
      expect((await upgraded.getGoals()).single.id, oldGoal.id);
      expect((await upgraded.getPlayerState())['xp'], 750);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('gam_xp', 9000);
      await upgraded.ensurePlayerState();
      expect((await upgraded.getPlayerState())['xp'], 750);
      await (await upgraded.database).close();
      await dir.delete(recursive: true);
    },
  );
  test('creating a task posts a separate confirmation even without a deadline',
      () async {
    final confirmations = <Task>[];
    tasks.dispose();
    tasks = TaskProvider(db, game,
        cancelReminder: (_) async {},
        scheduleReminder: (_) async {}, notifyTaskCreated: (task) async {
      confirmations.add(task);
    });
    expect(await tasks.createTask(goalId: task.goalId, title: 'New quest'),
        isTrue);
    expect(confirmations.single.title, 'New quest');
    expect(confirmations.single.id, greaterThan(0));
  });
  test('notification errors never expose platform details to the user',
      () async {
    tasks.dispose();
    tasks = TaskProvider(db, game,
        cancelReminder: (_) async => throw StateError(
            'Missing type parameter. Private Java stack trace'),
        notifyTaskCreated: (_) async {});
    expect(await tasks.createTask(goalId: task.goalId, title: 'Saved quest'),
        isTrue);
    expect(
        tasks.errorMessage, 'Task saved. Its reminder could not be updated.');
    expect(tasks.errorMessage, isNot(contains('Missing type')));
    expect((await db.getTasks()).any((t) => t.title == 'Saved quest'), isTrue);
  });
}
