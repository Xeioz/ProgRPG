import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:progress_tracker/screens/dashboard_screen.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'timer_layout_test.dart' show fonts;

void main() {
  testWidgets(
      'large text reflows navigation with Create centered and all targets usable',
      (tester) async {
    tester.view.physicalSize = const Size(320, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts(tester);
    int? selected;
    await tester.pumpWidget(MaterialApp(
        theme: PixelTheme.theme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: Scaffold(
            bottomNavigationBar: Padding(
                padding: const EdgeInsets.all(12),
                child: PixelNavBar(
                    currentIndex: 0, onTap: (i) => selected = i)))));
    await tester.pumpAndSettle();
    for (final label in ['quests', 'timer', 'create', 'stats', 'menu']) {
      final target = find.byKey(ValueKey('nav-$label'));
      expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
      await tester.tap(target);
    }
    expect(selected, 4);
    expect(tester.getCenter(find.byKey(const ValueKey('nav-create'))).dx,
        closeTo(160, 1));
    expect(tester.takeException(), isNull);
  });
}
