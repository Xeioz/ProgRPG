import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/timer_stats.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/screens/timer_screen.dart';
import 'package:progress_tracker/screens/timer_stats_view.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/pixel/sprite_atlas.dart';

Future<void> fonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    await PixelSprites.preload();
    for (final font in ['PressStart2P', 'VT323', 'AppSans', 'Monocraft']) {
      await (FontLoader(font)
            ..addFont(rootBundle.load('assets/fonts/$font-Regular.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
}

Future<void> capture(
    WidgetTester tester, GlobalKey key, String name, double width) async {
  if (width != 390 || !const bool.fromEnvironment('CAPTURE_TIMER')) return;
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/timer-review/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  for (final width in [320.0, 390.0]) {
    testWidgets('Focus controls and exit payout work at width $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      late DatabaseService db;
      late GamificationProvider game;
      late TimerProvider timer;
      var now = DateTime(2026, 10, 7, 12);
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        db = DatabaseService(databasePath: inMemoryDatabasePath)
          ..clock = () => now;
        await db.saveLocalProfile('Darren');
        game = GamificationProvider(db);
        await game.ready;
        timer = TimerProvider(db, game, ticking: false, notices: (_) async {});
        await timer.ready;
      });
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: ChangeNotifierProvider<TimerProvider>.value(
              value: timer,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: PixelTheme.theme,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(width == 320 ? 1.3 : 1)),
                    child: child!),
                home: Builder(
                    builder: (context) => Scaffold(
                        body: Center(
                            child: TextButton(
                                onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const TimerScreen())),
                                child: const Text('Launch timer'))))),
              ))));
      await tester.tap(find.text('Launch timer'));
      await tester.pumpAndSettle();
      await capture(tester, key, 'setup', width);
      await tester.scrollUntilVisible(find.text('START FOCUS'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('START FOCUS'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('START FOCUS'));
      for (var i = 0; i < 100 && find.text('PAUSE').evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(timer.session?.state, 'running');
      now = now.add(const Duration(minutes: 23));
      await tester.runAsync(() async {
        await db.timerCommand(timer.session!.id, 'tick',
            focusDeltaMs: const Duration(minutes: 23).inMilliseconds);
      });
      var refreshed = false;
      timer.command('tick').then((_) => refreshed = true);
      for (var i = 0; i < 50 && !refreshed; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      expect(refreshed, true);
      await tester.pumpAndSettle();
      expect(timer.session!.strict, isTrue);
      expect(timer.session!.pendingReward.xp, 57);
      expect(find.byKey(const ValueKey('timer-countdown')), findsOneWidget);
      await capture(tester, key, 'focus', width);
      await tester.ensureVisible(find.text('TAKE A BREAK'));
      await tester.tap(find.text('TAKE A BREAK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5-minute break'));
      for (var i = 0; i < 50 && timer.session?.state != 'break'; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(timer.session?.state, 'break');
      expect(game.xp, 0);
      await capture(tester, key, 'break', width);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('END SESSION?'), findsOneWidget);
      await tester.tap(find.text('Keep session'));
      await tester.pumpAndSettle();
      expect(timer.session?.state, 'break');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('End & save'));
      for (var i = 0;
          i < 50 && find.text('Launch timer').evaluate().isEmpty;
          i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(timer.session?.isActive, false);
      expect(game.xp, 57);
      expect(game.gold, 0);
      expect(find.text('Launch timer'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      timer.dispose();
      game.dispose();
      await tester.runAsync(() async => (await db.database).close());
    });
    testWidgets('Time stats fit width $width and select day week month',
        (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      final stats = TimerStats(asOf: DateTime(2026, 10, 7, 13), times: [
        for (var day = 5; day <= 7; day++) ...[
          {
            'day': '2026-10-0$day',
            'mode': 'focus',
            'milliseconds': day * 600000
          },
          {'day': '2026-10-0$day', 'mode': 'break', 'milliseconds': 300000},
          {'day': '2026-10-0$day', 'mode': 'busy', 'milliseconds': day * 60000},
        ]
      ], sessions: [
        {
          'state': 'completed',
          'mode': 'focus',
          'ended_at': '2026-10-07T12:00:00',
          'xp': 37,
          'gold': 6
        }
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
              home: Scaffold(
                  appBar: AppBar(title: const Text('PLAYER STATS')),
                  body: TimerStatsView(load: () async => stats)))));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.textContaining('Focus  3h 0m'), 150,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Focus  3h 0m'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(tester, key, 'time-stats', width);
      await tester.scrollUntilVisible(find.text('DAY'), -200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('DAY'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.textContaining('Focus  1h 10m'), 150,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Focus  1h 10m'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('MONTH'), -200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('MONTH'));
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('37 XP earned'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await capture(tester, key, 'time-results', width);
      expect(find.text('37 XP earned'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
