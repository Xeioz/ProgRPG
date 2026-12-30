import 'dart:io';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_sounds.dart';
import 'native_reminder_alarms.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:timezone/data/latest.dart' as tz_data;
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

/// The next local wall-clock occurrence; finishing early skips today's alert.
tz.TZDateTime? dailyReminderTime(
    Task task, DateTime now, tz.Location location) {
  final minute = task.dailyReminderMinute;
  if (task.questType != QuestType.daily ||
      minute == null ||
      minute < 0 ||
      minute > 1439) {
    return null;
  }
  final local = tz.TZDateTime.from(now, location);
  final today =
      '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
  var next = tz.TZDateTime(
      location, local.year, local.month, local.day, minute ~/ 60, minute % 60);
  if (!next.isAfter(local) ||
      (task.status == TaskStatus.completed && task.occurrenceDay == today)) {
    next = tz.TZDateTime(location, local.year, local.month, local.day + 1,
        minute ~/ 60, minute % 60);
  }
  return next;
}

class NotificationService {
  static const timerStatusId = 2147483000;
  static const timerAlertId = 2147483001;
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool? _testSupported, _testAndroid;
  bool _nativeAlarms = true;
  final _alarms = NativeReminderAlarms();
  bool get usesNativeAlarms => _android && _nativeAlarms;
  Future<List<PendingNotificationRequest>> _pendingAlarms() => usesNativeAlarms
      ? _alarms.pending()
      : _plugin.pendingNotificationRequests();
  Future<void> _cancelAlarm(int id) async {
    if (usesNativeAlarms) await _alarms.cancel(id);
    await _plugin.cancel(id);
  }

  Future<void> _cancelLegacy(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (_) {
      await _record(
          'Legacy alarm $id could not be cancelled; native scheduling continues.',
          error: true);
    }
  }

  Future<void> openBackgroundSettings() => _alarms.backgroundSettings();
  DateTime Function() now = DateTime.now;
  Future<String> Function() timeZoneName = () async =>
      await const MethodChannel('progrpg/device')
          .invokeMethod<String>('timeZone') ??
      (throw StateError('Could not read the phone time zone.'));
  static bool _zonesReady = false;
  @visibleForTesting
  NotificationService.testing(
      {bool android = true, String zone = 'UTC', bool nativeAndroid = false}) {
    _nativeAlarms = nativeAndroid;
    timeZoneName = () async => zone;
    _testSupported = true;
    _testAndroid = android;
  }
  bool get _android => _testAndroid ?? (!kIsWeb && Platform.isAndroid);
  static const reminderChannel = 'progrpg_reminders_chime_v2';
  static const reminderTestId = 2147483003;
  final ValueNotifier<Map<String, dynamic>?> questTap = ValueNotifier(null);
  final ValueNotifier<String?> reminderWarning = ValueNotifier(null);
  String? lastAttempt;
  Future<void>? _initializing;
  Future<void> _reminderTail = Future.value();
  Future<void> _serialize(Future<void> Function() action) {
    final operation = _reminderTail.then((_) => action());
    _reminderTail =
        operation.then<void>((_) {}, onError: (Object e, StackTrace st) {});
    return operation;
  }

  void _receivePayload(String? payload) {
    try {
      final data = jsonDecode(payload ?? '') as Map<String, dynamic>;
      if (data['kind'] == 'quest' &&
          data['taskId'] is int &&
          data['taskId'] > 0 &&
          data['userId'] is int) {
        questTap.value = data;
      }
    } catch (_) {/* Timer/test/legacy notifications carry no quest route. */}
  }

  String _payload(Task t) => jsonEncode({
        'kind': 'quest',
        'taskId': t.id,
        'userId': t.userId,
        'due': t.dueDate!.toUtc().toIso8601String()
      });
  String _key(Task t) =>
      'quest_notice_${t.userId}_${t.id}_${t.dueDate!.toUtc().millisecondsSinceEpoch}';
  static const _details = NotificationDetails(
      android: AndroidNotificationDetails(
          reminderChannel, 'ProgRPG quest reminders',
          largeIcon:
              DrawableResourceAndroidBitmap('progrpg_notification_large'),
          channelDescription:
              'Daily time reminders and Main/Side deadline reminders',
          sound: RawResourceAndroidNotificationSound('reminder_chime'),
          importance: Importance.high,
          priority: Priority.high),
      iOS: DarwinNotificationDetails(presentSound: true));
  Future<bool> _allowed() async =>
      !_android ||
      await _plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.areNotificationsEnabled() ==
          true;
  Future<void> _checkAllowed(bool request) async {
    if (!(request ? await requestPermissions() : await _allowed())) {
      throw StateError(
          'Phone notifications are blocked. Enable them in Android settings.');
    }
    if (_android) {
      final channels = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.getNotificationChannels();
      final channel =
          channels?.where((c) => c.id == reminderChannel).firstOrNull;
      if (channel?.importance == Importance.none) {
        throw StateError(
            'Quest reminder channel is blocked in Android settings.');
      }
    }
  }

  Future<void> _record(String message, {bool error = false}) async {
    lastAttempt = '${now().toLocal().toIso8601String()}: $message';
    reminderWarning.value = error ? message : null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('reminder_last_attempt', lastAttempt!);
      if (error) await prefs.setString('reminder_last_error', lastAttempt!);
      final events = prefs.getStringList('reminder_events') ?? [];
      events.add(lastAttempt!);
      await prefs.setStringList('reminder_events',
          events.skip((events.length - 20).clamp(0, events.length)).toList());
    } catch (_) {}
  }

  Future<void> _mark(Task t, String state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(t), state);
    // Keep a bounded device-only ledger. It is intentionally reset on restore.
    final keys =
        prefs.getKeys().where((k) => k.startsWith('quest_notice_')).toList()
          ..sort((a, b) {
            final ai = int.tryParse(a.split('_').last) ?? 0,
                bi = int.tryParse(b.split('_').last) ?? 0;
            return ai.compareTo(bi);
          });
    for (final key in keys.take((keys.length - 512).clamp(0, keys.length))) {
      await prefs.remove(key);
    }
  }

  Future<Map<String, String>> reminderHealth() async {
    if (!_supported) {
      return {'Phone notifications': 'Unavailable on this platform'};
    }
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final channel = (await android?.getNotificationChannels())
        ?.where((c) => c.id == reminderChannel)
        .firstOrNull;
    final pending = await _pendingAlarms();
    final prefs = await SharedPreferences.getInstance();
    return {
      'Phone notifications': await _allowed() ? 'Allowed' : 'Blocked',
      'Quest reminder channel': channel == null
          ? 'Not created yet'
          : channel.importance == Importance.none
              ? 'Blocked'
              : !channel.playSound
                  ? 'Enabled, silent'
                  : 'Enabled, sound requested',
      'Reminder timing': await android?.canScheduleExactNotifications() == true
          ? 'Precise alarms allowed'
          : 'Approximate; Android may delay alerts',
      'Quest alarms registered with Android':
          '${pending.where((p) => p.id > 0 && p.id < timerStatusId).length}',
      'Last scheduling attempt': lastAttempt ??
          prefs.getString('reminder_last_attempt') ??
          'None recorded',
      'Last scheduling error (retained)':
          prefs.getString('reminder_last_error') ?? 'None recorded',
      'Recent scheduling events': (prefs.getStringList('reminder_events') ?? [])
          .reversed
          .take(8)
          .join('\n'),
      'Test alarm registered':
          pending.any((p) => p.id == reminderTestId) ? 'Yes' : 'No',
      ...await _nativeHealth(),
      'Delivery':
          'Registration is not confirmation that an alert was seen or heard.'
    };
  }

  Future<Map<String, String>> _nativeHealth() async {
    if (!usesNativeAlarms) return {};
    final records = await _alarms.records();
    final health = await _alarms.health();
    String next(String kind) {
      final rows = records
          .where((r) => kind == 'daily'
              ? r['kind'] == 'daily'
              : kind == 'test'
                  ? r['kind'] == 'test'
                  : ['main', 'side'].contains(r['kind']))
          .toList()
        ..sort((a, b) => (a['epoch'] as num).compareTo(b['epoch'] as num));
      if (rows.isEmpty) return 'None';
      final r = rows.first;
      return '${DateTime.fromMillisecondsSinceEpoch((r['epoch'] as num).toInt()).toLocal()} · alarm ${r['id']} · ${r['timing']}';
    }

    final events = jsonDecode(health['events'] as String? ?? '[]') as List;
    return {
      'Alarm engine': '${health['engine']}',
      'Device': '${health['device']}',
      'Battery optimization exemption': health['batteryUnrestricted'] == true
          ? 'Exempt'
          : 'Not exempt; check app background settings if delivery fails',
      'Daily alarms registered':
          '${records.where((r) => r['kind'] == 'daily').length}',
      'Main/Side alarms registered': '${records.where((r) => [
            'main',
            'side'
          ].contains(r['kind'])).length}',
      'Alarm token check': records.every((r) => r['tokenPresent'] == true)
          ? 'Saved alarm tokens present (not a delivery receipt)'
          : 'Missing token; use Refresh and repair alarms',
      'Next Daily reminder': next('daily'),
      'Next deadline reminder': next('deadline'),
      'Next test alarm': next('test'),
      'Last receiver error (retained)': health['lastError'] == ''
          ? 'None recorded'
          : NativeReminderAlarms.describeEvent(health['lastError']),
      'Receiver events': events.isEmpty
          ? 'None yet'
          : events.reversed
              .take(8)
              .map(NativeReminderAlarms.describeEvent)
              .join('\n'),
    };
  }

  Future<void> scheduleTestReminder() async {
    if (!_supported) {
      throw StateError('Phone notifications are unavailable on this platform.');
    }
    await init();
    await _checkAllowed(true);
    final precise = _android &&
        await _plugin
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>()
                ?.canScheduleExactNotifications() ==
            true;
    if (usesNativeAlarms) {
      await _cancelLegacy(reminderTestId);
      final result = await _alarms.schedule(
          id: reminderTestId,
          title: 'ProgRPG scheduled test',
          body: 'Background reminder test. No quest progress is changed.',
          payload: '',
          kind: 'test',
          at: now().add(const Duration(minutes: 1)));
      await _record(
          'One-minute test verified: ${result['epoch']} (${result['timing']}); receiver delivery not yet confirmed');
      return;
    }
    await _plugin.zonedSchedule(
        reminderTestId,
        'ProgRPG scheduled test',
        'This is the background scheduling test, not a quest deadline.',
        tz.TZDateTime.from(
            now().add(const Duration(minutes: 1)).toUtc(), tz.UTC),
        _details,
        androidScheduleMode: precise
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime);
    await _record(
        'One-minute test registered${precise ? '' : ' with approximate timing'}');
  }

  bool _initialized = false;
  final Set<int> _completedTimers = {};
  void _rememberCompletion(int id) {
    _completedTimers.add(id);
    if (_completedTimers.length > 256) {
      _completedTimers.remove(_completedTimers.first);
    }
  }

  bool get _supported =>
      _testSupported ?? (!kIsWeb && (Platform.isAndroid || Platform.isIOS));

  Future<void> init() async {
    if (_initialized || !_supported) return;
    try {
      await (_initializing ??= _initialize());
    } catch (_) {
      _initializing = null;
      rethrow;
    }
  }

  Future<void> _initialize() async {
    await _plugin.initialize(
        const InitializationSettings(
            android: AndroidInitializationSettings('ic_notification'),
            iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false)),
        onDidReceiveNotificationResponse: (response) =>
            _receivePayload(response.payload));
    if (_android) {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
              reminderChannel, 'ProgRPG quest reminders',
              importance: Importance.high,
              sound: RawResourceAndroidNotificationSound('reminder_chime')));
    }
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      _receivePayload(launch?.notificationResponse?.payload);
    }
    if (usesNativeAlarms) {
      NativeReminderAlarms.channel.setMethodCallHandler((call) async {
        if (call.method == 'reminderTap') {
          _receivePayload(call.arguments as String?);
        }
      });
      final payload = await _alarms.launchPayload();
      if (payload != null) _receivePayload(payload);
    }
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    if (!_supported) return false;
    await init();
    if (_android) {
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
                largeIcon:
                    DrawableResourceAndroidBitmap('progrpg_notification_large'),
                importance: Importance.high,
                priority: Priority.high,
                playSound: true,
                sound: RawResourceAndroidNotificationSound('reminder_chime')),
            iOS: DarwinNotificationDetails(presentSound: true)));
  }

  Future<void> scheduleTaskReminder(Task task,
          {bool requestPermission = true, bool force = false}) =>
      _serialize(
          () => _scheduleTaskReminder(task, requestPermission, force: force));

  Future<void> _scheduleTaskReminder(Task task, bool request,
      {bool force = false}) async {
    if (!_supported) return;
    await init();
    try {
      if (task.questType == QuestType.daily) {
        if (usesNativeAlarms) {
          await _scheduleNativeDaily(task, request, force: force);
        } else {
          await _scheduleDailyReminder(task, request);
        }
        return;
      }
      if (task.status == TaskStatus.completed ||
          task.dueDate == null ||
          !task.dueDate!.isAfter(now())) {
        await _cancelAlarm(task.id);
        return;
      }
      await _checkAllowed(request);
      final instant = task.reminderAt ??
          task.dueDate!.subtract(const Duration(minutes: 15));
      final pending = await _pendingAlarms();
      final existing = pending.where((p) => p.id == task.id).firstOrNull;
      if (usesNativeAlarms &&
          existing != null &&
          !instant.isAfter(now()) &&
          force) {
        // A one-shot record is removed when its receiver starts. A remaining
        // record can be explicitly repaired without replaying a posted alert.
        await _alarms.schedule(
            id: task.id,
            title: 'Quest due soon: ${task.title}',
            body: 'This quest is due soon. Open ProgRPG to view its deadline.',
            payload: _payload(task),
            kind: task.questType.name,
            at: now().add(const Duration(seconds: 2)),
            deadline: task.dueDate);
        await _record(
            'Quest ${task.id}: overdue alarm registration repaired; delivery not confirmed');
        return;
      }
      if (existing != null &&
          existing.payload == _payload(task) &&
          !instant.isAfter(now())) {
        return;
      }
      if (!instant.isAfter(now())) {
        // A prior registration may already have delivered and been dismissed.
        // Do not replay it just because it no longer appears in pending alarms.
        final state =
            (await SharedPreferences.getInstance()).getString(_key(task));
        if (state == 'registered' || state == 'immediate') return;
        await _cancelAlarm(task.id);
        await _postDueSoon(task, request: false);
        return;
      }
      if (usesNativeAlarms) {
        await _cancelLegacy(task.id);
      } else {
        await _plugin.cancel(task.id);
      }
      final precise = _android &&
          await _plugin
                  .resolvePlatformSpecificImplementation<
                      AndroidFlutterLocalNotificationsPlugin>()
                  ?.canScheduleExactNotifications() ==
              true;
      final due = task.dueDate!.toLocal();
      if (usesNativeAlarms) {
        await _alarms.schedule(
            id: task.id,
            title: 'Quest due soon: ${task.title}',
            body:
                'Due ${due.month}/${due.day} at ${due.hour.toString().padLeft(2, '0')}:${due.minute.toString().padLeft(2, '0')}',
            payload: _payload(task),
            kind: task.questType.name,
            at: instant,
            deadline: task.dueDate);
      } else {
        await _plugin.zonedSchedule(
            task.id,
            'Quest due soon: ${task.title}',
            'Due ${due.month}/${due.day} at ${due.hour.toString().padLeft(2, '0')}:${due.minute.toString().padLeft(2, '0')}',
            tz.TZDateTime.from(instant.toUtc(), tz.UTC),
            _details,
            payload: _payload(task),
            androidScheduleMode: precise
                ? AndroidScheduleMode.exactAllowWhileIdle
                : AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime);
      }
      await _mark(task, 'registered');
      await _record(
          'Quest ${task.id}: registered for ${instant.toLocal().toIso8601String()} (${precise ? 'precise' : 'approximate'})');
    } catch (error) {
      if (task.dueDate != null) await _mark(task, 'blocked');
      await _record(
          error is StateError
              ? error.message.toString()
              : 'Reminder scheduling failed (${error is PlatformException ? error.code : error.runtimeType}). Open reminder diagnostics and retry.',
          error: true);
      rethrow;
    }
  }

  Future<void> _scheduleNativeDaily(Task task, bool request,
      {bool force = false}) async {
    if (task.dailyReminderMinute == null) {
      await _cancelAlarm(task.id);
      return;
    }
    await _checkAllowed(request);
    final local = now().toLocal();
    final day =
        '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
    final payload = jsonEncode({
      'kind': 'quest',
      'taskId': task.id,
      'userId': task.userId,
      'dailyMinute': task.dailyReminderMinute,
      'title': task.title,
      'starts': day,
      'skipToday':
          task.status == TaskStatus.completed && task.occurrenceDay == day
    });
    final existing =
        (await _alarms.records()).where((r) => r['id'] == task.id).firstOrNull;
    final precise = await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.canScheduleExactNotifications() ==
        true;
    if (!force &&
        existing != null &&
        existing['payload'] == payload &&
        existing['timing'] == (precise ? 'precise' : 'approximate') &&
        existing['tokenPresent'] == true &&
        DateTime.fromMillisecondsSinceEpoch((existing['epoch'] as num).toInt())
            .isAfter(now())) {
      return;
    }
    await _cancelLegacy(task.id);
    final result = await _alarms.schedule(
        id: task.id,
        title: 'Daily quest: ${task.title}',
        body: 'Time for ${task.title}. Open ProgRPG to record your progress.',
        payload: payload,
        kind: 'daily',
        dailyMinute: task.dailyReminderMinute,
        skipToday:
            task.status == TaskStatus.completed && task.occurrenceDay == day);
    await _record(
        'Daily quest ${task.id}: native alarm verified for ${result['epoch']} (${result['timing']})');
  }

  Future<void> _scheduleDailyReminder(Task task, bool request) async {
    if (task.dailyReminderMinute == null) {
      await _plugin.cancel(task.id);
      return;
    }
    if (!_zonesReady) {
      tz_data.initializeTimeZones();
      _zonesReady = true;
    }
    final zone = tz.getLocation(await timeZoneName());
    final next = dailyReminderTime(task, now(), zone);
    if (next == null) throw StateError('Choose a valid Daily reminder time.');
    await _checkAllowed(request);
    final payload = jsonEncode({
      'kind': 'quest',
      'taskId': task.id,
      'userId': task.userId,
      'dailyMinute': task.dailyReminderMinute,
      'title': task.title,
      'zone': zone.name,
      'starts': '${next.year}-${next.month}-${next.day}'
    });
    final pending = await _pendingAlarms();
    if (pending.any((p) => p.id == task.id && p.payload == payload)) return;
    final precise = !_android ||
        await _plugin
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>()
                ?.canScheduleExactNotifications() ==
            true;
    await _plugin.cancel(task.id);
    await _plugin.zonedSchedule(
        task.id,
        'Daily quest: ${task.title}',
        'Time for ${task.title}. Open ProgRPG to record your progress.',
        next,
        _details,
        payload: payload,
        matchDateTimeComponents: DateTimeComponents.time,
        androidScheduleMode: precise
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime);
    await _record(
        'Daily quest ${task.id}: recurring local-time reminder registered (${precise ? 'precise' : 'approximate'}).');
  }

  Future<bool> enablePreciseReminders() async {
    if (!_supported) return false;
    await init();
    if (!await requestPermissions()) return false;
    if (!_android) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.canScheduleExactNotifications() == true ||
        await android?.requestExactAlarmsPermission() == true;
  }

  Future<void> cancelReminder(int id) async {
    if (!_supported) return;
    await init();
    await _cancelAlarm(id);
    await _plugin.cancel(-id);
  }

  Future<void> showDueSoon(Task task) => _serialize(() => _postDueSoon(task));
  Future<void> _postDueSoon(Task task, {bool request = true}) async {
    if (!_supported ||
        task.questType == QuestType.daily ||
        task.status != TaskStatus.pending ||
        task.dueDate == null ||
        !task.dueDate!.isAfter(now())) {
      return;
    }
    await init();
    try {
      await _checkAllowed(request);
      if ((await SharedPreferences.getInstance()).getString(_key(task)) ==
          'immediate') {
        return;
      }
      await _plugin.show(
          task.id,
          'Quest due soon: ${task.title}',
          'Due ${task.dueDate!.toLocal().toString().substring(0, 16)}',
          _details,
          payload: _payload(task));
      await _mark(task, 'immediate');
      await _record(
          'Quest ${task.id}: immediate alert posted; delivery not verified');
    } catch (error) {
      await _mark(task, 'blocked');
      await _record(
          error is StateError
              ? error.message.toString()
              : 'Reminder could not be posted (${error.runtimeType}).',
          error: true);
      rethrow;
    }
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
          largeIcon:
              DrawableResourceAndroidBitmap('progrpg_notification_large'),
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
    if (usesNativeAlarms) await _alarms.cancelAll();
    await _plugin.cancelAll();
    final prefs = await SharedPreferences.getInstance();
    for (final key
        in prefs.getKeys().where((k) => k.startsWith('quest_notice_'))) {
      await prefs.remove(key);
    }
    _completedTimers.clear();
    await reconcile(tasks);
  }

  Future<void> reconcile(List<Task> tasks, {bool force = false}) async {
    if (!_supported) return;
    await init();
    // Retire legacy scheduled quest alarms on upgrade. Immediate notifications
    // and timer alarms keep their existing plugin implementation.
    if (usesNativeAlarms) {
      List<PendingNotificationRequest> legacyRequests = [];
      try {
        legacyRequests = await _plugin.pendingNotificationRequests();
      } catch (_) {
        await _record(
            'Legacy alarm cache could not be read; native repair continues.',
            error: true);
      }
      for (final legacy in legacyRequests) {
        if ((legacy.id > 0 && legacy.id < timerStatusId) ||
            legacy.id == reminderTestId) {
          await _cancelLegacy(legacy.id);
        }
      }
    }
    final ids = tasks.expand((t) => [t.id, -t.id]).toSet();
    for (final pending in await _pendingAlarms()) {
      if (pending.id >= timerStatusId) continue;
      if (!ids.contains(pending.id)) await _cancelAlarm(pending.id);
    }
    String? failure;
    for (final task in tasks) {
      try {
        await scheduleTaskReminder(task,
            requestPermission: false, force: force);
      } catch (_) {
        failure =
            reminderWarning.value ?? 'Phone reminders could not be refreshed.';
      }
    }
    reminderWarning.value = failure;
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
        '${s.mode.name.toUpperCase()} â€¢ ${s.state}',
        'Open ProgRPG â†’ Timer to manage this session.',
        NotificationDetails(
            android: AndroidNotificationDetails('timer_status', 'Active timer',
                largeIcon: const DrawableResourceAndroidBitmap(
                    'progrpg_notification_large'),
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
    final precise = _android &&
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
          largeIcon:
              const DrawableResourceAndroidBitmap('progrpg_notification_large'),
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
