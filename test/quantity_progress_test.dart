import 'package:crypto/crypto.dart';
import 'package:progress_tracker/providers/dashboard_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late DatabaseService db;
  late DateTime now;
  late int goal;
  Future<Task> create({QuestType type = QuestType.main, double target = 10}) =>
      db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal,
          title: 'Reading',
          questType: type,
          tracking: TrackingMethod.quantity,
          target: target,
          unit: 'pages'));
  Future<int> add(Task task, double amount, String key, {DateTime? date}) =>
      db.saveProgress(
          taskId: task.id, amount: amount, date: date ?? now, requestKey: key);
  Future<int> xp() async => (await db.getPlayerState())['xp'] as int;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('progrpg-quantity-');
    now = DateTime(2026, 10, 18, 12);
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    await db.saveLocalProfile('Darren');
    goal = (await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Learning',
            status: 'active')))
        .id;
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });
  test(
      'partial logs, duplicate requests, completion, correction and undo reconcile rewards',
      () async {
    final task = await create();
    final first = await add(task, 3.25, 'first');
    expect(await add(task, 3.25, 'first'), first);
    expect((await db.getTask(task.id))!.quantity, 3.25);
    expect(await xp(), 0);
    final second = await add(task, 6.75, 'second');
    expect((await db.getTask(task.id))!.status, TaskStatus.completed);
    expect(await xp(), 75);
    await db.saveProgress(
        taskId: task.id,
        amount: 5,
        date: now,
        requestKey: 'edit',
        entryId: second);
    expect((await db.getTask(task.id))!.quantity, 8.25);
    expect(await xp(), 0);
    await add(task, 10, 'third');
    expect(await xp(), 75);
    await db.deleteProgress(task.id, first);
    expect(await xp(), 75);
    expect((await db.progressEntries(task.id)).length, 2);
    await expectLater(db.setTaskCompletion(task.id, false),
        throwsA(isA<DatabaseException>()));
  });
  test(
      'concurrent requests award once and target/priority edits cannot farm XP',
      () async {
    final task = await create();
    await Future.wait([add(task, 10, 'same'), add(task, 10, 'same')]);
    expect(await xp(), 75);
    var current = (await db.getTask(task.id))!;
    current = await db.updateTask(task.id, current.copyWith(target: 20));
    expect(current.status, TaskStatus.pending);
    expect(await xp(), 0);
    current = await db.updateTask(
        task.id, current.copyWith(target: 5, priority: TaskPriority.high));
    expect(current.status, TaskStatus.completed);
    expect(await xp(), 75);
    await expectLater(db.updateTask(task.id, current.copyWith(unit: 'hours')),
        throwsA(isA<DatabaseException>()));
  });
  test(
      'daily reset retains partial amounts, historical targets and reversible backdated rewards',
      () async {
    final task = await create(type: QuestType.daily);
    final first = await add(task, 4, 'day1');
    now = DateTime(2026, 10, 19, 12);
    var current = (await db.getTask(task.id))!;
    expect(current.quantity, 0);
    current = await db.updateTask(task.id, current.copyWith(target: 20));
    final database = await db.database;
    final yesterday = (await database.query('daily_entries',
            where: 'task_id = ? AND day = ?',
            whereArgs: [task.id, '2026-10-18']))
        .single;
    expect(yesterday['quantity'], 4);
    expect(yesterday['target'], 10);
    final second =
        await add(current, 6, 'backdate', date: DateTime(2026, 10, 18));
    expect(await xp(), 75);
    expect((await db.getTask(task.id))!.quantity, 0);
    expect((await db.dailyStats()).last['completed'], 1);
    await db.deleteProgress(task.id, second);
    expect(await xp(), 0);
    await db.saveProgress(
        taskId: task.id,
        amount: 10,
        date: DateTime(2026, 10, 18),
        entryId: first,
        requestKey: 'correct');
    expect(await xp(), 75);
    await add(current, 20, 'today');
    expect(await xp(), 150);
    now = DateTime(2026, 10, 22, 12);
    expect((await db.getTask(task.id))!.quantity, 0);
    expect(await xp(), 150);
  });
  test(
      'invalid values, dates, ownership and stale daily sessions do not mutate data',
      () async {
    final task = await create(type: QuestType.daily);
    for (final value in [
      0.0,
      -1.0,
      double.nan,
      double.infinity,
      1.001,
      1000000001.0
    ]) {
      await expectLater(
          add(task, value, '$value'), throwsA(isA<DatabaseException>()));
    }
    await expectLater(
        add(task, 1, 'future', date: now.add(const Duration(days: 1))),
        throwsA(isA<DatabaseException>()));
    await expectLater(
        add(task, 1, 'past', date: now.subtract(const Duration(days: 1))),
        throwsA(isA<DatabaseException>()));
    now = now.add(const Duration(days: 1));
    await expectLater(
        db.saveProgress(
            taskId: task.id,
            amount: 1,
            date: now,
            requestKey: 'stale',
            expectedDay: task.occurrenceDay),
        throwsA(isA<DatabaseException>()));
    expect(await db.progressEntries(task.id), isEmpty);
  });
  test('quantity backup round trip includes history and reward ledger',
      () async {
    final task = await create();
    await add(task, 10, 'finished');
    final backup = await db.exportBackup();
    expect(jsonDecode(jsonDecode(backup)['payload'])['schema'], 10);
    await db.deleteProgress(
        task.id, (await db.progressEntries(task.id)).single['id'] as int);
    await db.restoreBackup(backup);
    expect((await db.getTask(task.id))!.quantity, 10);
    expect(await xp(), 75);
    expect((await db.progressEntries(task.id)).length, 1);
  });
  test(
      'schema 6 database upgrades without resetting checkbox progress or rewards',
      () async {
    final checkbox = await db.createTask(
        Task(id: 0, goalId: goal, userId: db.currentUserId, title: 'Legacy'));
    await db.setTaskCompletion(checkbox.id, true);
    final database = await db.database;
    await database.execute('DROP TABLE progress_entries');
    await database.execute('DROP TABLE progress_rewards');
    for (final table in ['tasks', 'daily_entries']) {
      for (final column in ['tracking', 'target', 'unit', 'quantity']) {
        await database.execute('ALTER TABLE $table DROP COLUMN $column');
      }
    }
    await database.execute('PRAGMA user_version = 6');
    await database.close();
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    final migrated = (await db.getTask(checkbox.id))!;
    expect(migrated.tracking, TrackingMethod.checkbox);
    expect(migrated.status, TaskStatus.completed);
    expect(await xp(), 75);
    expect(
        (await (await db.database).rawQuery('PRAGMA user_version'))
            .single
            .values
            .single,
        10);
    await create();
  });
  test('daily creation is quiet and dashboard preserves quantity fields',
      () async {
    final game = GamificationProvider(db);
    await game.ready;
    var notifications = 0, schedules = 0;
    final provider = TaskProvider(db, game, notifyTaskCreated: (_) async {
      notifications++;
    }, scheduleReminder: (_) async {
      schedules++;
    }, cancelReminder: (_) async {});
    final dashboard = DashboardProvider(db);
    addTearDown(() {
      provider.dispose();
      dashboard.dispose();
      game.dispose();
    });
    expect(
        await provider.createTask(
            goalId: goal,
            title: 'Read',
            questType: QuestType.daily,
            tracking: TrackingMethod.quantity,
            target: 10,
            unit: 'pages'),
        isTrue);
    expect(notifications, 0);
    expect(schedules, 0);
    final quest = provider.tasks.single;
    await add(quest, 4, 'partial');
    await dashboard.fetchDashboard();
    expect(dashboard.upcomingTasks.single.isQuantity, isTrue);
    expect(dashboard.upcomingTasks.single.progressLabel, '4 / 10 pages');
  });
  test(
      'decimal backups validate and stale corrections or changed retries are rejected',
      () async {
    final task = await create(target: .3);
    final id = await add(task, .1, 'fraction1');
    await add(task, .2, 'fraction2');
    await db.inspectBackup(await db.exportBackup());
    await db.saveProgress(
        taskId: task.id,
        amount: .2,
        date: now,
        requestKey: 'correct',
        entryId: id,
        expectedRevision: 1);
    await expectLater(
        db.saveProgress(
            taskId: task.id,
            amount: .3,
            date: now,
            requestKey: 'stale',
            entryId: id,
            expectedRevision: 1),
        throwsA(isA<DatabaseException>()));
    await expectLater(
        add(task, .3, 'fraction2'), throwsA(isA<DatabaseException>()));
    expect((await db.getTask(task.id))!.quantity, .4);
  });
  test('schema 6 backup imports as checkbox data without losing completion XP',
      () async {
    final task = await db.createTask(Task(
        id: 0,
        goalId: goal,
        userId: db.currentUserId,
        title: 'Legacy checkbox'));
    await db.setTaskCompletion(task.id, true);
    final envelope =
        jsonDecode(await db.exportBackup()) as Map<String, dynamic>;
    final payload = jsonDecode(envelope['payload']) as Map<String, dynamic>;
    payload['schema'] = 6;
    final tables = payload['tables'] as Map<String, dynamic>;
    tables.remove('progress_entries');
    tables.remove('progress_rewards');
    for (final table in ['tasks', 'daily_entries']) {
      for (final row in tables[table]) {
        for (final field in ['tracking', 'target', 'unit', 'quantity']) {
          row.remove(field);
        }
      }
    }
    envelope['payload'] = jsonEncode(payload);
    envelope['sha256'] =
        sha256.convert(utf8.encode(envelope['payload'])).toString();
    await db.restoreBackup(jsonEncode(envelope));
    expect((await db.getTask(task.id))!.tracking, TrackingMethod.checkbox);
    expect((await db.getTask(task.id))!.status, TaskStatus.completed);
    expect(await xp(), 75);
  });
}
