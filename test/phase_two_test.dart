import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/models/progression_policy.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/stats_service.dart';
import 'package:progress_tracker/models/progress_stats.dart';

class CountedDatabase extends DatabaseService {
  CountedDatabase({super.databasePath});
  int commands = 0;
  @override
  Future<TimerSession> timerCommand(int id, String action,
      {int focusDeltaMs = 0, Duration? breakTarget}) {
    commands++;
    return super.timerCommand(id, action,
        focusDeltaMs: focusDeltaMs, breakTarget: breakTarget);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late CountedDatabase db;
  late DateTime now;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('phase-two-');
    now = DateTime(2026, 1, 1, 12);
    db = CountedDatabase(databasePath: '${directory.path}/test.db')
      ..clock = () => now;
    await db.saveLocalProfile('Hero');
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });

  test(
      'normal Focus recovers across lock and reopen, clamps time and pays once',
      () async {
    final session = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 30), strict: false);
    await (await db.database).close();
    now = now.add(const Duration(hours: 2));
    db = CountedDatabase(databasePath: '${directory.path}/test.db')
      ..clock = () => now;
    final completed = await db.timerCommand(session.id, 'recover');
    expect(completed.state, 'completed');
    expect(completed.activeMs, 1800000);
    expect(completed.xp, 75);
    await db.timerCommand(session.id, 'end');
    expect((await db.getPlayerState())['xp'], 75);
    expect((await db.timerTimeRecords()).single['milliseconds'], 1800000);
  });

  test('120 display pulses produce at most eight checkpoint writes plus pause',
      () async {
    final game = GamificationProvider(db);
    await game.ready;
    final timer =
        TimerProvider(db, game, ticking: false, notices: (_) async {});
    await timer.ready;
    await timer.start(TimerMode.focus,
        target: const Duration(minutes: 30), strict: false);
    final before = db.commands;
    for (var i = 0; i < 120; i++) {
      now = now.add(const Duration(seconds: 1));
      timer.pulse();
      await Future<void>.delayed(const Duration(milliseconds: 3));
    }
    await timer.command('pause');
    expect(db.commands - before, inInclusiveRange(1, 9));
    expect(timer.session!.activeMs, 120000);
    timer.dispose();
    game.dispose();
  });

  test('normal Focus stays running when tabs and lifecycle change', () async {
    final game = GamificationProvider(db);
    await game.ready;
    final timer =
        TimerProvider(db, game, ticking: false, notices: (_) async {});
    await timer.ready;
    await timer.start(TimerMode.focus,
        target: const Duration(minutes: 30), strict: false);
    await timer.setFocusPageVisible(false);
    timer.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 10));
    timer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await timer.command('tick');
    expect(timer.session!.state, 'running');
    expect(timer.session!.activeMs, 600000);
    await timer.command('end');
    expect(game.xp, 25);
    timer.dispose();
    game.dispose();
  });

  test(
      'schema five backups retain their historical rewards and strict behavior',
      () async {
    final session = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 5), rewardVersion: 1, strict: true);
    await db.timerCommand(session.id, 'end', focusDeltaMs: 300000);
    final envelope = jsonDecode(await db.exportBackup());
    final payload = jsonDecode(envelope['payload']);
    payload['schema'] = 5;
    for (final row in payload['tables']['timer_sessions']) {
      row.remove('strict');
      row.remove('reward_version');
    }
    envelope['payload'] = jsonEncode(payload);
    envelope['sha256'] =
        sha256.convert(utf8.encode(envelope['payload'])).toString();
    await db.restoreBackup(jsonEncode(envelope));
    final restored = (await db.timerSessionRecords()).single;
    expect(restored['strict'], 1);
    expect(restored['reward_version'], 1);
    expect(restored['xp'], 1);
    expect((await db.getPlayerState())['xp'], 1);
  });

  test(
      'version five migration preserves an active legacy session and its reward policy',
      () async {
    final session = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 30), rewardVersion: 1, strict: true);
    final sql = await db.database;
    await sql.execute('ALTER TABLE timer_sessions DROP COLUMN strict');
    await sql.execute('ALTER TABLE timer_sessions DROP COLUMN reward_version');
    await sql.execute('PRAGMA user_version = 5');
    await sql.close();
    db = CountedDatabase(databasePath: '${directory.path}/test.db')
      ..clock = () => now;
    final restored = await db.activeTimer();
    expect(restored!.id, session.id);
    expect(restored.strict, isTrue);
    expect(restored.rewardVersion, 1);
    expect((await db.timerCommand(session.id, 'end', focusDeltaMs: 1800000)).xp,
        10);
  });

  test(
      'year-long absence is batched without losing completion or multiplying misses',
      () async {
    final goal = await db.createGoal(Goal(
        id: 0, userId: db.currentUserId, title: 'Habits', status: 'active'));
    for (var i = 0; i < 20; i++) {
      await db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal.id,
          title: 'Habit $i',
          questType: QuestType.daily));
    }
    final first = (await db.getTasks()).first;
    await db.setTaskCompletion(first.id, true);
    now = DateTime(2027, 1, 1, 12);
    final watch = Stopwatch()..start();
    await db.reconcileDailyQuests();
    watch.stop();
    final rows = await db.dailyStats();
    expect(rows.length, 366);
    expect(rows.fold<int>(0, (sum, r) => sum + (r['completed'] as int)), 1);
    expect(rows.fold<int>(0, (sum, r) => sum + (r['missed'] as int)), 7299);
    await db.reconcileDailyQuests();
    expect(await db.dailyStats(), rows);
    // Timing is reported, not asserted against a machine-dependent threshold.
    // ignore: avoid_print
    print(
        '20 daily habits / 365 missed days reconciled in ${watch.elapsedMilliseconds} ms');
    final range = StatsRange.forDate(now, StatsPeriod.week);
    final summary = await StatsService(db).load(range: range);
    expect(summary.daily.length, lessThanOrEqualTo(7));
  });

  test('history pages and task lookup remain bounded and ordered', () async {
    final goal = await db.createGoal(Goal(
        id: 0, userId: db.currentUserId, title: 'Tasks', status: 'active'));
    final sql = await db.database;
    final batch = sql.batch();
    for (var i = 0; i < 125; i++) {
      batch.insert('tasks', {
        'user_id': db.currentUserId,
        'goal_id': goal.id,
        'title': 'Task $i',
        'status': 'completed',
        'priority': 'medium',
        'completed_at': now.toIso8601String(),
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'quest_type': 'main'
      });
    }
    await batch.commit(noResult: true);
    final first = await db.completedTasksPage();
    final second = await db.completedTasksPage(offset: 50);
    expect(first.length, 50);
    expect(second.length, 50);
    expect(
        first
            .map((t) => t.id)
            .toSet()
            .intersection(second.map((t) => t.id).toSet()),
        isEmpty);
    expect((await db.getTask(first.first.id))!.title, first.first.title);
    expect(await db.getTask(9999999), isNull);
  });

  test('new Focus rewards and early titles have explicit boundaries', () {
    expect(ProgressionPolicy.focusXp(299999), 0);
    expect(ProgressionPolicy.focusXp(300000), 12);
    expect(ProgressionPolicy.focusXp(1800000), 75);
    expect(ProgressionPolicy.focusXp(3600000), 150);
    expect(ProgressionPolicy.title(2), 'Habit Initiate');
    expect(ProgressionPolicy.title(5), 'Quest Regular');
  });

  test('backward wall-clock adjustment cannot count an interval twice',
      () async {
    final session = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 30), strict: false);
    now = now.add(const Duration(minutes: 10));
    await db.timerCommand(session.id, 'tick');
    now = now.subtract(const Duration(minutes: 5));
    expect((await db.timerCommand(session.id, 'tick')).activeMs, 600000);
    now = now.add(const Duration(minutes: 5));
    expect((await db.timerCommand(session.id, 'tick')).activeMs, 600000);
    now = now.add(const Duration(minutes: 5));
    expect((await db.timerCommand(session.id, 'end')).activeMs, 900000);
  });

  test('restore reserves deleted quest IDs and keeps later rewards separate',
      () async {
    final goal = await db.createGoal(Goal(
        id: 0, userId: db.currentUserId, title: 'Projects', status: 'active'));
    final archived = await db.createTask(Task(
        id: 0,
        userId: db.currentUserId,
        goalId: goal.id,
        title: 'Archived achievement'));
    await db.setTaskCompletion(archived.id, true);
    await db.deleteTask(archived.id);
    final backup = await db.exportBackup();
    final target = DatabaseService(databasePath: '${directory.path}/import.db')
      ..clock = () => now;
    try {
      await target.saveLocalProfile('New installation');
      await target.restoreBackup(backup);
      final next = await target.createTask(Task(
          id: 0,
          userId: target.currentUserId,
          goalId: goal.id,
          title: 'New achievement'));
      expect(next.id, greaterThan(archived.id));
      await target.setTaskCompletion(next.id, true);
      expect((await target.getPlayerState())['xp'], 150);
      expect((await target.questCompletions()).length, 2);
    } finally {
      await (await target.database).close();
    }
  });
}
