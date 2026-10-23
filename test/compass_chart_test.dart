import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:progress_tracker/widgets/pixel/compass_chart.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  for (final config in [
    (390.0, 844.0, 1.0),
    (320.0, 844.0, 2.0),
    (844.0, 390.0, 1.3)
  ]) {
    testWidgets(
        'compass categories, selection and empty/single slices at $config',
        (tester) async {
      tester.view.physicalSize = Size(config.$1, config.$2);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      final key = GlobalKey();
      Future<void> mount(List<CompassSlice> slices,
          {bool quests = false}) async {
        await tester.pumpWidget(MaterialApp(
            theme: PixelTheme.theme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(config.$3)),
                child: RepaintBoundary(key: key, child: child!)),
            home: Scaffold(
                body: ListView(padding: const EdgeInsets.all(16), children: [
              CompassChart(
                  title: quests ? 'QUEST PROGRESS' : 'RECORDED TIME',
                  centerLabel: quests ? 'COMPLETED' : 'RECORDED',
                  totalLabel: quests ? 'Completions' : 'Recorded time',
                  totalValue: quests ? '27' : (slices.isEmpty ? '0m' : '2h'),
                  emptyLabel: 'No recorded time',
                  explanation: quests
                      ? 'Completed daily occurrences and main/side quests.'
                      : 'Break time is included, pauses are excluded.',
                  slices: slices)
            ]))));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await mount(const [
        CompassSlice('Focus', 60, TrackerColors.blue, '1h', ringLabel: '1h'),
        CompassSlice('Busy', 30, TrackerColors.red, '30m', ringLabel: '30m'),
        CompassSlice('Open', 20, TrackerColors.orange, '20m', ringLabel: '20m'),
        CompassSlice('Break', 10, TrackerColors.yellow, '10m', ringLabel: '10m')
      ]);
      await capture(tester, key, 'compass-timer', config.$1);
      await tester.scrollUntilVisible(find.text('Break  10m'), 180,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Break  10m'));
      await tester.pumpAndSettle();
      expect(find.text('Selected Break: 10m'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      await mount(const [
        CompassSlice(
            'Daily', 20, TrackerColors.blue, '20 completed occurrences'),
        CompassSlice('Main', 4, TrackerColors.red, '4 completed quests'),
        CompassSlice('Side', 3, TrackerColors.yellow, '3 completed quests')
      ], quests: true);
      await capture(tester, key, 'compass-quests', config.$1);
      await mount(const [CompassSlice('Focus', 1, TrackerColors.blue, '1s')]);
      await mount(const []);
      expect(find.text('No recorded time'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
