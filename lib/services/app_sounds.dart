import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSounds {
  AppSounds._();
  static const channel = MethodChannel('progrpg/device');
  static final clicks = ValueNotifier<bool>(false);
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
    unawaited(channel
        .invokeMethod<bool>('playClick')
        .then<void>((_) {}, onError: (_) {}));
  }

  static Future<bool> previewReminder() async {
    try {
      return await channel.invokeMethod<bool>('playChime') ?? false;
    } catch (_) {
      return false;
    }
  }
}
