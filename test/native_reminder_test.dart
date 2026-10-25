import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/services/notification_service.dart';
import 'package:progress_tracker/widgets/reminder_health_panel.dart';
import 'final_refinement_flow_test.dart' show Fixture, drain;
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
  const native = MethodChannel('progrpg/reminders');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late NotificationService service;
  late DateTime now;
  late Map<int, Map<String, dynamic>> records;
  late List<MethodCall> calls, pluginCalls;
  late List<Map<String, dynamic>> legacy;
  var dropRecord = false, tokenPresent = true, precise = true;
  String? launch;
  Task daily({TaskStatus status = TaskStatus.pending}) => Task(
      id: 9,
      goalId: 1,
      userId: 1,
      title: 'Private lunch title',
      questType: QuestType.daily,
      dailyReminderMinute: 720,
      status: status,
      occurrenceDay:
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}');
  Task project() => Task(
      id: 3,
      goalId: 1,
      userId: 1,
      title: 'Private project',
      dueDate: now.add(const Duration(hours: 1)),
      reminderAt: now.add(const Duration(minutes: 45)));
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    now = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 11);
    records = {};
    calls = [];
    pluginCalls = [];
    legacy = [];
    dropRecord = false;
    tokenPresent = true;
    precise = true;
    launch = null;
    messenger.setMockMethodCallHandler(plugin, (call) async {
      pluginCalls.add(call);
      switch (call.method) {
        case 'initialize':
          return true;
        case 'getNotificationAppLaunchDetails':
          return {'notificationLaunchedApp': false};
        case 'requestNotificationsPermission':
        case 'areNotificationsEnabled':
          return true;
        case 'canScheduleExactNotifications':
          return precise;
        case 'getNotificationChannels':
          return <Map<String, dynamic>>[];
        case 'pendingNotificationRequests':
          return legacy;
        case 'cancel':
          legacy.removeWhere((r) => r['id'] == call.arguments['id']);
          return null;
        case 'cancelAll':
          legacy.clear();
          return null;
        default:
          return null;
      }
    });
    messenger.setMockMethodCallHandler(native, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'launchPayload':
          return launch;
        case 'pending':
          return records.values.toList();
        case 'cancel':
          records.remove(call.arguments);
          return null;
        case 'cancelAll':
          records.clear();
          return null;
        case 'schedule':
          final args = Map<String, dynamic>.from(call.arguments as Map);
          final id = args['id'] as int;
          final epoch = args['dailyMinute'] != null
              ? now
                  .add(Duration(hours: args['skipToday'] == true ? 25 : 1))
                  .millisecondsSinceEpoch
              : args['epoch'];
          if (!dropRecord) {
            records[id] = {
              ...args,
              'epoch': epoch,
              'timing': precise ? 'precise' : 'approximate',
              'tokenPresent': tokenPresent
            };
          }
          return {'id': id, 'epoch': epoch, 'timing': 'precise'};
        case 'health':
          return {
            'engine': 'Native Android AlarmManager v1',
            'device': 'vivo · Android 15',
            'batteryUnrestricted': false,
            'events': jsonEncode([
              {
                'id': NotificationService.reminderTestId,
                'at': now.millisecondsSinceEpoch,
                'state': 'receiver_started',
                'detail': 'expected=123'
              },
              {
                'id': NotificationService.reminderTestId,
                'at': now.millisecondsSinceEpoch,
                'state': 'posted',
                'detail':
                    'Android accepted notify(); visibility/sound not confirmed'
              }
            ]),
            'lastError': jsonEncode({
              'id': 9,
              'at': now.millisecondsSinceEpoch,
              'state': 'delivery_error',
              'detail': 'SecurityException'
            })
          };
        default:
          return null;
      }
    });
    service = NotificationService.testing(nativeAndroid: true)..now = () => now;
  });
  tearDown(() {
    service.questTap.dispose();
    service.reminderWarning.dispose();
    messenger.setMockMethodCallHandler(plugin, null);
    messenger.setMockMethodCallHandler(native, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
      'Daily, deadline and test alarms use native scheduling and show separate verified records',
      () async {
    service.timeZoneName = () async => throw StateError('Non-IANA device zone');
    await service.scheduleTaskReminder(daily());
    await service.scheduleTaskReminder(project());
    await service.scheduleTestReminder();
    expect(calls.where((c) => c.method == 'schedule'), hasLength(3));
    expect(pluginCalls.where((c) => c.method == 'zonedSchedule'), isEmpty);
    final health = await service.reminderHealth();
    expect(health['Daily alarms registered'], '1');
    expect(health['Main/Side alarms registered'], '1');
    expect(health['Quest alarms registered with Android'], '2');
    expect(health['Test alarm registered'], 'Yes');
    expect(health['Next Daily reminder'], contains('alarm 9'));
    expect(health['Next test alarm'],
        contains('${NotificationService.reminderTestId}'));
    expect(health.values.join(), isNot(contains('Private lunch title')));
  });

  test(
      'Native acknowledgement without saved token fails and later success keeps prior error',
      () async {
    dropRecord = true;
    await expectLater(service.scheduleTaskReminder(daily()), throwsStateError);
    expect(service.reminderWarning.value, contains('verification failed'));
    dropRecord = false;
    await service.scheduleTestReminder();
    final health = await service.reminderHealth();
    expect(health['Last scheduling attempt'], contains('test verified'));
    expect(health['Last scheduling error (retained)'],
        contains('verification failed'));
    expect(health['Daily alarms registered'], '0');
  });

  test('Missing token is detected instead of claiming registration succeeded',
      () async {
    tokenPresent = false;
    await expectLater(
        service.scheduleTaskReminder(project()), throwsStateError);
    final health = await service.reminderHealth();
    expect(health['Alarm token check'], contains('Missing token'));
    tokenPresent = true;
    await service.reconcile([project()]);
    expect((await service.reminderHealth())['Alarm token check'],
        contains('tokens present'));
  });

  test(
      'Completion moves Daily reminder to tomorrow; disabling and deleting cancel native alarms',
      () async {
    await service.scheduleTaskReminder(daily());
    await service.scheduleTaskReminder(daily(status: TaskStatus.completed));
    expect(records[9]!['skipToday'], isTrue);
    await service
        .scheduleTaskReminder(daily().copyWith(dailyReminderMinute: null));
    expect(records, isEmpty);
    await service.scheduleTaskReminder(project());
    await service
        .scheduleTaskReminder(project().copyWith(status: TaskStatus.completed));
    expect(records, isEmpty);
    await service.scheduleTaskReminder(daily());
    await service.cancelReminder(9);
    expect(records, isEmpty);
  });

  test(
      'Upgrade retires legacy alarms and reconcile preserves native test, removes stale quests',
      () async {
    legacy.addAll([
      {'id': 77, 'title': 'Old', 'body': '', 'payload': ''},
      {
        'id': NotificationService.reminderTestId,
        'title': 'Old test',
        'body': '',
        'payload': ''
      }
    ]);
    await service.scheduleTestReminder();
    await service.scheduleTaskReminder(daily());
    await service.reconcile([]);
    expect(legacy, isEmpty);
    expect(records.keys, [NotificationService.reminderTestId]);
  });

  test(
      'Receiver evidence and retained native errors do not claim a user saw an alert',
      () async {
    final health = await service.reminderHealth();
    expect(health['Receiver events'], contains('receiver_started'));
    expect(
        health['Receiver events'], contains('visibility/sound not confirmed'));
    expect(health['Last receiver error (retained)'],
        contains('SecurityException'));
    expect(health['Battery optimization exemption'], contains('Not exempt'));
  });

  test(
      'Cold native notification tap restores quest routing; restore clears native alarms',
      () async {
    launch = jsonEncode({'kind': 'quest', 'taskId': 9, 'userId': 1});
    await service.init();
    expect(service.questTap.value?['taskId'], 9);
    await service.scheduleTaskReminder(daily());
    await service.resetAfterRestore([]);
    expect(records, isEmpty);
  });

  test(
      'Explicit repair re-arms Daily and stuck deadline records without replaying removed one-shots',
      () async {
    final task = project();
    await service.scheduleTaskReminder(daily());
    await service.scheduleTaskReminder(task);
    final count = calls.where((c) => c.method == 'schedule').length;
    await service.reconcile([daily(), task], force: true);
    expect(calls.where((c) => c.method == 'schedule').length, count + 2);
    now = now.add(const Duration(minutes: 46));
    await service.reconcile([task], force: true);
    expect(records[3]!['epoch'],
        now.add(const Duration(seconds: 2)).millisecondsSinceEpoch);
    records.remove(3); // Native receiver removes a one-shot before posting it.
    final after = calls.where((c) => c.method == 'schedule').length;
    await service.reconcile([task], force: true);
    expect(calls.where((c) => c.method == 'schedule').length, after);
  });

  test(
      'Daily alarm switches to approximate registration when precise access is revoked',
      () async {
    await service.scheduleTaskReminder(daily());
    expect(records[9]!['timing'], 'precise');
    precise = false;
    await service.reconcile([daily()]);
    expect(records[9]!['timing'], 'approximate');
    expect(calls.where((c) => c.method == 'schedule'), hasLength(2));
  });

  testWidgets(
      'Detailed reminder diagnostics remain scrollable at 320 pixels and enlarged text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts(tester);
    final fixture = Fixture();
    await tester.runAsync(fixture.init);
    addTearDown(fixture.dispose);
    await tester.runAsync(() => service.scheduleTaskReminder(daily()));
    final boundary = GlobalKey();
    await tester.pumpWidget(fixture.app(
        Builder(
            builder: (context) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(1.5)),
                  child: Scaffold(
                      body: ListView(
                          children: [ReminderHealthPanel(service: service)])),
                )),
        boundary: boundary));
    await drain(tester);
    await tester.tap(find.text('Settings and notification tests'));
    await drain(tester);
    expect(find.textContaining('Daily alarms registered: 1'), findsOneWidget);
    await tester.ensureVisible(find.text('Refresh and repair alarms'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await capture(tester, boundary, 'reminder-native-diagnostics', 390);
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });
}
