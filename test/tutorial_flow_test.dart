import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:progress_tracker/models/guide_content.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/screens/dashboard_screen.dart';
import 'package:progress_tracker/screens/tutorial_library_screen.dart';
import 'package:progress_tracker/screens/saved_activities_screen.dart';
import 'package:progress_tracker/services/tutorial_store.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/widgets/activity_stopped_notice.dart';
import 'package:progress_tracker/widgets/tutorial/guided_tour_host.dart';
import 'final_refinement_flow_test.dart' show Fixture;
import 'timer_layout_test.dart' show fonts, capture;

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  late Fixture f;
  Future<void> prepare(WidgetTester tester,
      {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts(tester);
    f = Fixture();
    await tester.runAsync(f.init);
    addTearDown(f.dispose);
  }

  Widget reduced(Widget child, {double scale = 1}) => Builder(
      builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              disableAnimations: true, textScaler: TextScaler.linear(scale)),
          child: child));
  Future<void> press(WidgetTester t, String id) async {
    final button = find.byKey(ValueKey(id));
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await settle(t);
  }

  testWidgets(
      'Real dashboard offers new-profile tour, navigates seven steps, preserves real data',
      (t) async {
    await prepare(t);
    final boundary = GlobalKey();
    late List<Map<String, Object?>> tasks, player, sessions;
    await t.runAsync(() async {
      final db = await f.db.database;
      tasks = await db.query('tasks');
      player = await db.query('player_state');
      sessions = await db.query('timer_sessions');
    });
    await t.pumpWidget(f.app(
        reduced(const DashboardScreen(offerTutorial: true)),
        boundary: boundary));
    await settle(t);
    expect(find.text('Welcome, adventurer!'), findsOneWidget);
    await capture(t, boundary, 'pip-welcome', 390);
    await press(t, 'guide-start');
    for (var i = 0; i < introductoryTour.length; i++) {
      expect(find.text(introductoryTour[i].title), findsOneWidget);
      if (i == 1) {
        await press(t, 'guide-back');
        expect(find.text(introductoryTour.first.title), findsOneWidget);
        await press(t, 'guide-next');
      }
      if (i == 3) await capture(t, boundary, 'pip-timer-tour', 390);
      await press(t, 'guide-next');
    }
    expect(find.byKey(const ValueKey('guide-title')), findsNothing);
    await t.runAsync(() async {
      final db = await f.db.database;
      expect((await TutorialStore(f.db).load())!.status, 'completed');
      expect(await db.query('tasks'), tasks);
      expect(await db.query('player_state'), player);
      expect(await db.query('timer_sessions'), sessions);
    });
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Tour resumes saved step, adapts to landscape and large text, Skip persists',
      (t) async {
    await prepare(t, size: const Size(320, 740));
    await t.runAsync(
        () => TutorialStore(f.db).update(status: 'active', step: 'timer'));
    await t.pumpWidget(
        f.app(reduced(const DashboardScreen(offerTutorial: true), scale: 2)));
    await settle(t);
    expect(find.text('Resume tour'), findsOneWidget);
    await press(t, 'guide-start');
    expect(find.text('Focus on real effort'), findsOneWidget);
    t.view.physicalSize = const Size(844, 390);
    await settle(t);
    await press(t, 'guide-skip');
    await t.runAsync(() async =>
        expect((await TutorialStore(f.db).load())!.status, 'skipped'));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Active timer prevents onboarding or replay and keeps the session untouched',
      (t) async {
    await prepare(t);
    await t.runAsync(() => f.timer.start(TimerMode.busy,
        label: 'Working', target: const Duration(minutes: 25)));
    final id = f.timer.session!.id;
    final host = GlobalKey<GuidedTourHostState>();
    await t.pumpWidget(f.app(reduced(GuidedTourHost(
        key: host,
        targets: const {},
        onPage: (_) async {},
        currentPage: () => 0,
        onCreate: () async {},
        child: const Scaffold(body: Text('Underlying'))))));
    final offered = host.currentState!.offerIfEligible();
    await settle(t);
    await offered;
    expect(host.currentState!.isOpen, isFalse);
    final replay = host.currentState!.replay();
    await settle(t);
    await replay;
    expect(host.currentState!.isOpen, isFalse);
    expect(f.timer.session!.id, id);
    expect(f.timer.session!.isRunning, isTrue);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Lessons mark as read without starting timer or creating quests',
      (t) async {
    await prepare(t);
    await t.pumpWidget(
        f.app(reduced(GuideLessonScreen(lesson: guideLessons.first))));
    await settle(t);
    for (var i = 0; i < guideLessons.first.pages.length - 1; i++) {
      await t.ensureVisible(find.text('Next'));
      await t.tap(find.text('Next'));
      await settle(t);
    }
    await t.ensureVisible(find.text('Finish lesson'));
    await t.tap(find.text('Finish lesson'));
    await settle(t);
    await t.runAsync(() async => expect(
        (await TutorialStore(f.db).load())!.lessons, contains('quests')));
    expect(f.timer.session, isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Stop notice replaces backlog, expires and keeps Undo and explicit close',
      (t) async {
    var undone = 0;
    late BuildContext ctx;
    await t.pumpWidget(
        MaterialApp(home: Scaffold(body: Builder(builder: (context) {
      ctx = context;
      return const Text('Timer');
    }))));
    showActivityStoppedNotice(ctx, () => undone++);
    await t.pumpAndSettle();
    showActivityStoppedNotice(ctx, () => undone++);
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(undone, 1);
    expect(find.byType(SnackBar), findsNothing);
    showActivityStoppedNotice(ctx, () => undone++);
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    showActivityStoppedNotice(ctx, () => undone++);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Screen-reader notice retains Undo until explicitly closed',
      (t) async {
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(
        home: MediaQuery(
      data: const MediaQueryData(accessibleNavigation: true),
      child: Scaffold(body: Builder(builder: (context) {
        ctx = context;
        return const Text('Timer');
      })),
    )));
    showActivityStoppedNotice(ctx, () {});
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 10));
    expect(find.text('Undo'), findsOneWidget);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
      'Leaving saved activities clears its stop notice and keeps recorded time',
      (t) async {
    await prepare(t);
    await t.runAsync(() async {
      await f.timer.start(TimerMode.busy,
          label: 'Research', target: const Duration(minutes: 10));
      f.now = f.now.add(const Duration(minutes: 2));
      await f.timer.command('end');
    });
    await t.pumpWidget(f.app(Builder(
        builder: (context) => Scaffold(
                body: TextButton(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SavedActivitiesScreen())),
              child: const Text('Saved'),
            )))));
    await t.tap(find.text('Saved'));
    await settle(t);
    await t.tap(find.text('Stop activity'));
    await settle(t);
    expect(find.text('Undo'), findsOneWidget);
    await t.pageBack();
    await settle(t);
    expect(find.byType(SnackBar), findsNothing);
    expect(f.timer.savedActivityCount, 0);
    await t.runAsync(() async => expect(
        (await f.db.timerRecord(f.timer.session!.id))!.activeMs,
        const Duration(minutes: 2).inMilliseconds));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Suspending an in-flight replay cannot reopen overlay after navigation',
      (t) async {
    await prepare(t);
    final host = GlobalKey<GuidedTourHostState>();
    var navigations = 0;
    await t.pumpWidget(f.app(reduced(GuidedTourHost(
        key: host,
        targets: const {},
        onPage: (_) async {
          navigations++;
        },
        currentPage: () => 0,
        onCreate: () async {},
        child: const Scaffold(body: Text('Home'))))));
    final replay = host.currentState!.replay();
    // _available yields before Replay begins; allow it to reach its database write.
    await t.pump();
    host.currentState!.suspend();
    await settle(t);
    await replay;
    expect(host.currentState!.isOpen, isFalse);
    expect(navigations, 0);
    await t.pumpWidget(const SizedBox());
  });
}
