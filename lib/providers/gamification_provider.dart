import '../models/level_gain.dart';
import 'dart:async';
import '../services/app_sounds.dart';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/database_service.dart';
import '../models/avatar_reward.dart';

class GamificationProvider extends ChangeNotifier {
  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  final DatabaseService _db;
  final Future<void> Function(FeedbackCue) _feedback;
  GamificationProvider(this._db, {Future<void> Function(FeedbackCue)? feedback})
      : _feedback = feedback ??
            ((cue) async {
              await AppSounds.playEvent(cue);
            }) {
    ready = reload();
  }
  late final Future<void> ready;
  LevelGain? levelGain;
  int _gainRevision = 0, _rewardRefreshes = 0;
  bool get isRewardRefresh => _rewardRefreshes > 0;
  Future<void> reloadWithCelebration(
      {FeedbackCue? preferredCue, bool playSounds = true}) async {
    await ready;
    final before = _xp;
    final owned = _owned.toSet();
    _rewardRefreshes++;
    try {
      await reload();
    } finally {
      _rewardRefreshes--;
    }
    if (level > (before ~/ 500) + 1) {
      levelGain = LevelGain(
          ++_gainRevision,
          before,
          _xp,
          _avatar,
          avatarRewards
              .where((r) => _owned.contains(r.id) && !owned.contains(r.id))
              .toList());
      notifyListeners();
    }
    try {
      final events = await _db.claimRewardFeedback();
      final candidates = [
        if (events.level) FeedbackCue.level,
        if (preferredCue != null) preferredCue,
        if (events.quest) FeedbackCue.quest,
      ];
      if (playSounds && !_disposed && AppSounds.foreground) {
        for (final cue in candidates) {
          if (AppSounds.enabled(cue)) {
            unawaited(Future<void>.sync(() => _feedback(cue))
                .catchError((Object _) {}));
            break;
          }
        }
      }
    } catch (_) {
      /* Audio feedback must never turn saved progress into a failed action. */
    }
  }

  int _xp = 0, _gold = 0, _streak = 0;
  List<String> _owned = [];
  String _avatar = 'default', _theme = 'midnight_rpg';
  int _tasksToday = 0, _tasksDoneToday = 0;
  double get dailyProgress =>
      _tasksToday == 0 ? 0 : (_tasksDoneToday / _tasksToday).clamp(0.0, 1.0);
  void setDailyTaskCount(int total, int done) {
    if (_tasksToday == total && _tasksDoneToday == done) return;
    _tasksToday = total;
    _tasksDoneToday = done;
    notifyListeners();
  }

  int get xp => _xp;
  int get gold => _gold;
  int get level => (_xp ~/ 500) + 1;
  int get streak => _streak;
  int get xpForCurrentLevel => 500;
  int get xpInCurrentLevel => _xp % 500;
  double get levelProgress => xpInCurrentLevel / 500;
  List<String> get ownedItems => List.unmodifiable(_owned);
  String get equippedAvatar => _avatar;
  String get equippedTheme => _theme;
  bool owns(String id) => _owned.contains(id);
  List<AvatarReward> get unlockedAvatars =>
      avatarRewards.where((reward) => owns(reward.id)).toList();
  AvatarReward? get nextAvatar {
    for (final reward in avatarRewards) {
      if (!owns(reward.id)) return reward;
    }
    return null;
  }

  String get avatarSymbol =>
      const {
        'wizard_duck': '🦆',
        'cyber_knight': '🤖',
        'golden_slime': '💛',
        'dragon_master': '🐉',
      }[_avatar] ??
      '⚔';

  Set<String> progressBadgeIds = {};
  Map<String, double> badgeProgress = const {};
  Future<void> reload() async {
    final state = await _db.getPlayerState();
    if (!isRewardRefresh) {
      try {
        await _db.claimRewardFeedback(quiet: true);
      } catch (_) {/* Best-effort audio baseline. */}
    }
    await _db.refreshProgressBadges();
    progressBadgeIds = await _db.earnedProgressBadges();
    badgeProgress = Map.unmodifiable(await _db.progressBadgeProgress());
    _xp = state['xp'] as int;
    _gold = state['gold'] as int;
    _owned = List<String>.from(jsonDecode(state['owned'] as String));
    _avatar = state['avatar'] as String;
    _theme = state['theme'] as String;
    _streak = await _db.activityStreak();
    notifyListeners();
  }

  Future<bool> purchase(String itemId, int price) async {
    await ready;
    final bought = await _db.buyItem(itemId, price);
    await reload();
    return bought;
  }

  Future<void> equipAvatar(String id) async {
    await ready;
    await _db.equipItem(id);
    await reload();
  }

  Future<void> equipTheme(String id) async {
    await ready;
    await _db.equipItem(id, theme: true);
    await reload();
  }
}
