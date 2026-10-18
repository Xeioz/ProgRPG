import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:progress_tracker/models/progress_stats.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/screens/stats_screen.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';

void main() {
  for (final width in [320.0, 390.0]) {
    testWidgets('Stats fits $width and switches periods without mixing scores',
        (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        for (final font in ['PressStart2P', 'VT323', 'Monocraft', 'AppSans']) {
          await (FontLoader(font)
                ..addFont(rootBundle.load('assets/fonts/$font-Regular.ttf')))
              .load();
        }
        await (FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
            .load();
      });
      final data = ProgressStats(
          asOf: DateTime(2026, 10, 7, 12),
          xp: 1825,
          streak: 2,
          tasks: [],
          daily: [
            DailyStats(
                day: DateTime(2026, 10, 5),
                scheduled: 5,
                completed: 4,
                missed: 1),
            DailyStats(day: DateTime(2026, 10, 6), scheduled: 3, completed: 3),
            DailyStats(day: DateTime(2026, 10, 7), scheduled: 4, completed: 1),
          ],
          completions: [
            QuestCompletion(QuestType.main, DateTime(2026, 10, 7)),
            QuestCompletion(QuestType.side, DateTime(2026, 10, 6))
          ]);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
              child: MaterialApp(
                  debugShowCheckedModeBanner: false,
              theme: PixelTheme.theme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(width == 320 ? 1.3 : 1)),
                  child: child!),
              home: StatsScreen(load: () async => data))));
      await tester.pumpAndSettle();
      expect(find.text('LEVEL 4'), findsOneWidget);
      expect(find.text('67%'), findsWidgets);
      expect(tester.takeException(), isNull);
      Future<void> capture(String name) async {
        if (width != 390 || !const bool.fromEnvironment('CAPTURE_STATS')) {
          return;
        }
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final picture = await boundary.toImage(pixelRatio: 2);
          final bytes =
              await picture.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/stats-review/$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          picture.dispose();
        });
      }

      await capture('summary');
      await tester.tap(find.text('MONTH'));
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);
      await tester.tap(find.text('DAY'));
      await tester.pumpAndSettle();
      expect(find.text('25%'), findsWidgets);
      await tester.tap(find.text('WEEK'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await capture('charts');
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      await capture('potions');
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('Stats offers retry after loading fails', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: StatsScreen(load: () async => throw StateError('offline'))));
    await tester.pumpAndSettle();
    expect(find.text('Could not load progress. Please retry.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
