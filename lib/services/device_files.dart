import 'package:flutter/services.dart';

/// Android's document picker grants access only to the file the user chooses.
class DeviceFiles {
  static const channel = MethodChannel('progrpg/device');
  static Future<String?> pickBackup() =>
      channel.invokeMethod<String>('openBackup');
  static Future<bool> saveBackup(String data, String name) async =>
      await channel
          .invokeMethod<bool>('saveBackup', {'data': data, 'name': name}) ??
      false;
  static Future<String> version() async {
    try {
      return await channel.invokeMethod<String>('version') ??
          'Version unavailable';
    } on PlatformException {
      return 'Version unavailable';
    } on MissingPluginException {
      return 'Version unavailable';
    }
  }
}
