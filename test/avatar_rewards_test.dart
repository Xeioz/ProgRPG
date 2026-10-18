import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/avatar_reward.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseService db;
  late Task task;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = DatabaseService(databasePath: inMemoryDatabasePath);
    await db.saveLocalProfile('Hero');
    final goal = await db.createGoal(
      Goal(id: 0, userId: db.currentUserId, title: 'Quests', status: 'active'),
    );
    task = await db.createTask(
      Task(id: 0, userId: db.currentUserId, goalId: goal.id, title: 'Practice'),
    );
  });
  tearDown(() async => (await db.database).close());

  Future<List<String>> owned() async => List<String>.from(
        jsonDecode((await db.getPlayerState())['owned'] as String),
      );

  test(
    'level 10 boundary, undo, redo and reload preserve one permanent unlock',
    () async {
      await (await db.database).rawUpdate('UPDATE player_state SET xp = 4425');
      expect(await owned(), isEmpty);
      await db.setTaskCompletion(task.id, true);
      expect(await owned(), [avatarRewards.first.id]);
      await db.equipItem(avatarRewards.first.id);
      await db.setTaskCompletion(task.id, false);
      expect((await db.getPlayerState())['xp'], 4425);
      expect(await owned(), [avatarRewards.first.id]);
      await db.setTaskCompletion(task.id, true);
      final game = GamificationProvider(db);
      await game.ready;
      expect(game.level, 10);
      expect(game.unlockedAvatars.length, 1);
      expect(game.equippedAvatar, avatarRewards.first.id);
      expect(game.nextAvatar?.level, 20);
      game.dispose();
    },
  );

  test(
      'existing high level progress unlocks all eligible avatars and retains old items and gold',
      () async {
    await (await db.database).update('player_state', {
      'xp': 24500,
      'gold': 432,
      'owned': jsonEncode(['wizard_duck']),
      'avatar': 'wizard_duck',
    });
    final state = await db.getPlayerState();
    expect(await owned(), ['wizard_duck', ...avatarRewards.map((r) => r.id)]);
    expect(state['gold'], 432);
    expect(state['avatar'], 'wizard_duck');
    await db.getPlayerState();
    expect((await owned()).length, 6);
  });

  test('locked avatars cannot be equipped', () async {
    await db.equipItem(avatarRewards.last.id);
    expect((await db.getPlayerState())['avatar'], 'default');
  });

  test('Focus payout unlocks an avatar atomically and only once', () async {
    var now = DateTime(2026, 10, 14, 12);
    db.clock = () => now;
    await (await db.database).rawUpdate('UPDATE player_state SET xp = 4499');
    final session = await db.startTimer(
      TimerMode.focus,
      target: const Duration(minutes: 5), rewardVersion: 1, strict: true,
    );
    now = now.add(const Duration(minutes: 5));
    await db.timerCommand(session.id, 'tick', focusDeltaMs: 300000);
    expect(await owned(), [avatarRewards.first.id]);
    await db.timerCommand(session.id, 'end');
    expect((await db.getPlayerState())['xp'], 4500);
    expect(await owned(), [avatarRewards.first.id]);
  });

  test(
    'a failed quest save rolls back the milestone ownership with XP',
    () async {
      final sql = await db.database;
      await sql.rawUpdate('UPDATE player_state SET xp = 4425');
      await sql.execute(
        "CREATE TRIGGER fail_snapshot BEFORE INSERT ON progress_history BEGIN SELECT RAISE(ABORT, 'test failure'); END",
      );
      await expectLater(db.setTaskCompletion(task.id, true), throwsA(anything));
      expect((await db.getPlayerState())['xp'], 4425);
      expect(await owned(), isEmpty);
    },
  );

  test('milestone ownership stays with its local profile', () async {
    final sql = await db.database;
    final firstUser = db.currentUserId;
    await sql.rawUpdate('UPDATE player_state SET xp = 4500');
    expect(await owned(), [avatarRewards.first.id]);
    final otherUser = await sql.insert('users', {
      'name': 'Other',
      'email': 'other@local',
      'password_hash': '',
      'created_at': db.clock().toIso8601String(),
    });
    db.setCurrentUserId(otherUser);
    expect(await owned(), isEmpty);
    db.setCurrentUserId(firstUser);
    expect(await owned(), [avatarRewards.first.id]);
  });
}
