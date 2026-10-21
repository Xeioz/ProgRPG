import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide DatabaseException;
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/screens/tasks/task_form_screen.dart';
import 'package:progress_tracker/screens/tasks/quest_progress_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/pixel/pixel_widgets.dart';
import 'timer_layout_test.dart' show fonts, capture;

class EditingDatabase extends DatabaseService {
  EditingDatabase() : super(databasePath: inMemoryDatabasePath);
  bool failDelete = false, failUpdate = false;
  Completer<void>? deletion;
  int deleteCalls = 0;
  @override
  Future<void> deleteTask(int id) async {
    deleteCalls++;
    if (failDelete) {
      throw DatabaseException('Could not delete quest. Please retry.');
    }
    if (deletion != null) await deletion!.future;
    await super.deleteTask(id);
  }

  @override
  Future<Task> updateTask(int id, Task task) async {
    if (failUpdate) {
      throw DatabaseException('Could not save quest. Please retry.');
    }
    return super.updateTask(id, task);
  }
}

void main() {
  late EditingDatabase db;
  late GamificationProvider game;
  late GoalProvider goals;
  late TaskProvider tasks;
  late Task quest;
  final captureKey = GlobalKey();
  Future<void> drain(WidgetTester tester) async {
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    // The deletion spinner deliberately remains active during the deferred save.
    if (db.deletion == null || db.deletion!.isCompleted) {
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  }

  Future<void> setup(WidgetTester tester,
      {double width = 390,
      double height = 844,
      double scale = 1,
      bool details = false,
      bool create = false}) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts(tester);
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = EditingDatabase();
      await db.saveLocalProfile('Darren');
      final goal = await db.createGoal(Goal(
          id: 0,
          userId: db.currentUserId,
          title: 'Quest log',
          status: 'active'));
      quest = await db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal.id,
          title: 'Read a little',
          questType: QuestType.daily,
          tracking: TrackingMethod.quantity,
          target: 10,
          unit: 'pages'));
      game = GamificationProvider(db);
      await game.ready;
      goals = GoalProvider(db);
      await goals.fetchGoals();
      tasks = TaskProvider(db, game,
          scheduleReminder: (_) async {},
          cancelReminder: (_) async {},
          notifyTaskCreated: (_) async {});
    });
    addTearDown(() async {
      tasks.dispose();
      goals.dispose();
      game.dispose();
      await (await db.database).close();
    });
    await tester.pumpWidget(MultiProvider(
        providers: [
          Provider<DatabaseService>.value(value: db),
          ChangeNotifierProvider.value(value: game),
          ChangeNotifierProvider.value(value: goals),
          ChangeNotifierProvider.value(value: tasks),
        ],
        child: MaterialApp(
            theme: PixelTheme.theme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: RepaintBoundary(key: captureKey, child: child!)),
            home: Builder(
                builder: (context) => Scaffold(
                    body: TextButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => details
                                    ? QuestProgressScreen(task: quest)
                                    : TaskFormScreen(
                                        existingTask: create ? null : quest))),
                        child: const Text('Open quest')))))));
    await tester.tap(find.text('Open quest'));
    await drain(tester);
  }

  Future<void> tapVisible(WidgetTester tester, String label) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    if (find.text(label).evaluate().isEmpty) {
      await tester.scrollUntilVisible(find.text(label), 250,
          scrollable: find.byType(Scrollable).first);
    }
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await drain(tester);
  }

  for (final config in [
    (390.0, 844.0, 1.0),
    (320.0, 844.0, 2.0),
    (844.0, 390.0, 1.3)
  ]) {
    testWidgets(
        'confirmed delete unwinds details; cancel and dirty guard at $config',
        (tester) async {
      await setup(tester,
          width: config.$1, height: config.$2, scale: config.$3, details: true);
      await tapVisible(tester, 'Edit quest');
      await tapVisible(tester, 'Delete quest');
      final dialog = find.byType(AlertDialog);
      expect(
          find.descendant(
              of: dialog, matching: find.textContaining('Read a little')),
          findsOneWidget);
      expect(
          find.descendant(
              of: dialog, matching: find.textContaining('stop repeating')),
          findsOneWidget);
      await capture(tester, captureKey, 'final-delete-confirmation', config.$1);
      await tester.tap(find.text('Cancel'));
      await drain(tester);
      expect(db.deleteCalls, 0);
      final title = find.byType(TextFormField).first;
      await tester.ensureVisible(title);
      await tester.enterText(title, 'Keep this draft');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await drain(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await drain(tester);
      expect(find.text('Keep this draft'), findsOneWidget);
      await tapVisible(tester, 'Delete quest');
      await tester.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.text('Delete quest')));
      await drain(tester);
      expect(find.text('Open quest'), findsOneWidget);
      expect(find.byType(QuestProgressScreen), findsNothing);
      expect(find.byType(TaskFormScreen), findsNothing);
      expect(find.text('Quest deleted.'), findsOneWidget);
      expect(db.deleteCalls, 1);
      await tester.runAsync(() async {
        expect(await db.getTask(quest.id), isNull);
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }

  testWidgets(
      'unchanged and reverted drafts exit quietly; create has no delete',
      (tester) async {
    await setup(tester, create: true);
    expect(find.text('Delete quest'), findsNothing);
    await tester.binding.handlePopRoute();
    await drain(tester);
    expect(find.text('Discard changes?'), findsNothing);
    await tester.tap(find.text('Open quest'));
    await drain(tester);
    final title = find.byType(TextFormField).first;
    await tester.enterText(title, 'Temporary');
    await tester.enterText(title, '');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await drain(tester);
    expect(find.text('Open quest'), findsOneWidget);
    expect(find.text('Discard changes?'), findsNothing);
    await tester.tap(find.text('Open quest'));
    await drain(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Unsaved');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await drain(tester);
    await tester.tap(find.text('Discard changes'));
    await drain(tester);
    expect(find.text('Open quest'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'failed deletion preserves draft; retry blocks duplicate actions until persisted',
      (tester) async {
    await setup(tester);
    db.failDelete = true;
    await tester.enterText(find.byType(TextFormField).first, 'Preserved draft');
    await tapVisible(tester, 'Delete quest');
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Delete quest')));
    await drain(tester);
    expect(find.text('Could not delete quest. Please retry.'), findsOneWidget);
    expect(find.text('Preserved draft'), findsOneWidget);
    db.failDelete = false;
    db.deletion = Completer<void>();
    await tapVisible(tester, 'Delete quest');
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Delete quest')));
    await drain(tester);
    expect(
        tester
            .widget<PixelButton>(
                find.widgetWithText(PixelButton, 'Save changes'))
            .onPressed,
        isNull);
    expect(
        tester
            .widget<PixelButton>(
                find.widgetWithText(PixelButton, 'Deleting quest…'))
            .onPressed,
        isNull);
    await tester.binding.handlePopRoute();
    await drain(tester);
    expect(find.text('Discard changes?'), findsNothing);
    expect(db.deleteCalls, 2);
    db.deletion!.complete();
    await drain(tester);
    expect(find.text('Open quest'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
      'failed save and rotation retain draft; successful retry leaves without discard dialog',
      (tester) async {
    await setup(tester);
    db.failUpdate = true;
    await tester.enterText(find.byType(TextFormField).first, 'Updated reading');
    await tapVisible(tester, 'Save changes');
    expect(find.text('Could not save quest. Please retry.'), findsOneWidget);
    tester.view.physicalSize = const Size(844, 390);
    await drain(tester);
    expect(find.text('Updated reading'), findsOneWidget);
    db.failUpdate = false;
    await tapVisible(tester, 'Save changes');
    expect(find.text('Open quest'), findsOneWidget);
    expect(find.text('Discard changes?'), findsNothing);
    await tester.runAsync(() async {
      expect((await db.getTask(quest.id))!.title, 'Updated reading');
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
