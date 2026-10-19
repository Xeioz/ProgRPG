import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum FeedbackCue { quest, focus, level }

class AppSounds {
  AppSounds._();
  static const channel = MethodChannel('progrpg/device');
  static final clicks = ValueNotifier<bool>(false);
  static final questCompletion = ValueNotifier<bool>(true);
  static final focusCompletion = ValueNotifier<bool>(true);
  static final levelUp = ValueNotifier<bool>(true);
  static ValueNotifier<bool> preference(FeedbackCue cue) => switch (cue) {
        FeedbackCue.quest => questCompletion,
        FeedbackCue.focus => focusCompletion,
        FeedbackCue.level => levelUp,
      };
  static bool enabled(FeedbackCue cue) => preference(cue).value;
  static bool get foreground =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  static Future<void> setFeedback(FeedbackCue cue, bool enabled) async {
    await (await SharedPreferences.getInstance())
        .setBool('feedback_${cue.name}', enabled);
    preference(cue).value = enabled;
  }

  static Future<bool> playEvent(FeedbackCue cue) async {
    if (!enabled(cue) ||
        !foreground ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      return await channel.invokeMethod<bool>('playFeedback', cue.name) ??
          false;
    } catch (_) {
      lastError.value =
          'Completion audio is unavailable. Progress is saved. Try a preview in App Audio.';
      return false;
    }
  }

  static Future<bool> previewFeedback(FeedbackCue cue) async {
    if (!enabled(cue)) {
      lastError.value = 'Enable this sound first.';
      return false;
    }
    return _preview('playFeedback', cue.name);
  }

  static final lastError = ValueNotifier<String?>(null);
  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      clicks.value = prefs.getBool('ui_click_sounds') ?? false;
      for (final cue in FeedbackCue.values) {
        preference(cue).value = prefs.getBool('feedback_${cue.name}') ?? true;
      }
    } catch (_) {
      clicks.value = false;
      for (final cue in FeedbackCue.values) {
        preference(cue).value = true;
      }
    }
  }

  static Future<void> setClicks(bool enabled) async {
    await (await SharedPreferences.getInstance())
        .setBool('ui_click_sounds', enabled);
    clicks.value = enabled;
    if (enabled) click();
  }

  static void click() {
    if (!clicks.value ||
        !foreground ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    unawaited(channel.invokeMethod<bool>('playClick').then<void>((_) {},
        onError: (Object error) {
      lastError.value =
          'Click playback failed. Try again after opening the app.';
    }));
  }

  static Future<bool> previewReminder() => _preview('playChime');
  static Future<bool> previewClick() async {
    if (!clicks.value) {
      lastError.value = 'Enable button click sounds first.';
      return false;
    }
    return _preview('playClick');
  }

  static Future<bool> _preview(String method, [String? cue]) async {
    try {
      final played = await channel.invokeMethod<bool>(method, cue) ?? false;
      lastError.value = played
          ? null
          : 'No sound played. Check media volume, silent mode and Do Not Disturb, then retry after the current cue ends.';
      return played;
    } catch (error) {
      lastError.value = error is PlatformException
          ? error.message ?? error.code
          : 'Audio playback is unavailable.';
      return false;
    }
  }

  static Future<void> openNotificationSettings() async {
    await channel.invokeMethod<bool>('notificationSettings');
  }
}
