import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android window flag only; never unlocks the device or holds a background wake lock.
class ScreenAwake {
  static const _channel = MethodChannel('progrpg/device');
  static Future<void> setEnabled(bool enabled) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _channel.invokeMethod<void>('setKeepScreenOn', enabled);
  }
}
