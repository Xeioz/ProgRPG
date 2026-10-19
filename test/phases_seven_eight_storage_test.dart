import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late DatabaseService db;
  late int goal;
  late DateTime now;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('progrpg-phases78-');
    now = DateTime(2026, 10, 19, 12);
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    await db.saveLocalProfile('Darren');
    goal = (await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Practice',
            status: 'active')))
        .id;
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });
  Future<Task> create(String unit) => db.createTask(Task(
      id: 0,
      goalId: goal,
      userId: db.currentUserId,
      title: 'Practice',
      tracking: TrackingMethod.quantity,
      unit: unit,
      target: 5));

  test(
      'all supported time units reject manual additions and reserved timer keys',
      () async {
    for (final unit in ['minutes', ' MIN ', 'hour', 'hrs']) {
      final task = await create(unit);
      await expectLater(
          db.saveProgress(
              taskId: task.id,
              amount: 5,
              date: now,
              requestKey: 'manual-${task.id}'),
          throwsA(isA<DatabaseException>()));
      expect(await db.progressEntries(task.id), isEmpty);
    }
    final pages = await create('pages');
    await expectLater(
        db.saveProgress(
            taskId: pages.id, amount: 5, date: now, requestKey: 'timer:fake'),
        throwsA(isA<DatabaseException>()));
    await db.saveProgress(
        taskId: pages.id, amount: 5, date: now, requestKey: 'pages');
    expect((await db.getTask(pages.id))!.quantity, 5);
  });

  test(
      'recorded time can only decrease on original date and cannot be replayed',
      () async {
    final task = await create('minutes');
    final session = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 30), taskId: task.id);
    await db.timerCommand(session.id, 'end', focusDeltaMs: 300000);
    final entry = (await db.progressEntries(task.id)).single;
    final id = entry['id'] as int;
    now = now.add(const Duration(days: 1));
    for (final correction in [(6.0, DateTime(2026, 10, 19)), (4.0, now)]) {
      await expectLater(
          db.saveProgress(
              taskId: task.id,
              amount: correction.$1,
              date: correction.$2,
              requestKey: 'correction',
              entryId: id),
          throwsA(isA<DatabaseException>()));
    }
    await db.saveProgress(
        taskId: task.id,
        amount: 4,
        date: DateTime(2026, 10, 19),
        requestKey: 'correction',
        entryId: id,
        expectedRevision: 1);
    expect((await db.getTask(task.id))!.quantity, 4);
    await db.timerCommand(session.id, 'end');
    expect((await db.getTask(task.id))!.quantity, 4);
    await db.deleteProgress(task.id, id);
    expect((await db.getTask(task.id))!.quantity, 0);
  });

  test(
      'completed time targets accept another linked session without duplicate completion XP',
      () async {
    final task = await create('minutes');
    for (var i = 0; i < 2; i++) {
      final session = await db.startTimer(TimerMode.busy,
          target: const Duration(minutes: 30), taskId: task.id);
      now = now.add(const Duration(minutes: 5));
      await db.timerCommand(session.id, 'end');
      expect((await db.getPlayerState())['xp'], 75);
      expect((await db.linkableQuests()).map((t) => t.id), contains(task.id));
    }
    expect((await db.getTask(task.id))!.quantity, 10);
    await db.inspectBackup(await db.exportBackup());
  });

  test(
      'legacy manual time and XP survive backup restore and are marked in timeline',
      () async {
    final pages = await create('pages');
    await db.saveProgress(
        taskId: pages.id, amount: 5, date: now, requestKey: 'legacy');
    // Simulates an existing pre-update time quest without granting a new write path.
    final database = await db.database;
    await database.update('tasks', {'unit': 'minutes'},
        where: 'id = ?', whereArgs: [pages.id]);
    final backup = await db.exportBackup();
    await db.restoreBackup(backup);
    expect((await db.getPlayerState())['xp'], 75);
    expect((await db.getTask(pages.id))!.quantity, 5);
    expect(
        (await db.questTimeline(pages.id))
            .firstWhere((e) => e['kind'] == 'progress')['request_key'],
        'legacy');
  });

  test(
      'screen-awake policy releases on pause, break, background, page exit and disposal',
      () async {
    final calls = <bool>[];
    final game = GamificationProvider(db);
    await game.ready;
    final timer = TimerProvider(db, game, ticking: false, notices: (_) async {},
        screenAwake: (enabled) async {
      calls.add(enabled);
    });
    await timer.ready;
    await timer.start(TimerMode.focus, target: const Duration(minutes: 30));
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, true);
    await timer.command('pause');
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, false);
    await timer.command('resume');
    await timer.command('break');
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, false);
    await timer.command('resume');
    timer.didChangeAppLifecycleState(AppLifecycleState.inactive);
    await timer.command('tick');
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, false);
    expect(timer.session!.state, 'paused');
    timer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await timer.command('tick');
    expect(timer.session!.state, 'paused');
    await timer.command('resume');
    await timer.setFocusPageVisible(false);
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, false);
    await timer.setFocusPageVisible(true);
    await timer.command('resume');
    await timer.setKeepScreenAwake(false);
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, false);
    await timer.setKeepScreenAwake(true);
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, true);
    timer.dispose();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, false);
    game.dispose();
  });

  test('background continuation remains separate from keeping the screen awake',
      () async {
    final calls = <bool>[];
    final game = GamificationProvider(db);
    await game.ready;
    final timer = TimerProvider(db, game, ticking: false, notices: (_) async {},
        screenAwake: (enabled) async {
      calls.add(enabled);
    });
    await timer.ready;
    await timer.start(TimerMode.focus,
        strict: false, target: const Duration(minutes: 30));
    timer.didChangeAppLifecycleState(AppLifecycleState.paused);
    await timer.command('tick');
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, false);
    expect(timer.session!.state, 'running');
    timer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await timer.command('tick');
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, true);
    await timer.command('end');
    await Future<void>.delayed(Duration.zero);
    expect(calls.last, false);
    timer.dispose();
    game.dispose();
  });
}
