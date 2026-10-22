import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/screens/reminder_inbox_screen.dart';
import 'package:progress_tracker/screens/daily_record_screen.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';

void main() {
  testWidgets(
      'inbox read action persists without completing quest; daily record shows score',
      (tester) async {
    late DatabaseService db;
    var now = DateTime(2026, 10, 7, 12);
    late Task main;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = DatabaseService(databasePath: inMemoryDatabasePath)
        ..clock = () => now;
      await db.saveLocalProfile('Darren');
      final goal = await db.createGoal(Goal(
          id: 0,
          userId: db.currentUserId,
          title: 'Practice',
          status: 'active'));
      main = await db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal.id,
          title: 'Finish project',
          dueDate: now.add(const Duration(minutes: 30))));
      final daily = await db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal.id,
          title: 'Read',
          questType: QuestType.daily));
      await db.completeTask(daily.id);
      now = now.add(const Duration(minutes: 16));
    });
    Widget app(Widget home) => Provider<DatabaseService>.value(
        value: db, child: MaterialApp(theme: PixelTheme.theme, home: home));
    await tester.pumpWidget(app(const ReminderInboxScreen()));
    await tester.runAsync(() => db.reminderInbox());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('Unread'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Unread'), findsOneWidget);
    await tester.tap(find.text('Finish project'));
    await tester.runAsync(() => db.reminderInbox());
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      expect((await db.reminderInbox()).single['read_at'], isNotNull);
      expect((await db.getTasks()).firstWhere((t) => t.id == main.id).status,
          TaskStatus.pending);
    });
    await tester.pumpWidget(app(const DailyRecordScreen()));
    for (var i = 0;
        i < 50 && find.textContaining('100%').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('100%'), findsOneWidget);
    expect(find.textContaining('1/1 completed'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async => (await db.database).close());
  });
}
