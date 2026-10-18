import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseService db;
  late DateTime now;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 10, 18, 12);
    db = DatabaseService(databasePath: inMemoryDatabasePath)..clock = () => now;
    await db.saveLocalProfile('Focus tester');
  });
  tearDown(() async => (await db.database).close());

  test(
      'new Focus defaults to interruption sensitive and recovers paused without time away',
      () async {
    final session = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 30));
    expect(session.strict, isTrue);
    now = now.add(const Duration(hours: 3));
    final recovered = await db.timerCommand(session.id, 'recover');
    expect(recovered.state, 'paused');
    expect(recovered.activeMs, 0);
    expect(recovered.xp, 0);
    await db.timerCommand(session.id, 'resume');
    final ended =
        await db.timerCommand(session.id, 'end', focusDeltaMs: 600000);
    expect(ended.activeMs, 600000);
    expect(ended.xp, 25);
    await db.timerCommand(session.id, 'end');
    expect((await db.getPlayerState())['xp'], 25);
  });

  test('provider stops default Focus on interruption and never auto resumes',
      () async {
    final game = GamificationProvider(db);
    await game.ready;
    final timer =
        TimerProvider(db, game, ticking: false, notices: (_) async {});
    await timer.ready;
    addTearDown(timer.dispose);
    addTearDown(game.dispose);
    await timer.start(TimerMode.focus, target: const Duration(minutes: 30));
    expect(timer.session!.strict, isTrue);
    timer.didChangeAppLifecycleState(AppLifecycleState.inactive);
    await timer.command('tick');
    expect(timer.session!.state, 'paused');
    final pausedMs = timer.session!.activeMs;
    now = now.add(const Duration(hours: 2));
    timer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await timer.command('tick');
    expect(timer.session!.state, 'paused');
    expect(timer.session!.activeMs, pausedMs);
    expect(timer.session!.pendingReward.xp, 0);
    await timer.command('resume');
    expect(timer.session!.state, 'running');
  });

  test('background continuation remains an explicit persisted opt in',
      () async {
    final session = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 30), strict: false);
    now = now.add(const Duration(minutes: 10));
    final recovered = await db.timerCommand(session.id, 'recover');
    expect(recovered.strict, isFalse);
    expect(recovered.state, 'running');
    expect(recovered.activeMs, 600000);
    final ended = await db.timerCommand(session.id, 'end');
    expect(ended.xp, 25);
  });
}
