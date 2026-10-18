import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/screens/quest_board_screen.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/services/database_service.dart';

class EmptyQuestDatabase extends DatabaseService {
  Task? saved;
  @override
  Future<List<Goal>> getGoals() async => [];
  @override
  Future<Goal> createGoal(Goal goal) async => goal.copyWith(id: 42);
  @override
  Future<Task> createTask(Task task) async {
    saved = Task(
        id: 73,
        goalId: task.goalId,
        userId: task.userId,
        title: task.title,
        description: task.description,
        priority: task.priority,
        dueDate: task.dueDate,
        questType: task.questType);
    return saved!;
  }
}

class QuietGame extends GamificationProvider {
  QuietGame(super.db);
  @override
  Future<void> reload() async {}
}

void main() {
  testWidgets('first Daily quest uses saved goal ID without notification spam',
      (tester) async {
    final db = EmptyQuestDatabase();
    final game = QuietGame(db);
    final goals = GoalProvider(db);
    final notices = <int>[];
    final reminders = <int>[];
    final tasks = TaskProvider(db, game, cancelReminder: (_) async {},
        scheduleReminder: (t) async {
      reminders.add(t.id);
    }, notifyTaskCreated: (t) async {
      notices.add(t.id);
    });
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<GoalProvider>.value(value: goals),
          ChangeNotifierProvider<TaskProvider>.value(value: tasks),
        ],
        child: MaterialApp(
            theme: PixelTheme.theme,
            home: Builder(
                builder: (context) => Scaffold(
                    body: TextButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const QuestBoardScreen())),
                        child: const Text('Open creator')))))));
    await tester.tap(find.text('Open creator'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'My first quest');
    await tester.ensureVisible(find.text('Create quest'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create quest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create quest'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(db.saved?.goalId, 42);
    expect(db.saved?.title, 'My first quest');
    expect(notices, isEmpty);
    expect(reminders,
        isEmpty); // Daily quests reset; timed reminders are main/side.
    expect(find.text('Quest created.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    tasks.dispose();
    goals.dispose();
    game.dispose();
  });
}
