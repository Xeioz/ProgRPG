import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/providers/dashboard_provider.dart';
import 'package:progress_tracker/screens/quest_board_screen.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/providers/auth_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/screens/quests_home_screen.dart';
import 'package:progress_tracker/screens/goals/goals_screen.dart';
import 'package:progress_tracker/screens/tasks/task_form_screen.dart';
import 'package:progress_tracker/screens/auth/profile_setup_screen.dart';
import 'package:progress_tracker/screens/menu_screen.dart';
import 'package:progress_tracker/screens/backup_screen.dart';
import 'package:progress_tracker/screens/rewards_screen.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';

class PreviewDatabase extends DatabaseService {
  @override
  Future<Map<String, dynamic>> getDashboard() async => {
        'unread_reminders': 12,
        'active_goals_count': 1,
        'pending_tasks_count': 2,
        'completed_tasks_count': 1,
        'overall_progress_percentage': 33.3,
        'goals': [],
        'upcoming_tasks': []
      };
  @override
  Future<List<Goal>> getGoals() async => [
        Goal(
          id: 1,
          userId: 1,
          title: 'Finish my mobile app',
          status: 'active',
          totalTasks: 3,
          completedTasks: 1,
          progressPercentage: 100 / 3,
        ),
      ];
  @override
  Future<List<Task>> getTasks({
    int? goalId,
    String? status,
    String? priority,
  }) async =>
      [
        Task(
          id: 1,
          goalId: 1,
          userId: 1,
          title: 'Polish the goal details screen',
          goalTitle: 'Finish my mobile app',
        ),
        Task(
          id: 2,
          goalId: 1,
          userId: 1,
          title: 'Test reminders on my phone',
          goalTitle: 'Finish my mobile app',
          priority: TaskPriority.high,
        ),
      ];
}

class PreviewGame extends GamificationProvider {
  PreviewGame(super.db);
  @override
  Future<void> reload() async {}
  @override
  int get xp => 750;
  @override
  int get level => 2;
  @override
  int get xpInCurrentLevel => 250;
  @override
  double get levelProgress => .5;
  @override
  int get gold => 640;
  @override
  int get streak => 3;
}

class PreviewProfile extends AuthProvider {
  PreviewProfile(super.dbService);
  @override
  Map<String, dynamic> get user => {'id': 1, 'name': 'Darren'};
}

void main() {
  for (final config in [
    (width: 320.0, height: 844.0, scale: 1.3),
    (width: 390.0, height: 844.0, scale: 1.0),
    (width: 320.0, height: 844.0, scale: 2.0),
    (width: 844.0, height: 390.0, scale: 1.3),
  ]) {
    final width = config.width;
    testWidgets(
        'core screens fit ${config.width}x${config.height} at ${config.scale} text',
        (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, config.height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      const capture = bool.fromEnvironment('CAPTURE_UI');
      {
        await tester.runAsync(() async {
          await (FontLoader('Monocraft')
                ..addFont(
                    rootBundle.load('assets/fonts/Monocraft-Regular.ttf')))
              .load();
          final heading = FontLoader('PressStart2P')
            ..addFont(rootBundle.load('assets/fonts/PressStart2P-Regular.ttf'));
          await heading.load();
          await (FontLoader('AppSans')
                ..addFont(rootBundle.load('assets/fonts/AppSans-Regular.ttf')))
              .load();
          await (FontLoader('VT323')
                ..addFont(rootBundle.load('assets/fonts/VT323-Regular.ttf')))
              .load();
          await (FontLoader('MaterialIcons')
                ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
              .load();
          const fontPath = String.fromEnvironment('UI_FONT');
          if (fontPath.isNotEmpty) {
            final bytes = await File(fontPath).readAsBytes();
            await (FontLoader(
              'Roboto',
            )..addFont(Future.value(ByteData.sublistView(bytes))))
                .load();
          }
        });
      }
      final db = PreviewDatabase();
      final game = PreviewGame(db);
      final profile = PreviewProfile(db);
      final goals = GoalProvider(db);
      final dashboard = DashboardProvider(db);
      await dashboard.fetchDashboard();
      final tasks = TaskProvider(db, game);
      final screens = <String, Widget>{
        'board': const QuestBoardScreen(),
        'today': const QuestsHomeScreen(),
        'goals': const GoalsScreen(),
        'rewards': const RewardsScreen(),
        'settings': const MenuScreen(),
        'backup': const BackupScreen(),
        'setup': const ProfileSetupScreen(),
        'task': const TaskFormScreen(initialGoalId: 1),
      };
      for (final entry in screens.entries) {
        final key = GlobalKey();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<DatabaseService>.value(value: db),
              ChangeNotifierProvider<DashboardProvider>.value(value: dashboard),
              ChangeNotifierProvider<AuthProvider>.value(value: profile),
              ChangeNotifierProvider<GamificationProvider>.value(value: game),
              ChangeNotifierProvider<GoalProvider>.value(value: goals),
              ChangeNotifierProvider<TaskProvider>.value(value: tasks),
            ],
            child: RepaintBoundary(
              key: key,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: PixelTheme.theme,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(config.scale),
                  ),
                  child: child!,
                ),
                home: entry.value,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: entry.key);
        if (entry.key == 'task' || entry.key == 'setup') {
          tester.view.viewInsets = const FakeViewPadding(bottom: 250);
          final input = find
              .descendant(
                  of: find.byType(TextFormField).first,
                  matching: find.byType(EditableText))
              .first;
          await tester.ensureVisible(input);
          await tester.pumpAndSettle();
          await tester.showKeyboard(input);
          await tester.pumpAndSettle();
          final submit =
              find.text(entry.key == 'task' ? 'Create quest' : 'Get started');
          await tester.scrollUntilVisible(submit, 150,
              scrollable: find.byType(Scrollable).first);
          expect(tester.takeException(), isNull,
              reason: '${entry.key} keyboard');
          tester.view.resetViewInsets();
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
        }
        if (capture && width == 390) {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final output = File('build/ui-review/${entry.key}.png');
            await output.parent.create(recursive: true);
            await output.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      dashboard.dispose();
      tasks.dispose();
      goals.dispose();
      profile.dispose();
      game.dispose();
    });
  }
}
