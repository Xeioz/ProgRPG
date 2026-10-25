import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show inMemoryDatabasePath;
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/pixel/pixel_motion.dart';
import 'package:progress_tracker/widgets/pixel/pixel_widgets.dart';
import 'package:progress_tracker/widgets/pixel/compass_chart.dart';
import 'package:progress_tracker/widgets/pixel/potion_tube.dart';
import 'package:progress_tracker/widgets/tutorial/pip_hint.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  Widget app(Widget child, {bool reduce = false, bool visible = true}) =>
      MaterialApp(
          theme: PixelTheme.theme,
          home: Builder(
              builder: (context) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(disableAnimations: reduce),
                  child: TickerMode(
                      enabled: visible, child: Scaffold(body: child)))));

  testWidgets(
      'Motion completes, interpolates corrections and does not replay unchanged data',
      (t) async {
    var seen = -1.0;
    Widget value(double n, {bool visible = true, bool reduce = false}) => app(
        PixelValues(
            values: [n],
            builder: (_, values, phase) {
              seen = values.first;
              return const SizedBox();
            }),
        visible: visible,
        reduce: reduce);
    await t.pumpWidget(value(100));
    expect(seen, 0);
    await t.pump(const Duration(milliseconds: 200));
    expect(seen, inExclusiveRange(0, 100));
    await t.pumpAndSettle();
    expect(seen, 100);
    await t.pumpWidget(value(100));
    expect(seen, 100);
    await t.pump(const Duration(milliseconds: 100));
    expect(seen, 100);
    // MaterialApp also animates its rebuilt theme; let that unrelated motion end.
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
    await t.pumpWidget(value(40));
    await t.pump(const Duration(milliseconds: 200));
    expect(seen, inExclusiveRange(40, 100));
    await t.pumpAndSettle();
    expect(seen, 40);
    await t.pumpWidget(value(80, visible: false));
    expect(seen, 80);
    await t.pumpWidget(value(80));
    expect(seen, 80);
    await t.pumpAndSettle();
    await t.pumpWidget(value(90, reduce: true));
    expect(seen, 90);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Progress and counted totals expose final semantics during visual motion',
      (t) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(app(const Column(children: [
      PixelProgressBar(value: .8, label: 'Reading'),
      PixelCount(value: 27),
    ])));
    expect(find.bySemanticsLabel('27'), findsOneWidget);
    expect(find.bySemanticsLabel('Reading'), findsOneWidget);
    expect(
        t.getSemantics(find.bySemanticsLabel('Reading')).value, '80 percent');
    await t.pumpAndSettle();
    expect(find.text('27'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  testWidgets(
      'Chart selection updates center; finite tubes and Pip tips settle',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await fonts(t);
    final boundary = GlobalKey();
    await t.pumpWidget(MaterialApp(
        theme: PixelTheme.theme,
        home: Scaffold(
            body: RepaintBoundary(
                key: boundary,
                child: ListView(children: const [
                  CompassChart(
                      title: 'QUEST PROGRESS',
                      totalLabel: 'Completed',
                      totalValue: '27',
                      emptyLabel: 'No quests',
                      explanation: 'Recorded completions',
                      slices: [
                        CompassSlice(
                            'Daily', 20, TrackerColors.blue, '20 completed'),
                        CompassSlice(
                            'Main', 4, TrackerColors.red, '4 completed'),
                        CompassSlice(
                            'Side', 3, TrackerColors.yellow, '3 completed'),
                      ]),
                  PotionTube(
                      fractions: [.5, .2],
                      colors: [TrackerColors.blue, TrackerColors.red]),
                  PipHint(message: 'Pip: Pick one next step.'),
                ])))));
    await t.pump(const Duration(milliseconds: 220));
    await capture(t, boundary, 'final-chart-filling', 390);
    await t.pumpAndSettle();
    await capture(t, boundary, 'final-chart-filled', 390);
    await t.ensureVisible(find.text('Side  3'));
    await t.tap(find.text('Side  3'));
    await t.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Selected Side: 3 completed'), findsOneWidget);
    await t.ensureVisible(find.byTooltip('Dismiss Pip tip'));
    await t.tap(find.byTooltip('Dismiss Pip tip'));
    await t.pumpAndSettle();
    expect(find.text('Pip: Pick one next step.'), findsNothing);
    await t.pumpWidget(const SizedBox());
    expect(t.takeException(), isNull);
  });

  testWidgets('Pressed button feedback preserves disabled saving guard',
      (t) async {
    var taps = 0;
    await t
        .pumpWidget(app(PixelButton(label: 'Save', onPressed: () => taps++)));
    final gesture = await t.startGesture(t.getCenter(find.text('Save')));
    await t.pump(const Duration(milliseconds: 150));
    expect(taps, 0);
    await gesture.up();
    await t.pumpAndSettle();
    expect(taps, 1);
    await t.pumpWidget(app(
        PixelButton(label: 'Save', isLoading: true, onPressed: () => taps++)));
    await t.tap(find.byType(ElevatedButton));
    await t.pump();
    expect(taps, 1);
    await t.pumpWidget(const SizedBox());
  });

  test(
      'Badge progress is read-only, follows corrections and preserves earned ownership',
      () async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(databasePath: inMemoryDatabasePath);
    await db.saveLocalProfile('Darren');
    final goal = await db.createGoal(
        Goal(id: 0, userId: db.currentUserId, title: 'Work', status: 'active'));
    final task = await db.createTask(Task(
        id: 0,
        userId: db.currentUserId,
        goalId: goal.id,
        title: 'Project',
        questType: QuestType.main));
    expect((await db.progressBadgeProgress())['project_finisher'], 0);
    await db.completeTask(task.id);
    await db.refreshProgressBadges();
    final before = await db.getPlayerState();
    expect((await db.progressBadgeProgress())['project_finisher'], 1);
    expect(await db.getPlayerState(), before);
    await db.setTaskCompletion(task.id, false);
    expect((await db.progressBadgeProgress())['project_finisher'], 0);
    expect(await db.earnedProgressBadges(), contains('project_finisher'));
    await (await db.database).close();
  });

  test(
      'Notification card uses the actual app artwork and resource shrinking preserves it',
      () async {
    expect(
        await File(
                'android/app/src/main/res/drawable-nodpi/progrpg_notification_large.png')
            .readAsBytes(),
        await File('assets/branding/progrpg-icon.png').readAsBytes());
    expect(await File('android/app/src/main/res/raw/keep.xml').readAsString(),
        contains('@drawable/progrpg_notification_large'));
  });
}
