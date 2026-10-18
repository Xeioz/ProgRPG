import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSounds {
  AppSounds._();
  static const channel = MethodChannel('progrpg/device');
  static final clicks = ValueNotifier<bool>(false);
  static final lastError = ValueNotifier<String?>(null);
  static Future<void> initialize() async {
    try {
      clicks.value =
          (await SharedPreferences.getInstance()).getBool('ui_click_sounds') ??
              false;
    } catch (_) {
      clicks.value = false;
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

  static Future<bool> _preview(String method) async {
    try {
      final played = await channel.invokeMethod<bool>(method) ?? false;
      lastError.value =
          played ? null : 'Android could not start audio playback.';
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
