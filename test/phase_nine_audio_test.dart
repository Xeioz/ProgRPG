import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/services/app_sounds.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/notification_service.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late DatabaseService db;
  late GamificationProvider game;
  late TaskProvider tasks;
  late DateTime now;
  late int goal;
  final cues = <FeedbackCue>[];
  setUp(() async {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    SharedPreferences.setMockInitialValues({});
    await AppSounds.initialize();
    cues.clear();
    directory = await Directory.systemTemp.createTemp('progrpg-audio-');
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
    game = GamificationProvider(db, feedback: (cue) async {
      cues.add(cue);
    });
    await game.ready;
    tasks = TaskProvider(db, game,
        scheduleReminder: (_) async {}, cancelReminder: (_) async {});
  });
  tearDown(() async {
    tasks.dispose();
    game.dispose();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    debugDefaultTargetPlatformOverride = null;
    binding.defaultBinaryMessenger
        .setMockMethodCallHandler(AppSounds.channel, null);
    await (await db.database).close();
    await directory.delete(recursive: true);
  });
  Future<Task> create(
          {TrackingMethod tracking = TrackingMethod.checkbox,
          QuestType type = QuestType.main,
          String unit = 'pages',
          double target = 5}) =>
      db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal,
          title: 'Practice',
          tracking: tracking,
          questType: type,
          unit: unit,
          target: target));
  Future<void> flush() => Future<void>.delayed(Duration.zero);
  TimerProvider timer() => TimerProvider(db, game,
      ticking: false, notices: (_) async {}, screenAwake: (_) async {});
  Future<void> finishFocus(TimerProvider timer) async {
    await db.timerCommand(timer.session!.id, 'tick', focusDeltaMs: 59900);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await timer.command('tick');
    await flush();
    expect(timer.session!.state, 'completed');
  }

  test(
      'quest cue is first-completion only; duplicate, undo, reload and redo are quiet',
      () async {
    final task = await create();
    expect(await tasks.toggleTaskStatus(task), true);
    await flush();
    expect(cues, [FeedbackCue.quest]);
    expect(await tasks.toggleTaskStatus(task), false);
    await game.reloadWithCelebration();
    await tasks.toggleTaskStatus((await db.getTask(task.id))!);
    await tasks.toggleTaskStatus((await db.getTask(task.id))!);
    await game.reload();
    await flush();
    expect(cues, [FeedbackCue.quest]);
    expect(game.xp, 75);
  });

  test('a new daily occurrence gets a fresh cue without replaying yesterday',
      () async {
    final task = await create(type: QuestType.daily);
    await tasks.toggleTaskStatus(task);
    now = now.add(const Duration(days: 1));
    await db.reconcileDailyQuests();
    await game.reload();
    await tasks.toggleTaskStatus((await db.getTask(task.id))!);
    await flush();
    expect(cues, [FeedbackCue.quest, FeedbackCue.quest]);
  });

  test('quantity partial progress is quiet; threshold completion plays once',
      () async {
    final task = await create(tracking: TrackingMethod.quantity);
    await tasks.saveProgress(task, amount: 2, date: now, requestKey: 'one');
    expect(cues, isEmpty);
    await tasks.saveProgress(task, amount: 3, date: now, requestKey: 'two');
    await tasks.saveProgress(task, amount: 3, date: now, requestKey: 'two');
    await flush();
    expect(cues, [FeedbackCue.quest]);
    final entry = (await db.progressEntries(task.id)).first;
    await tasks.deleteProgress(task, entry['id'] as int);
    await tasks.saveProgress(task, amount: 3, date: now, requestKey: 'three');
    await flush();
    expect(cues, [FeedbackCue.quest]);
  });

  test('milestone cue requires the complete parent, not an individual stage',
      () async {
    final task =
        await create(tracking: TrackingMethod.milestones, unit: 'milestones');
    for (final title in ['A', 'B']) {
      await db.milestoneCommand(task.id, 'add',
          title: title, requestKey: title);
    }
    final stages = await db.milestones(task.id);
    await db.milestoneCommand(task.id, 'toggle',
        id: stages.first['id'] as int, done: true);
    await tasks.refreshTrackedTask(task.id);
    expect(cues, isEmpty);
    await db.milestoneCommand(task.id, 'toggle',
        id: stages.last['id'] as int, done: true);
    await tasks.refreshTrackedTask(task.id);
    await flush();
    expect(cues, [FeedbackCue.quest]);
  });

  test(
      'level-up wins over quest cue; crossing the same level again stays quiet',
      () async {
    await (await db.database).update('player_state', {'xp': 490});
    await game.reload();
    final task = await create();
    await tasks.toggleTaskStatus(task);
    await flush();
    expect(cues, [FeedbackCue.level]);
    await tasks.toggleTaskStatus((await db.getTask(task.id))!);
    await tasks.toggleTaskStatus((await db.getTask(task.id))!);
    await flush();
    expect(cues, [FeedbackCue.level]);
  });

  test(
      'muting level-up falls back to quest; muted completions do not replay when enabled',
      () async {
    await (await db.database).update('player_state', {'xp': 490});
    await game.reload();
    await AppSounds.setFeedback(FeedbackCue.level, false);
    await tasks.toggleTaskStatus(await create());
    await flush();
    expect(cues, [FeedbackCue.quest]);
    await AppSounds.setFeedback(FeedbackCue.quest, false);
    await tasks.toggleTaskStatus(await create());
    await AppSounds.setFeedback(FeedbackCue.quest, true);
    await game.reloadWithCelebration();
    await flush();
    expect(cues, [FeedbackCue.quest]);
  });

  test('failed completion rolls back pending sound along with progress',
      () async {
    final task = await create();
    await (await db.database).execute(
        "CREATE TRIGGER fail_audio_test BEFORE INSERT ON progress_history BEGIN SELECT RAISE(ABORT, 'failure'); END");
    expect(await tasks.toggleTaskStatus(task), false);
    expect(await db.claimRewardFeedback(), (quest: false, level: false));
    expect(cues, isEmpty);
    expect(game.xp, 0);
  });

  test(
      'startup and restore discard pending sounds and keep level high-water mark',
      () async {
    final task = await create();
    await db.setTaskCompletion(task.id, true);
    await game.reload();
    await game.reloadWithCelebration();
    expect(cues, isEmpty);
    await (await db.database).update('player_state', {'xp': 600});
    await game.reloadWithCelebration();
    await flush();
    expect(cues, [FeedbackCue.level]);
    final snapshot = await db.exportBackup();
    await db.restoreBackup(snapshot);
    await game.reload();
    await (await db.database).update('player_state', {'xp': 490});
    await game.reload();
    await (await db.database).update('player_state', {'xp': 600});
    await game.reloadWithCelebration();
    await flush();
    expect(cues, [FeedbackCue.level]);
  });

  test(
      'strict Focus completion plays once, but end early and per-session mute do not',
      () async {
    final provider = timer();
    addTearDown(provider.dispose);
    await provider.ready;
    await provider.start(TimerMode.focus, target: const Duration(minutes: 1));
    await finishFocus(provider);
    await provider.command('tick');
    await provider.command('end');
    expect(cues, [FeedbackCue.focus]);
    await provider.start(TimerMode.focus, target: const Duration(minutes: 1));
    await provider.command('end');
    await provider.start(TimerMode.focus,
        target: const Duration(minutes: 1), sound: false);
    await finishFocus(provider);
    expect(cues, [FeedbackCue.focus]);
  });

  test('linked timer that also earns a level plays just the level-up cue',
      () async {
    await (await db.database).update('player_state', {'xp': 490});
    await game.reload();
    final task = await create(
        tracking: TrackingMethod.quantity, unit: 'minutes', target: 1);
    final provider = timer();
    addTearDown(provider.dispose);
    await provider.ready;
    await provider.start(TimerMode.focus,
        target: const Duration(minutes: 1), taskId: task.id);
    await finishFocus(provider);
    expect(cues, [FeedbackCue.level]);
    expect((await db.getTask(task.id))!.quantity, 1);
    expect(await db.claimRewardFeedback(), (quest: false, level: false));
  });

  test(
      'background countdown leaves sound to notification; resume cannot replay native cues',
      () async {
    final provider = timer();
    addTearDown(provider.dispose);
    await provider.ready;
    await provider.start(TimerMode.focus,
        target: const Duration(minutes: 1), strict: false);
    provider.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 2));
    await provider.command('tick');
    expect(provider.session!.state, 'completed');
    provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await provider.command('tick');
    await flush();
    expect(cues, isEmpty);
  });

  test(
      'audio backend failure cannot turn a committed completion into a failed action',
      () async {
    game.dispose();
    tasks.dispose();
    game = GamificationProvider(db, feedback: (_) async {
      throw StateError('speaker unavailable');
    });
    await game.ready;
    tasks = TaskProvider(db, game,
        scheduleReminder: (_) async {}, cancelReminder: (_) async {});
    expect(await tasks.toggleTaskStatus(await create()), true);
    await flush();
    expect(game.xp, 75);
  });

  test(
      'notification policy prevents double foreground audio and uses bundled Focus sound in background',
      () {
    final focus = TimerSession(
        id: 1,
        mode: TimerMode.focus,
        state: 'completed',
        label: '',
        activeMs: 60000,
        breakMs: 0,
        targetMs: 60000,
        anchor: now);
    expect(timerCompletionDetails(focus, foreground: true).android!.playSound,
        false);
    final background =
        timerCompletionDetails(focus, foreground: false).android!;
    expect(background.playSound, true);
    expect(background.channelId, 'progrpg_focus_chime_v3');
    expect((background.sound! as RawResourceAndroidNotificationSound).sound,
        'focus_complete');
    expect(
        timerCompletionDetails(focus,
                foreground: false, allowCompletionSound: false)
            .android!
            .playSound,
        false);
    AppSounds.focusCompletion.value = false;
    expect(timerCompletionDetails(focus, foreground: false).android!.playSound,
        false);
  });

  test(
      'countdown completed while away cannot replay after a dismissed notification',
      () {
    TimerSession running(TimerMode mode, bool strict) => TimerSession(
        id: 1,
        mode: mode,
        strict: strict,
        state: 'running',
        label: '',
        activeMs: 0,
        breakMs: 0,
        targetMs: 60000,
        anchor: now);
    final returning = now.add(const Duration(minutes: 2));
    expect(completedBeforeResume(running(TimerMode.focus, false), returning),
        true);
    expect(
        completedBeforeResume(running(TimerMode.busy, true), returning), true);
    expect(
        completedBeforeResume(running(TimerMode.focus, false),
            now.add(const Duration(seconds: 30))),
        false);
    expect(completedBeforeResume(running(TimerMode.focus, true), returning),
        false);
    expect(completedBeforeResume(running(TimerMode.busy, true), null), false);
  });

  test(
      'preferences persist and direct playback skips muted or inactive app state',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final calls = <MethodCall>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(AppSounds.channel,
        (call) async {
      calls.add(call);
      return true;
    });
    await AppSounds.setFeedback(FeedbackCue.quest, false);
    await AppSounds.initialize();
    expect(AppSounds.enabled(FeedbackCue.quest), false);
    expect(await AppSounds.playEvent(FeedbackCue.quest), false);
    expect(await AppSounds.previewFeedback(FeedbackCue.quest), false);
    expect(calls, isEmpty);
    await AppSounds.setFeedback(FeedbackCue.quest, true);
    expect(await AppSounds.playEvent(FeedbackCue.quest), true);
    expect(calls.single.method, 'playFeedback');
    expect(calls.single.arguments, 'quest');
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(await AppSounds.playEvent(FeedbackCue.level), false);
    expect(calls.length, 1);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await AppSounds.setFeedback(FeedbackCue.focus, false);
    await AppSounds.initialize();
    expect(AppSounds.enabled(FeedbackCue.focus), false);
    expect(AppSounds.clicks.value, false);
  });
}
