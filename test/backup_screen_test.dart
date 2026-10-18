import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/device_files.dart';
import 'package:progress_tracker/screens/backup_screen.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'task_request_test.dart' show QuietGame;
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  for (final width in [320.0, 390.0]) {
    testWidgets(
        'backup export uses document picker and cancellation stays on page at $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      final db = DatabaseService(databasePath: inMemoryDatabasePath);
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await db.saveLocalProfile('Backup hero');
      });
      addTearDown(() async => (await db.database).close());
      final game = QuietGame(db);
      final tasks = TaskProvider(db, game);
      addTearDown(tasks.dispose);
      addTearDown(game.dispose);
      MethodCall? saved;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(DeviceFiles.channel, (call) async {
        saved = call;
        return false;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(DeviceFiles.channel, null));
      final key = GlobalKey();
      await tester.pumpWidget(MultiProvider(
          providers: [
            Provider<DatabaseService>.value(value: db),
            ChangeNotifierProvider.value(value: tasks),
          ],
          child: MaterialApp(
              theme: PixelTheme.theme,
              builder: (_, child) => MediaQuery(
                  data: MediaQueryData(
                      size: Size(width, 844),
                      textScaler: TextScaler.linear(width == 320 ? 2 : 1)),
                  child: RepaintBoundary(key: key, child: child!)),
              home: const BackupScreen())));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capture(tester, key, 'phase1-backup', width);
      await tester.ensureVisible(find.text('Export backup'));
      await tester.tap(find.text('Export backup'));
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(saved?.method, 'saveBackup');
      expect(saved?.arguments['data'], contains('progrpg-backup'));
      expect(find.text('Save cancelled.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
