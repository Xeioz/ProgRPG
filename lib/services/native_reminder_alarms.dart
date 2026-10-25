import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Android alarm registration and receiver evidence, independent of Flutter's
/// lifecycle. PendingIntent presence is evidence of a token, not delivery.
class NativeReminderAlarms {
  static const channel = MethodChannel('progrpg/reminders');
  Future<List<Map<String, dynamic>>> records() async =>
      (await channel.invokeListMethod<dynamic>('pending') ?? [])
          .map((v) => Map<String, dynamic>.from(v as Map))
          .toList();
  Future<List<PendingNotificationRequest>> pending() async => (await records())
      .map((r) => PendingNotificationRequest(r['id'] as int,
          r['title'] as String?, r['body'] as String?, r['payload'] as String?))
      .toList();
  Future<Map<String, dynamic>> schedule(
      {required int id,
      required String title,
      required String body,
      required String payload,
      required String kind,
      DateTime? at,
      DateTime? deadline,
      int? dailyMinute,
      bool skipToday = false}) async {
    final result = await channel.invokeMapMethod<String, dynamic>('schedule', {
      'id': id,
      'title': title,
      'body': body,
      'payload': payload,
      'kind': kind,
      'epoch': at?.millisecondsSinceEpoch,
      'deadline': deadline?.millisecondsSinceEpoch,
      'dailyMinute': dailyMinute,
      'skipToday': skipToday,
    });
    if (result == null || result['id'] != id || result['epoch'] is! num) {
      throw StateError('Android did not acknowledge the reminder.');
    }
    final saved = (await records()).where((r) => r['id'] == id).firstOrNull;
    if (saved == null ||
        saved['tokenPresent'] != true ||
        saved['epoch'] != result['epoch']) {
      throw StateError(
          'Android reminder verification failed. Retry from Phone Reminders.');
    }
    return result;
  }

  Future<void> cancel(int id) => channel.invokeMethod<void>('cancel', id);
  Future<void> cancelAll() => channel.invokeMethod<void>('cancelAll');
  Future<Map<String, dynamic>> health() async =>
      await channel.invokeMapMethod<String, dynamic>('health') ?? {};
  Future<String?> launchPayload() =>
      channel.invokeMethod<String>('launchPayload');
  Future<void> backgroundSettings() =>
      channel.invokeMethod<void>('backgroundSettings');

  static String describeEvent(dynamic raw) {
    try {
      final e = raw is String ? jsonDecode(raw) : raw;
      final at = DateTime.fromMillisecondsSinceEpoch((e['at'] as num).toInt());
      return '${at.toLocal().toIso8601String()} · alarm ${e['id']} · ${e['state']} · ${e['detail']}';
    } catch (_) {
      return 'No receiver evidence recorded';
    }
  }
}
