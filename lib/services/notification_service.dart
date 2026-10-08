import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/task.dart';

/// Returns an instant, not a recurring wall-clock schedule.
DateTime? reminderTimeFor(Task task, DateTime now) {
  if (task.questType == QuestType.daily ||
      task.status == TaskStatus.completed ||
      task.dueDate == null ||
      !task.dueDate!.isAfter(now)) {
    return null;
  }
  if (task.reminderAt != null) {
    return task.reminderAt!.isAfter(now) ? task.reminderAt : null;
  }
  final advance = task.dueDate!.subtract(const Duration(minutes: 15));
  // Tasks created inside the 15-minute window are reminded at their deadline.
  return advance.isAfter(now) ? advance : task.dueDate;
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async {
    if (_initialized || !_supported) return;
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    if (!_supported) return false;
    await init();
    if (Platform.isAndroid) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true) ??
        false;
  }

  Future<void> scheduleTaskReminder(
    Task task, {
    bool requestPermission = true,
  }) async {
    if (!_supported) return;
    await init();
    // Leave an already scheduled alarm intact if Android is delivering it late.
    if (task.status == TaskStatus.pending &&
        task.questType != QuestType.daily &&
        task.reminderAt != null &&
        !task.reminderAt!.isAfter(DateTime.now())) {
      return;
    }
    await _plugin.cancel(task.id);
    final instant = reminderTimeFor(task, DateTime.now());
    if (instant == null) return;
    if (requestPermission && !await requestPermissions()) {
      throw StateError('Notifications are disabled in device settings.');
    }
    final due = task.dueDate!.toLocal();
    final precise = Platform.isAndroid &&
        (await _plugin
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>()
                ?.canScheduleExactNotifications() ??
            false);
    await _plugin.zonedSchedule(
      task.id,
      'Task reminder: ${task.title}',
      'Due ${due.month}/${due.day} at ${due.hour.toString().padLeft(2, '0')}:${due.minute.toString().padLeft(2, '0')}',
      tz.TZDateTime.from(instant.toUtc(), tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminders_channel',
          'Task reminders',
          channelDescription: 'Reminders for your task deadlines',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: precise
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<bool> enablePreciseReminders() async {
    if (!_supported) return false;
    await init();
    if (!await requestPermissions()) return false;
    if (!Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.canScheduleExactNotifications() == true ||
        await android?.requestExactAlarmsPermission() == true;
  }

  Future<void> cancelReminder(int id) async {
    if (!_supported) return;
    await init();
    await _plugin.cancel(id);
    await _plugin.cancel(-id);
  }

  /// The creation confirmation is independent of the later deadline reminder.
  /// Negative IDs prevent it from replacing the scheduled notification.
  Future<void> showTaskCreated(Task task) async {
    if (!_supported) return;
    await init();
    if (!await requestPermissions()) {
      throw StateError('Notification permission was not granted.');
    }
    await _plugin.show(
      -task.id,
      'Task created: ${task.title}',
      task.goalTitle == null
          ? 'Your task has been saved.'
          : 'Saved to ${task.goalTitle}.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_updates_channel',
          'Task updates',
          channelDescription: 'Confirmation when a task is created',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> reconcile(List<Task> tasks) async {
    if (!_supported) return;
    await init();
    final ids = tasks.expand((t) => [t.id, -t.id]).toSet();
    for (final pending in await _plugin.pendingNotificationRequests()) {
      if (!ids.contains(pending.id)) await _plugin.cancel(pending.id);
    }
    for (final task in tasks) {
      await scheduleTaskReminder(task, requestPermission: false);
    }
  }
}
