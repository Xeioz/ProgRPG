import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/widgets/level_celebration.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  testWidgets(
      'celebration host shows active reward once and stays quiet on undo/recompletion and reload',
      (tester) async {
    late DatabaseService db;
    late GamificationProvider game;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = DatabaseService(databasePath: inMemoryDatabasePath);
      await db.saveLocalProfile('Darren');
      await db.ensurePlayerState();
      await (await db.database).update('player_state', {'xp': 490},
          where: 'user_id = ?', whereArgs: [db.currentUserId]);
      game = GamificationProvider(db);
      await game.ready;
    });
    addTearDown(() async {
      game.dispose();
      await (await db.database).close();
    });
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: game,
        child: MaterialApp(
            theme: PixelTheme.theme,
            home: const LevelCelebrationHost(
                child: Scaffold(body: Text('Home'))))));
    Future<void> setXp(int xp, {bool quiet = false}) async {
      await tester.runAsync(() async {
        await (await db.database).update('player_state', {'xp': xp},
            where: 'user_id = ?', whereArgs: [db.currentUserId]);
        if (quiet) {
          await game.reload();
        } else {
          await game.reloadWithCelebration();
        }
      });
      // Reward listeners schedule their debounce from real SQLite async work.
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 650)));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    await setXp(565);
    expect(find.byType(LevelCelebrationDialog), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await setXp(490);
    await setXp(565);
    expect(find.byType(LevelCelebrationDialog), findsNothing);
    await setXp(1600, quiet: true);
    expect(find.byType(LevelCelebrationDialog), findsNothing);
    await setXp(2010);
    expect(find.text('Level 4 → Level 5'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });
  for (final c in [
    (390.0, 844.0, 1.0),
    (320.0, 844.0, 2.0),
    (844.0, 390.0, 1.3)
  ]) {
    testWidgets('themed date picker selects a date without overflow at $c',
        (tester) async {
      tester.view.physicalSize = Size(c.$1, c.$2);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      final key = GlobalKey();
      DateTime? selected;
      await tester.pumpWidget(MaterialApp(
          theme: PixelTheme.theme,
          debugShowCheckedModeBanner: false,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(c.$3)),
              child: RepaintBoundary(key: key, child: child!)),
          home: Builder(
              builder: (context) => Scaffold(
                  body: Center(
                      child: TextButton(
                          onPressed: () async {
                            selected = await showDatePicker(
                                builder: pixelDatePickerBuilder,
                                context: context,
                                initialDate: DateTime(2026, 10, 18),
                                firstDate: DateTime(2026),
                                lastDate: DateTime(2100));
                          },
                          child: const Text('Choose deadline')))))));
      await tester.tap(find.text('Choose deadline'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capture(tester, key, 'phase4-date-picker', c.$1);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(selected, DateTime(2026, 10, 18));
      expect(tester.takeException(), isNull);
    });
  }
}
