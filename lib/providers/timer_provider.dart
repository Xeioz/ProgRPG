import 'dart:async';
import 'package:flutter/widgets.dart';
import '../models/timer_session.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import 'gamification_provider.dart';

class TimerProvider extends ChangeNotifier with WidgetsBindingObserver {
  final DatabaseService db;
  final GamificationProvider game;
  final Future<void> Function(TimerSession?) _notices;
  final Stopwatch _focusClock = Stopwatch();
  int _unsavedFocusMs = 0;
  TimerSession? session;
  String? error, notificationWarning;
  bool loading = true, _foreground = true, _disposed = false;
  bool _focusPageVisible = true;

  Future<bool> setFocusPageVisible(bool visible) async {
    _focusPageVisible = visible;
    if (!visible &&
        session?.mode == TimerMode.focus &&
        session?.isRunning == true) {
      return command('pause');
    }
    return true;
  }

  Timer? _ticker;
  Future<void> _tail = Future.value();
  late final Future<void> ready;
  TimerProvider(this.db, this.game,
      {Future<void> Function(TimerSession?)? notices, bool ticking = true})
      : _notices = notices ?? NotificationService().updateTimerNotifications {
    WidgetsBinding.instance.addObserver(this);
    ready = _restore();
    if (ticking) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_foreground &&
            session?.isActive == true &&
            session?.state != 'paused') {
          command('tick');
        }
      });
    }
  }
  Future<void> _restore() async {
    try {
      final stored = await db.activeTimer();
      if (stored != null) session = await db.timerCommand(stored.id, 'recover');
      await _syncNotices();
      if (stored != null && session?.isActive == false) await game.reload();
    } catch (_) {
      error = 'Could not restore your timer. Restart ProgRPG to retry.';
    }
    loading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _syncNotices() async {
    try {
      await _notices(session);
      notificationWarning = null;
    } catch (_) {
      notificationWarning =
          'Timer saved. Phone notifications could not be updated.';
    }
  }

  int _consumeFocusTime() {
    final elapsed = _focusClock.elapsedMilliseconds;
    _focusClock.reset();
    return elapsed;
  }

  Future<bool> _enqueue(Future<void> Function() work) {
    final result = Completer<bool>();
    _tail = _tail.then((_) async {
      await ready;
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

  Future<bool> start(TimerMode mode,
          {Duration? target, String label = '', bool sound = true}) =>
      _enqueue(() async {
        session = await db.startTimer(mode,
            target: target, label: label, sound: sound);
        if (mode == TimerMode.focus && (!_foreground || !_focusPageVisible)) {
          session = await db.timerCommand(session!.id, 'pause');
        }
        _unsavedFocusMs = 0;
        _focusClock.stop();
        _focusClock.reset();
        if (mode == TimerMode.focus && _foreground && _focusPageVisible) {
          _focusClock.start();
        }
        await _syncNotices();
      });
  Future<bool> command(String action, {Duration? breakTarget}) {
    final delta = _consumeFocusTime();
    if (action != 'tick') _focusClock.stop();
    return _enqueue(() async {
      final current = session;
      if (current == null || !current.isActive) return;
      if (action == 'resume' &&
          current.mode == TimerMode.focus &&
          !_focusPageVisible) {
        throw DatabaseException('Return to Timer to resume Focus.');
      }
      _unsavedFocusMs += delta;
      final updated = await db.timerCommand(current.id, action,
          focusDeltaMs: _unsavedFocusMs, breakTarget: breakTarget);
      _unsavedFocusMs = 0;
      session = updated;
      if (updated.mode == TimerMode.focus &&
          updated.isRunning &&
          _foreground &&
          _focusPageVisible) {
        _focusClock.start();
      } else {
        _focusClock.stop();
      }
      if (current.isActive && !updated.isActive) await game.reload();
      if (action != 'tick' || current.state != updated.state) {
        await _syncNotices();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      // Resuming the app does not automatically resume a paused Focus session.
      command('tick');
    } else {
      _foreground = false;
      if (session?.mode == TimerMode.focus && session?.isRunning == true) {
        command('pause');
      } else {
        command('tick');
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _focusClock.stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
