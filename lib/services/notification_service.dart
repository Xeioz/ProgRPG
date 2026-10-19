import 'dart:io';
import 'app_sounds.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/task.dart';
import '../models/timer_session.dart';

/// Returns an instant, not a recurring wall-clock schedule.
DateTime? reminderTimeFor(Task task, DateTime now) {
  if (task.questType == QuestType.daily ||
      task.status == TaskStatus.completed ||
      task.dueDate == null ||
      !task.dueDate!.isAfter(now)) {
    return null;
  }
  if (task.reminderAt != null) {
    return task.reminderAt!.isBefore(now) ? null : task.reminderAt;
  }
  final advance = task.dueDate!.subtract(const Duration(minutes: 15));
  // New short-deadline quests need an immediate due-soon notice.
  return advance.isAfter(now) ? advance : now;
}

class NotificationService {
  static const timerStatusId = 2147483000;
  static const timerAlertId = 2147483001;
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  final Set<int> _completedTimers = {};
  void _rememberCompletion(int id) {
    _completedTimers.add(id);
    if (_completedTimers.length > 256) {
      _completedTimers.remove(_completedTimers.first);
    }
  }

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async {
    if (_initialized || !_supported) return;
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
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

  Future<void> testReminderSound() async {
    if (!await requestPermissions()) {
      throw StateError('Allow notifications in Android settings, then retry.');
    }
    await _plugin.show(
        2147483002,
        'ProgRPG sound test',
        'This uses the quest-reminder notification channel.',
        const NotificationDetails(
            android: AndroidNotificationDetails(
                'progrpg_reminders_chime_v2', 'ProgRPG quest reminders',
                importance: Importance.high,
                priority: Priority.high,
                playSound: true,
                sound: RawResourceAndroidNotificationSound('reminder_chime')),
            iOS: DarwinNotificationDetails(presentSound: true)));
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
    if (!instant.isAfter(DateTime.now())) {
      if (requestPermission) await showDueSoon(task);
      return;
    }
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
          'progrpg_reminders_chime_v2',
          'ProgRPG quest reminders',
          sound: RawResourceAndroidNotificationSound('reminder_chime'),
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

  Future<void> showDueSoon(Task task) async {
    if (!_supported ||
        task.status != TaskStatus.pending ||
        task.dueDate == null ||
        !task.dueDate!.isAfter(DateTime.now())) {
      return;
    }
    await init();
    if (!await requestPermissions()) {
      throw StateError('Notifications are disabled in device settings.');
    }
    final due = task.dueDate!.toLocal();
    await _plugin.show(
        task.id,
        'Quest due soon: ${task.title}',
        'Due ${due.month}/${due.day} at ${due.hour.toString().padLeft(2, '0')}:${due.minute.toString().padLeft(2, '0')}',
        const NotificationDetails(
            android: AndroidNotificationDetails(
                'progrpg_reminders_chime_v2', 'ProgRPG quest reminders',
                sound: RawResourceAndroidNotificationSound('reminder_chime'),
                importance: Importance.high,
                priority: Priority.high),
            iOS: DarwinNotificationDetails()));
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

  Future<void> resetAfterRestore(List<Task> tasks) async {
    if (!_supported) return;
    await init();
    await _plugin.cancelAll();
    _completedTimers.clear();
    await reconcile(tasks);
  }

  Future<void> reconcile(List<Task> tasks) async {
    if (!_supported) return;
    await init();
    final ids = tasks.expand((t) => [t.id, -t.id]).toSet();
    for (final pending in await _plugin.pendingNotificationRequests()) {
      if (pending.id == timerStatusId || pending.id == timerAlertId) continue;
      if (!ids.contains(pending.id)) await _plugin.cancel(pending.id);
    }
    for (final task in tasks) {
      await scheduleTaskReminder(task, requestPermission: false);
    }
  }

  Future<void> updateTimerNotifications(TimerSession? session,
      {bool foreground = false, bool allowCompletionSound = true}) async {
    if (!_supported) return;
    await init();
    if (session?.state == 'completed' &&
        _completedTimers.contains(session!.id)) {
      return;
    }
    // A background Busy alarm may already have replaced the status notice.
    // Preserve it instead of playing the same completion sound on app resume.
    if (session?.state == 'completed' &&
        (session?.mode == TimerMode.busy ||
            (session?.mode == TimerMode.focus && session?.strict == false))) {
      final delivered = await _plugin.getActiveNotifications();
      if (delivered.any((n) =>
          n.id == timerStatusId &&
          ['Busy timer complete', 'Focus timer complete'].contains(n.title))) {
        _rememberCompletion(session!.id);
        return;
      }
    }
    await _plugin.cancel(timerStatusId);
    await _plugin.cancel(timerAlertId);
    if (session == null) return;
    final s = session;
    if (!s.isActive) {
      if (s.state == 'completed') {
        await _plugin.show(
            timerAlertId,
            s.mode == TimerMode.focus
                ? 'Focus complete'
                : 'Busy timer complete',
            s.mode == TimerMode.focus
                ? 'Earned ${s.xp} XP.'
                : 'Your timed session has finished.',
            timerCompletionDetails(s,
                foreground: foreground,
                allowCompletionSound: allowCompletionSound));
        _rememberCompletion(s.id);
      }
      return;
    }
    final now = DateTime.now();
    final counting =
        s.state == 'running' && (s.mode != TimerMode.focus || !s.strict);
    final countdown = s.targetMs != null;
    await _plugin.show(
        timerStatusId,
        '${s.mode.name.toUpperCase()} • ${s.state}',
        'Open ProgRPG → Timer to manage this session.',
        NotificationDetails(
            android: AndroidNotificationDetails('timer_status', 'Active timer',
                importance: Importance.low,
                priority: Priority.low,
                ongoing: true,
                onlyAlertOnce: true,
                playSound: false,
                enableVibration: false,
                usesChronometer: counting,
                chronometerCountDown: countdown,
                when: counting
                    ? (countdown
                        ? now.millisecondsSinceEpoch + s.remainingMs
                        : now.millisecondsSinceEpoch - s.activeMs)
                    : null),
            iOS: const DarwinNotificationDetails(presentSound: false)));
    DateTime? alarm;
    String? title;
    if (s.state == 'break' &&
        s.breakUntil != null &&
        s.breakUntil!.isAfter(now)) {
      alarm = s.breakUntil;
      title = 'Break is over';
    } else if (s.isRunning &&
        (s.mode == TimerMode.busy ||
            (s.mode == TimerMode.focus && !s.strict))) {
      alarm = now.add(Duration(milliseconds: s.remainingMs));
      title = s.mode == TimerMode.focus
          ? 'Focus timer complete'
          : 'Busy timer complete';
    }
    if (alarm == null) return;
    final precise = Platform.isAndroid &&
        (await _plugin
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>()
                ?.canScheduleExactNotifications() ??
            false);
    // Replaces the live status at the deadline, even when Dart is not running.
    await _plugin.zonedSchedule(
        timerStatusId,
        title!,
        s.state == 'break'
            ? 'Resume when you are ready. Your session is still on break.'
            : 'Your timed session has finished.',
        tz.TZDateTime.from(alarm.toUtc(), tz.UTC),
        timerAlertDetails(s.sound,
            focus: s.mode == TimerMode.focus && s.state != 'break'),
        androidScheduleMode: precise
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime);
  }
}

NotificationDetails timerCompletionDetails(TimerSession session,
        {required bool foreground, bool allowCompletionSound = true}) =>
    timerAlertDetails(
        session.sound &&
            allowCompletionSound &&
            !(foreground && session.usesForegroundCompletionCue),
        focus: session.mode == TimerMode.focus);

NotificationDetails timerAlertDetails(bool sound, {bool focus = false}) {
  sound = sound && (!focus || AppSounds.focusCompletion.value);
  return NotificationDetails(
      android: AndroidNotificationDetails(
          sound
              ? (focus ? 'progrpg_focus_chime_v3' : 'progrpg_timer_chime_v2')
              : 'timer_alerts_silent',
          sound
              ? (focus ? 'Focus completion' : 'Timer alarms')
              : 'Silent timer alarms',
          importance: Importance.high,
          priority: Priority.high,
          sound: sound
              ? RawResourceAndroidNotificationSound(
                  focus ? 'focus_complete' : 'timer_chime')
              : null,
          playSound: sound,
          enableVibration: sound),
      iOS: DarwinNotificationDetails(presentSound: sound));
}
