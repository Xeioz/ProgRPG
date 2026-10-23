import 'dart:async';
import '../services/app_sounds.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/screen_awake.dart';
import 'package:flutter/widgets.dart';
import '../models/timer_session.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import 'gamification_provider.dart';

class TimerProvider extends ChangeNotifier with WidgetsBindingObserver {
  final Future<void> Function(bool) _screenAwake;
  bool keepScreenAwake = true;
  bool _awakeRequested = false;
  Future<void> _awakeTail = Future.value();
  String? screenAwakeWarning;
  Future<void> setKeepScreenAwake(bool enabled) async {
    keepScreenAwake = enabled;
    _notify();
    try {
      await (await SharedPreferences.getInstance())
          .setBool('focus_keep_screen_awake', enabled);
    } catch (_) {
      screenAwakeWarning =
          'Screen-awake preference could not be saved. It applies for this launch.';
      _notify();
    }
  }

  void _updateAwake() {
    final enabled = !_disposed &&
        keepScreenAwake &&
        _foreground &&
        _focusPageVisible &&
        _stored?.mode == TimerMode.focus &&
        _stored?.isRunning == true;
    if (enabled == _awakeRequested) return;
    _awakeRequested = enabled;
    _awakeTail = _awakeTail.then((_) async {
      try {
        await _screenAwake(enabled);
      } catch (_) {
        screenAwakeWarning =
            'Could not keep the screen awake. Your screen timeout still applies.';
        if (!_disposed) notifyListeners();
      }
    });
  }

  final DatabaseService db;
  final GamificationProvider game;
  late final Future<void> Function(TimerSession?) _notices;
  final Future<void> Function(int)? questChanged;
  Map<String, Object?>? questLink;
  Map<String, Object?>? contributionSummary;
  final Stopwatch _focusClock = Stopwatch();
  int _pendingStrictMs = 0;
  TimerSession? _stored;
  TimerSession? get session => _stored?.project(db.clock(),
      strictElapsedMs: _pendingStrictMs + _focusClock.elapsedMilliseconds);
  String? error, notificationWarning;
  int savedActivityCount = 0;
  bool loading = true,
      _foreground = true,
      _disposed = false,
      _embeddedFocusVisible = true;
  int _focusRoutes = 0;
  bool get _focusPageVisible => _embeddedFocusVisible || _focusRoutes > 0;
  bool _tickQueued = false, _strictRequested = false;
  DateTime? _checkpointAt, _resumedAt;
  bool _completionSoundSuppressed = false;
  Timer? _ticker;
  Future<void> _tail = Future.value();
  late final Future<void> ready;

  TimerProvider(this.db, this.game,
      {Future<void> Function(TimerSession?)? notices,
      this.questChanged,
      Future<void> Function(bool)? screenAwake,
      bool ticking = true})
      : _screenAwake = screenAwake ?? ScreenAwake.setEnabled {
    _notices = notices ??
        (session) => NotificationService().updateTimerNotifications(session,
            foreground: _foreground,
            allowCompletionSound: !loading && !_completionSoundSuppressed);
    WidgetsBinding.instance.addObserver(this);
    ready = _restore();
    if (ticking) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => pulse());
    }
  }

  /// Rendering ticks do not write to SQLite. Checkpoints are coalesced and occur
  /// every 15 seconds, at transitions, and at the countdown deadline.
  void pulse() {
    if (!_foreground ||
        _stored?.isActive != true ||
        _stored?.state == 'paused') {
      return;
    }
    _notify();
    final shown = session!;
    if (!_tickQueued &&
        (_checkpointAt == null ||
            db.clock().difference(_checkpointAt!).inSeconds >= 15 ||
            (shown.isRunning &&
                shown.targetMs != null &&
                shown.remainingMs == 0))) {
      command('tick');
    }
  }

  Future<bool> setFocusPageVisible(bool visible) async {
    _embeddedFocusVisible = visible;
    _updateAwake();
    if (!_focusPageVisible &&
        _stored?.mode == TimerMode.focus &&
        _stored?.strict == true &&
        _stored?.isRunning == true) {
      return command('pause');
    }
    return true;
  }

  void retainFocusRoute() {
    _focusRoutes++;
    _updateAwake();
  }

  Future<bool> releaseFocusRoute() async {
    if (_focusRoutes > 0) _focusRoutes--;
    _updateAwake();
    if (!_focusPageVisible &&
        _stored?.mode == TimerMode.focus &&
        _stored?.strict == true &&
        _stored?.isRunning == true) {
      return command('pause');
    }
    return true;
  }

  Future<void> _restore() async {
    try {
      try {
        keepScreenAwake = (await SharedPreferences.getInstance())
                .getBool('focus_keep_screen_awake') ??
            true;
      } catch (_) {/* Default applies when preferences are unavailable. */}
      final stored = await db.activeTimer();
      if (stored != null) _stored = await db.timerCommand(stored.id, 'recover');
      if (_stored != null) questLink = await db.timerQuestLink(_stored!.id);
      _checkpointAt = db.clock();
      await _syncNotices();
      if (stored != null && _stored?.isActive == false) await game.reload();
    } catch (_) {
      error = 'Could not restore your timer. Restart ProgRPG to retry.';
    }
    loading = false;
    _notify();
  }

  void _notify() {
    _updateAwake();
    if (!_disposed) notifyListeners();
  }

  Future<bool> refreshNotificationPreferences() => _enqueue(_syncNotices);

  Future<void> _syncNotices() async {
    try {
      if (_stored?.isActive != true) {
        savedActivityCount = await db.savedActivityCount();
      }
      if (_stored?.isActive == false && questLink != null) {
        contributionSummary = await db.timerContributionSummary(_stored!.id);
      }
      await _notices(_stored);
      if (_stored?.isActive == false && questLink != null) {
        await questChanged?.call(questLink!['task_id'] as int);
      }
      notificationWarning = null;
    } catch (_) {
      notificationWarning =
          'Timer saved. Phone notifications could not be updated.';
    }
  }

  void _captureStrict() {
    _pendingStrictMs += _focusClock.elapsedMilliseconds;
    _focusClock.reset();
  }

  Future<bool> _enqueue(Future<void> Function() work) {
    final result = Completer<bool>();
    _tail = _tail.then((_) async {
      await ready;
      if (_disposed) {
        result.complete(false);
        return;
      }
      try {
        await work();
        error = null;
        result.complete(true);
      } catch (e) {
        error = e is DatabaseException
            ? e.message
            : 'Could not save the timer. Please try again.';
        result.complete(false);
      }
      _notify();
    });
    return result.future;
  }

  Future<bool> setActivitySaved(int id, bool saved) => _enqueue(() async {
        await db.setActivitySaved(id, saved);
        if (_stored?.id == id) _stored = await db.timerRecord(id);
        savedActivityCount = await db.savedActivityCount();
      });

  Future<bool> start(TimerMode mode,
          {Duration? target,
          String label = '',
          bool sound = true,
          bool strict = true,
          int? taskId,
          int? continuationOf}) =>
      _enqueue(() async {
        _stored = await db.startTimer(mode,
            target: target,
            label: label,
            sound: sound,
            strict: strict,
            taskId: taskId,
            continuationOf: continuationOf);
        if (continuationOf != null) {
          savedActivityCount = await db.savedActivityCount();
        }
        questLink =
            taskId == null ? null : await db.timerQuestLink(_stored!.id);
        contributionSummary = null;
        _completionSoundSuppressed = false;
        _strictRequested = mode == TimerMode.focus &&
            strict &&
            _foreground &&
            _focusPageVisible;
        _pendingStrictMs = 0;
        _focusClock.stop();
        _focusClock.reset();
        if (mode == TimerMode.focus && strict) {
          if (!_foreground || !_focusPageVisible) {
            _stored = await db.timerCommand(_stored!.id, 'pause');
          } else {
            _focusClock.start();
          }
        }
        _checkpointAt = db.clock();
        await _syncNotices();
      });

  Future<bool> command(String action, {Duration? breakTarget}) {
    if (action == 'tick' && _tickQueued) return _tail.then((_) => true);
    if (action == 'tick') _tickQueued = true;
    _captureStrict();
    if (action != 'tick') {
      _strictRequested = action == 'resume';
      _focusClock.stop();
    }
    return _enqueue(() async {
      try {
        final current = _stored;
        if (current == null || !current.isActive) return;
        if (action == 'resume' &&
            current.mode == TimerMode.focus &&
            current.strict &&
            (!_focusPageVisible || !_foreground)) {
          throw DatabaseException('Return to Timer to resume Focus.');
        }
        final delta = _pendingStrictMs;
        final updated = await db.timerCommand(current.id, action,
            focusDeltaMs: delta, breakTarget: breakTarget);
        _pendingStrictMs -= delta;
        _stored = updated;
        if (updated.state == 'completed') {
          _completionSoundSuppressed =
              completedBeforeResume(current, _resumedAt);
        }
        _checkpointAt = db.clock();
        if (updated.mode == TimerMode.focus &&
            updated.strict &&
            _strictRequested &&
            updated.isRunning &&
            _foreground &&
            _focusPageVisible) {
          _focusClock.start();
        } else {
          _focusClock.stop();
        }
        if (current.isActive && !updated.isActive) {
          // Android owns scheduled background/non-strict countdown alerts.
          // Foreground strict Focus uses one direct cue, even without notification permission.
          final notificationOwnsCue = updated.state == 'completed' &&
              !updated.usesForegroundCompletionCue;
          await game.reloadWithCelebration(
              preferredCue: _foreground &&
                      updated.state == 'completed' &&
                      updated.mode == TimerMode.focus &&
                      updated.strict &&
                      updated.sound
                  ? FeedbackCue.focus
                  : null,
              playSounds: _foreground && !notificationOwnsCue);
        }
        if (action != 'tick' || current.state != updated.state) {
          await _syncNotices();
        }
      } finally {
        if (action == 'tick') _tickQueued = false;
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _resumedAt = db.clock();
    _updateAwake();
    if (!_foreground &&
        _stored?.mode == TimerMode.focus &&
        _stored?.strict == true &&
        _stored?.isRunning == true) {
      command('pause');
    } else {
      command('tick');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _updateAwake();
    _ticker?.cancel();
    _focusClock.stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
