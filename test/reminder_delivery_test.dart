import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  late NotificationService service;
  late DateTime now;
  late DateTime baseline;
  late List<MethodCall> calls;
  late List<Map<String, dynamic>> pending;
  var allowed = true, precise = true, blocked = false, failSchedule = false;
  String? launchPayload;
  Task quest({int minutes = 60}) => Task(
      id: 3,
      goalId: 1,
      userId: 1,
      title: 'Private task title',
      dueDate: baseline.add(Duration(minutes: minutes)),
      reminderAt: baseline.add(Duration(minutes: minutes - 15)));
  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    // The plugin validates against the real wall clock before calling native
    // code, so keep the fixture future-dated while advancing our service clock.
    final futureDay = DateTime.now().add(const Duration(days: 2));
    baseline = DateTime(futureDay.year, futureDay.month, futureDay.day, 12);
    now = baseline;
    calls = [];
    pending = [];
    allowed = true;
    precise = true;
    blocked = false;
    failSchedule = false;
    launchPayload = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      final args = call.arguments;
      switch (call.method) {
        case 'initialize':
          return true;
        case 'getNotificationAppLaunchDetails':
          return {
            'notificationLaunchedApp': launchPayload != null,
            'notificationResponse': launchPayload == null
                ? null
                : {
                    'notificationId': 3,
                    'notificationResponseType': 0,
                    'payload': launchPayload
                  }
          };
        case 'requestNotificationsPermission':
        case 'areNotificationsEnabled':
          return allowed;
        case 'canScheduleExactNotifications':
        case 'requestExactAlarmsPermission':
          return precise;
        case 'getNotificationChannels':
          return [
            {
              'id': NotificationService.reminderChannel,
              'name': 'Quest reminders',
              'importance': blocked ? 0 : 4,
              'playSound': true,
              'showBadge': true,
              'enableLights': false,
              'enableVibration': true,
              'ledColor': 0,
              'audioAttributesUsage': 5
            }
          ];
        case 'pendingNotificationRequests':
          return pending;
        case 'cancel':
          pending.removeWhere((p) => p['id'] == args['id']);
          return null;
        case 'cancelAll':
          pending.clear();
          return null;
        case 'zonedSchedule':
          if (failSchedule) throw PlatformException(code: 'SCHEDULE_FAILED');
          pending.add({
            'id': args['id'],
            'title': args['title'],
            'body': args['body'],
            'payload': args['payload']
          });
          return null;
        default:
          return null;
      }
    });
    service = NotificationService.testing()..now = () => now;
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    service.questTap.dispose();
    service.reminderWarning.dispose();
  });
  test('future alarm uses precise/approximate modes and a valid quest route',
      () async {
    await service.scheduleTaskReminder(quest());
    var args =
        calls.lastWhere((c) => c.method == 'zonedSchedule').arguments as Map;
    expect(DateTime.parse('${args['scheduledDateTime']}Z'),
        quest().reminderAt!.toUtc());
    expect(jsonDecode(args['payload'])['taskId'], 3);
    final exact = (args['platformSpecifics'] as Map)['scheduleMode'];
    expect(exact, 'exactAllowWhileIdle');
    precise = false;
    await service.scheduleTaskReminder(quest(minutes: 90));
    args = calls.lastWhere((c) => c.method == 'zonedSchedule').arguments as Map;
    expect((args['platformSpecifics'] as Map)['scheduleMode'],
        'inexactAllowWhileIdle');
    final health = await service.reminderHealth();
    expect(health['Reminder timing'], contains('Approximate'));
    expect(health.values.join(), isNot(contains('Private task title')));
  });
  test('denied permission is visible and grants one catch-up after recovery',
      () async {
    final task = quest(minutes: 10);
    allowed = false;
    await expectLater(service.scheduleTaskReminder(task), throwsStateError);
    expect(service.reminderWarning.value, contains('blocked'));
    allowed = true;
    await service.reconcile([task]);
    await service.reconcile([task]);
    expect(calls.where((c) => c.method == 'show'), hasLength(1));
  });
  test(
      'channel block and schedule exceptions are surfaced; one failing quest does not stop others',
      () async {
    blocked = true;
    await expectLater(service.scheduleTaskReminder(quest()), throwsStateError);
    expect(service.reminderWarning.value, contains('channel'));
    blocked = false;
    failSchedule = true;
    await service.reconcile([quest()]);
    expect(service.reminderWarning.value, isNotNull);
    failSchedule = false;
    await service.reconcile([quest()]);
    expect(service.reminderWarning.value, isNull);
  });
  test(
      'known registered alarm is not cancelled/replayed after its scheduled time',
      () async {
    final task = quest();
    await service.scheduleTaskReminder(task);
    now = now.add(const Duration(minutes: 46));
    calls.clear();
    await service.reconcile([task]);
    expect(calls.where((c) => c.method == 'cancel'), isEmpty);
    expect(calls.where((c) => c.method == 'show'), isEmpty);
    pending.clear();
    await service.reconcile([task]);
    expect(calls.where((c) => c.method == 'show'), isEmpty);
  });
  test(
      'one-minute background test survives reconciliation and completion cancels quest alarm',
      () async {
    await service.scheduleTestReminder();
    await service.scheduleTaskReminder(quest());
    await service.reconcile([quest().copyWith(status: TaskStatus.completed)]);
    expect(pending.map((p) => p['id']),
        contains(NotificationService.reminderTestId));
    expect(pending.map((p) => p['id']), isNot(contains(3)));
  });
  test(
      'cold notification launch captures owner/task; malformed payload is ignored',
      () async {
    launchPayload = jsonEncode({'kind': 'quest', 'taskId': 3, 'userId': 1});
    await service.init();
    expect(service.questTap.value?['taskId'], 3);
    final another = NotificationService.testing();
    launchPayload = 'bad-json';
    await another.init();
    expect(another.questTap.value, isNull);
    another.questTap.dispose();
    another.reminderWarning.dispose();
  });
  test(
      'Daily reminder is a recurring local-time alarm, completion shifts it, edits replace it and disabling cancels',
      () async {
    final task = Task(
        id: 9,
        goalId: 1,
        userId: 1,
        title: 'Lunch',
        questType: QuestType.daily,
        dailyReminderMinute: 720,
        occurrenceDay:
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}');
    now = now.subtract(const Duration(hours: 1));
    await service.scheduleTaskReminder(task);
    var args =
        calls.lastWhere((c) => c.method == 'zonedSchedule').arguments as Map;
    expect(args['matchDateTimeComponents'], 0);
    expect(DateTime.parse('${args['scheduledDateTime']}Z').hour, 12);
    expect(jsonDecode(args['payload'])['dailyMinute'], 720);
    final scheduled = calls.where((c) => c.method == 'zonedSchedule').length;
    await service.reconcile([task]);
    expect(calls.where((c) => c.method == 'zonedSchedule').length, scheduled);
    await service
        .scheduleTaskReminder(task.copyWith(status: TaskStatus.completed));
    args = calls.lastWhere((c) => c.method == 'zonedSchedule').arguments as Map;
    expect(DateTime.parse('${args['scheduledDateTime']}Z').day,
        now.add(const Duration(days: 1)).day);
    await service.scheduleTaskReminder(task.copyWith(title: 'Lunch break'));
    expect(pending.single['title'], 'Daily quest: Lunch break');
    await service
        .scheduleTaskReminder(task.copyWith(dailyReminderMinute: null));
    expect(pending, isEmpty);
  });
  test(
      'Daily reminders use approximate scheduling when exact alarms are denied and stay recoverable after notification denial',
      () async {
    final task = Task(
        id: 9,
        goalId: 1,
        userId: 1,
        title: 'Lunch',
        questType: QuestType.daily,
        dailyReminderMinute: 780);
    precise = false;
    await service.scheduleTaskReminder(task);
    final args =
        calls.lastWhere((c) => c.method == 'zonedSchedule').arguments as Map;
    expect((args['platformSpecifics'] as Map)['scheduleMode'],
        'inexactAllowWhileIdle');
    allowed = false;
    await expectLater(service.scheduleTaskReminder(task), throwsStateError);
    expect(service.reminderWarning.value, contains('blocked'));
    allowed = true;
    await service.reconcile([task]);
    expect(service.reminderWarning.value, isNull);
  });
}
