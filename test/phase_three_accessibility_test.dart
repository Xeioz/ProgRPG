import 'package:flutter/material.dart';
import 'dart:ui' show CheckedState;
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/providers/dashboard_provider.dart';
import 'package:progress_tracker/screens/auth/realm_loading_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/pixel/pixel_widgets.dart';
import 'package:progress_tracker/widgets/quest_type_selector.dart';
import 'timer_layout_test.dart' show fonts;

class _UnavailableDatabase extends DatabaseService {
  int attempts = 0;
  @override
  Future<Map<String, dynamic>> getDashboard() async {
    attempts++;
    throw StateError('fixture failure');
  }
}

void main() {
  test('reading text and muted palette meet basic readability thresholds', () {
    expect(PixelFonts.label(size: 6).fontSize, 14);
    expect(PixelFonts.body(size: 13).fontSize, 16);
    for (final background in [PixelColors.bgCard, PixelColors.bgCanvas]) {
      final contrast = (PixelColors.textMuted.computeLuminance() + .05) /
          (background.computeLuminance() + .05);
      expect(contrast, greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('scaled controls expose progress, checked and selected states',
      (tester) async {
    await fonts(tester);
    tester.view.physicalSize = const Size(320, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();

    bool checked = false;
    QuestType selected = QuestType.daily;
    await tester.pumpWidget(MaterialApp(
        theme: PixelTheme.theme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: Scaffold(
            body: StatefulBuilder(
                builder: (context, setState) =>
                    ListView(padding: const EdgeInsets.all(16), children: [
                      const PixelProgressBar(value: .42, label: 'Level XP'),
                      PixelCheckbox(
                          value: checked,
                          onChanged: (v) => setState(() => checked = v)),
                      QuestTypeSelector(
                          value: selected,
                          onChanged: (v) => setState(() => selected = v)),
                    ])))));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Level XP'), findsOneWidget);
    expect(tester.getSemantics(find.bySemanticsLabel('Level XP')).value,
        '42 percent');
    expect(tester.getSize(find.byType(Checkbox)).shortestSide,
        greaterThanOrEqualTo(48));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(checked, isTrue);
    expect(tester.getSemantics(find.byType(Checkbox)).flagsCollection.isChecked,
        CheckedState.isTrue);
    await tester.tap(find.text('MAIN'));
    await tester.pumpAndSettle();
    expect(selected, QuestType.main);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets(
      'loading failure offers Retry without advancing to an empty dashboard',
      (tester) async {
    final db = _UnavailableDatabase();
    final provider = DashboardProvider(db);
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
            theme: PixelTheme.theme, home: const RealmLoadingScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.textContaining('saved progress has not been changed'),
        findsOneWidget);
    expect(find.textContaining('fixture failure'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(db.attempts, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });
}
