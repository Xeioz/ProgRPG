import 'progression_policy.dart';

enum TimerMode { focus, busy, open }

class FocusReward {
  final int xp, gold;
  const FocusReward(this.xp, this.gold);
  factory FocusReward.forMilliseconds(int milliseconds, {int version = 1}) {
    if (version >= 2) {
      return FocusReward(ProgressionPolicy.focusXp(milliseconds), 0);
    }
    final checkpoints =
        milliseconds ~/ const Duration(minutes: 5).inMilliseconds;
    // 5/10/15m add 1 each, 20/25m add 2 each, 30/35m add 3 each...
    final pairs = checkpoints ~/ 2;
    final xp = checkpoints == 0
        ? 0
        : 1 + pairs * pairs + (checkpoints.isOdd ? pairs : 0);
    return FocusReward(
        xp, milliseconds ~/ const Duration(minutes: 10).inMilliseconds);
  }
}

class TimerSession {
  final int id, activeMs, breakMs, xp, gold;
  final int? targetMs;
  final TimerMode mode;
  final String state, label;
  final bool sound, strict, activityOpen;
  final int rewardVersion;
  final DateTime anchor;
  final DateTime? breakUntil;
  const TimerSession(
      {required this.id,
      required this.mode,
      required this.state,
      required this.label,
      required this.activeMs,
      required this.breakMs,
      required this.anchor,
      this.targetMs,
      this.breakUntil,
      this.xp = 0,
      this.gold = 0,
      this.sound = true,
      this.strict = true,
      this.activityOpen = true,
      this.rewardVersion = 1});
  bool get isActive =>
      state == 'running' || state == 'paused' || state == 'break';
  bool get isRunning => state == 'running';
  bool get usesForegroundCompletionCue => mode == TimerMode.focus && strict;
  int get remainingMs =>
      ((targetMs ?? activeMs) - activeMs).clamp(0, targetMs ?? activeMs);
  int get breakRemainingMs => breakUntil == null
      ? 0
      : breakUntil!.difference(anchor).inMilliseconds.clamp(0, 1 << 53);
  FocusReward get pendingReward => mode == TimerMode.focus
      ? FocusReward.forMilliseconds(activeMs, version: rewardVersion)
      : const FocusReward(0, 0);
  factory TimerSession.fromRow(Map<String, Object?> r) => TimerSession(
      id: r['id'] as int,
      mode: TimerMode.values.byName(r['mode'] as String),
      state: r['state'] as String,
      label: r['label'] as String,
      activeMs: r['active_ms'] as int,
      breakMs: r['break_ms'] as int,
      targetMs: r['target_ms'] as int?,
      anchor: DateTime.fromMillisecondsSinceEpoch(r['anchor_ms'] as int),
      breakUntil: r['break_until_ms'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(r['break_until_ms'] as int),
      xp: r['xp'] as int,
      gold: r['gold'] as int,
      sound: r['sound'] == 1,
      strict: r['strict'] != 0,
      activityOpen: r['activity_open'] != 0,
      rewardVersion: r['reward_version'] as int? ?? 1);

  TimerSession project(DateTime now, {int strictElapsedMs = 0}) {
    if (!isActive || state == 'paused') return this;
    final elapsed = mode == TimerMode.focus && strict
        ? strictElapsedMs
        : now.difference(anchor).inMilliseconds.clamp(0, 1 << 53);
    final active = state == 'running' ? activeMs + elapsed : activeMs;
    return TimerSession(
        id: id,
        mode: mode,
        state: state,
        label: label,
        activeMs: targetMs == null ? active : active.clamp(0, targetMs!),
        breakMs: state == 'break'
            ? breakMs + now.difference(anchor).inMilliseconds.clamp(0, 1 << 53)
            : breakMs,
        anchor: now,
        targetMs: targetMs,
        breakUntil: breakUntil,
        xp: xp,
        gold: gold,
        sound: sound,
        strict: strict,
        activityOpen: activityOpen,
        rewardVersion: rewardVersion);
  }
}

/// A wall-clock countdown discovered after returning is visual feedback only;
/// Android already owned its deadline notification, which may have been dismissed.
bool completedBeforeResume(TimerSession previous, DateTime? resumedAt) =>
    resumedAt != null &&
    previous.isRunning &&
    previous.targetMs != null &&
    !previous.usesForegroundCompletionCue &&
    !previous.anchor
        .add(Duration(milliseconds: previous.remainingMs))
        .isAfter(resumedAt);
