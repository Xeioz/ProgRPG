import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide DatabaseException;
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/models/timer_stats.dart';
import 'package:progress_tracker/models/progress_stats.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late DatabaseService db;
  late DateTime now;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('progrpg_timer_');
    now = DateTime(2026, 10, 7, 12);
    db = DatabaseService(databasePath: '${directory.path}/timer.db')
      ..clock = () => now;
    await db.saveLocalProfile('Darren');
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });
  int ms(int minutes) => Duration(minutes: minutes).inMilliseconds;
  Future<TimerSession> start(
          [TimerMode mode = TimerMode.focus, int minutes = 60]) =>
      db.startTimer(mode, target: Duration(minutes: minutes), rewardVersion: 1, strict: true);

  test('Focus checkpoints follow the agreed additive schedule', () {
    final expected = [0, 1, 2, 3, 5, 7, 10, 13, 17, 21, 26, 31, 37];
    for (var i = 0; i < expected.length; i++) {
      final reward = FocusReward.forMilliseconds(ms(i * 5));
      expect(reward.xp, expected[i], reason: '${i * 5} minutes');
      expect(reward.gold, i ~/ 2);
    }
    expect(FocusReward.forMilliseconds(ms(23)).xp, 5);
    expect(FocusReward.forMilliseconds(ms(4)).xp, 0);
  });
  test(
      'break preserves pending rewards; end pays exactly once and new session resets',
      () async {
    final s = await start();
    now = now.add(const Duration(minutes: 23));
    var updated = await db.timerCommand(s.id, 'break',
        focusDeltaMs: ms(23), breakTarget: const Duration(minutes: 5));
    expect(updated.pendingReward.xp, 5);
    expect((await db.getPlayerState())['xp'], 0);
    now = now.add(const Duration(minutes: 10));
    updated = await db.timerCommand(s.id, 'tick');
    expect(updated.state, 'break');
    expect(updated.activeMs, ms(23));
    expect(updated.breakMs, ms(10));
    await db.timerCommand(s.id, 'resume');
    now = now.add(const Duration(minutes: 2));
    updated = await db.timerCommand(s.id, 'end', focusDeltaMs: ms(2));
    expect(updated.xp, 7);
    expect(updated.gold, 2);
    await Future.wait(
        [db.timerCommand(s.id, 'end'), db.timerCommand(s.id, 'end')]);
    expect((await db.getPlayerState())['xp'], 7);
    expect((await db.getPlayerState())['gold'], 2);
    final next = await start();
    expect(next.pendingReward.xp, 0);
    now = now.add(const Duration(minutes: 5));
    expect((await db.timerCommand(next.id, 'end', focusDeltaMs: ms(5))).xp, 1);
  });
  test('Focus recovery never credits time while app was closed', () async {
    final s = await start();
    now = now.add(const Duration(minutes: 5));
    await db.timerCommand(s.id, 'tick', focusDeltaMs: ms(5));
    await (await db.database).close();
    now = now.add(const Duration(hours: 3));
    db = DatabaseService(databasePath: '${directory.path}/timer.db')
      ..clock = () => now;
    final recovered =
        await db.timerCommand((await db.activeTimer())!.id, 'recover');
    expect(recovered.state, 'paused');
    expect(recovered.activeMs, ms(5));
    expect((await db.getPlayerState())['xp'], 0);
    now = now.add(const Duration(minutes: 30));
    final ended = await db.timerCommand(s.id, 'end');
    expect(ended.xp, 1);
    expect(ended.activeMs, ms(5));
  });
  test('countdown clamps delayed ticks and awards only the target duration',
      () async {
    final s = await start(TimerMode.focus, 15);
    now = now.add(const Duration(minutes: 20));
    final done = await db.timerCommand(s.id, 'tick', focusDeltaMs: ms(20));
    expect(done.state, 'completed');
    expect(done.activeMs, ms(15));
    expect(done.xp, 3);
    expect(
        DateTime.parse(
            (await db.timerSessionRecords()).single['ended_at'] as String),
        DateTime(2026, 10, 7, 12, 15));
  });
  test('Busy catches up in background and Open pauses without earning rewards',
      () async {
    final busy = await start(TimerMode.busy, 15);
    now = now.add(const Duration(hours: 2));
    final completed = await db.timerCommand(busy.id, 'recover');
    expect(completed.state, 'completed');
    expect(completed.activeMs, ms(15));
    expect(completed.xp, 0);
    final open = await start(TimerMode.open);
    now = now.add(const Duration(minutes: 23));
    await db.timerCommand(open.id, 'pause');
    now = now.add(const Duration(hours: 2));
    await db.timerCommand(open.id, 'resume');
    now = now.add(const Duration(minutes: 7));
    final done = await db.timerCommand(open.id, 'end');
    expect(done.activeMs, ms(30));
    expect(done.gold, 0);
    expect((await db.getPlayerState())['xp'], 0);
  });
  test('only one active session, including on break, is allowed', () async {
    final s = await start();
    await db.timerCommand(s.id, 'break');
    await expectLater(start(TimerMode.open), throwsA(isA<DatabaseException>()));
    expect((await db.timerSessionRecords()).length, 1);
  });
  test('time is split at local midnight and rewards recorded on end date',
      () async {
    now = DateTime(2026, 10, 7, 23, 50);
    final s = await start();
    now = DateTime(2026, 10, 8, 0, 10);
    await db.timerCommand(s.id, 'break', focusDeltaMs: ms(20));
    now = DateTime(2026, 10, 8, 0, 20);
    await db.timerCommand(s.id, 'end');
    final stats = TimerStats(
        asOf: now,
        times: await db.timerTimeRecords(),
        sessions: await db.timerSessionRecords());
    final yesterday =
        StatsRange.forDate(DateTime(2026, 10, 7), StatsPeriod.day);
    final today = StatsRange.forDate(now, StatsPeriod.day);
    expect(stats.time('focus', yesterday), ms(10));
    expect(stats.time('focus', today), ms(10));
    expect(stats.time('break', today), ms(10));
    expect(stats.paid('xp', yesterday), 0);
    expect(stats.paid('xp', today), 5);
  });
  test('payout and session finalization roll back together when saving fails',
      () async {
    final s = await start();
    now = now.add(const Duration(minutes: 10));
    final raw = await db.database;
    await raw.execute(
        "CREATE TRIGGER fail_payout BEFORE UPDATE ON player_state BEGIN SELECT RAISE(ABORT, 'test failure'); END");
    await expectLater(
        db.timerCommand(s.id, 'end', focusDeltaMs: ms(10)), throwsA(anything));
    expect((await db.activeTimer())!.activeMs, 0);
    expect(await db.timerTimeRecords(), isEmpty);
    await raw.execute('DROP TRIGGER fail_payout');
    await db.timerCommand(s.id, 'end', focusDeltaMs: ms(10));
    expect((await db.getPlayerState())['xp'], 2);
  });
  test('v4 upgrade preserves existing player state', () async {
    await db.ensurePlayerState();
    await (await db.database)
        .rawUpdate('UPDATE player_state SET xp=123,gold=45');
    await (await db.database).close();
    final raw =
        await databaseFactoryFfi.openDatabase('${directory.path}/timer.db');
    await raw.execute('DROP TABLE timer_daily');
    await raw.execute('DROP TABLE timer_sessions');
    await raw.setVersion(4);
    await raw.close();
    db = DatabaseService(databasePath: '${directory.path}/timer.db')
      ..clock = () => now;
    expect(await db.activeTimer(), isNull);
    expect((await db.getPlayerState())['xp'], 123);
    expect((await db.getPlayerState())['gold'], 45);
    expect((await start()).isActive, true);
  });
  test('lifecycle pauses Focus; resuming app does not resume or pay it',
      () async {
    final game = GamificationProvider(db);
    await game.ready;
    final notices = <String>[];
    final timer = TimerProvider(db, game, ticking: false, notices: (s) async {
      notices.add(s?.state ?? 'none');
    });
    await timer.ready;
    await timer.start(TimerMode.focus, target: const Duration(minutes: 30), strict: true);
    timer.didChangeAppLifecycleState(AppLifecycleState.inactive);
    await timer.command('tick');
    expect(timer.session!.state, 'paused');
    timer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await timer.command('tick');
    expect(timer.session!.state, 'paused');
    expect(game.xp, 0);
    await timer.command('end');
    final count = notices.length;
    await timer.command('end');
    expect(notices.length, count);
    timer.dispose();
    game.dispose();
  });
  test(
      'a delayed Focus start on a hidden tab stays paused until explicitly resumed',
      () async {
    final game = GamificationProvider(db);
    await game.ready;
    final timer =
        TimerProvider(db, game, ticking: false, notices: (_) async {});
    await timer.ready;
    await timer.setFocusPageVisible(false);
    await timer.start(TimerMode.focus, target: const Duration(minutes: 30), strict: true);
    expect(timer.session!.state, 'paused');
    expect(await timer.command('resume'), false);
    await timer.setFocusPageVisible(true);
    expect(timer.session!.state, 'paused');
    expect(await timer.command('resume'), true);
    expect(timer.session!.state, 'running');
    await timer.setFocusPageVisible(false);
    expect(timer.session!.state, 'paused');
    expect(game.xp, 0);
    timer.dispose();
    game.dispose();
  });
}
