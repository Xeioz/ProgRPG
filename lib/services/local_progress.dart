part of 'database_service.dart';

// Called inside the same transaction as XP awards. Ownership is permanent:
// undoing a quest cannot remove an avatar or award it a second time.
Future<Map<String, Object?>> _unlockLevelRewards(
  DatabaseExecutor db,
  int userId,
) async {
  final state = (await db.query(
    'player_state',
    where: 'user_id = ?',
    whereArgs: [userId],
  ))
      .single;
  final owned = List<String>.from(jsonDecode(state['owned'] as String));
  final previousCount = owned.length;
  for (final reward in avatarRewards) {
    if ((state['xp'] as int) >= reward.requiredXp &&
        !owned.contains(reward.id)) {
      owned.add(reward.id);
    }
  }
  if (owned.length == previousCount) return state;
  final encoded = jsonEncode(owned);
  await db.update(
    'player_state',
    {'owned': encoded},
    where: 'user_id = ?',
    whereArgs: [userId],
  );
  return {...state, 'owned': encoded};
}

Future<void> _createProgressTables(DatabaseExecutor db) async {
  await db.execute('''CREATE TABLE player_state (
    user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    xp INTEGER NOT NULL DEFAULT 0, gold INTEGER NOT NULL DEFAULT 0,
    owned TEXT NOT NULL DEFAULT '[]', avatar TEXT NOT NULL DEFAULT 'default',
    theme TEXT NOT NULL DEFAULT 'midnight_rpg')''');
  // Keep earned rewards on deletion. Undo explicitly reverses an existing award.
  await db.execute('''CREATE TABLE task_rewards (
    task_id INTEGER PRIMARY KEY, user_id INTEGER NOT NULL,
    xp INTEGER NOT NULL, gold INTEGER NOT NULL,
    active INTEGER NOT NULL, earned_at TEXT)''');
  await db.execute(
    'CREATE TABLE app_metadata (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
  );
}

extension LocalProgress on DatabaseService {
  Future<Map<String, dynamic>?> restoreLocalProfile() async {
    final db = await database;
    final prefs = await SharedPreferences.getInstance();
    final restored = await db.query('app_metadata',
        where: 'key = ?', whereArgs: ['restored_profile_id']);
    final savedId = (restored.isEmpty
            ? null
            : int.tryParse(restored.first['value'] as String)) ??
        prefs.getInt('local_profile_id') ??
        prefs.getInt('auth_user_id');
    var users = savedId == null
        ? <Map<String, Object?>>[]
        : await db.query('users', where: 'id = ?', whereArgs: [savedId]);
    if (users.isEmpty) {
      users = await db.query('users', orderBy: 'id ASC', limit: 1);
    }
    if (users.isEmpty) return null;
    setCurrentUserId(users.first['id'] as int);
    await prefs.setInt('local_profile_id', currentUserId);
    await ensurePlayerState();
    return getCurrentUser();
  }

  Future<Map<String, dynamic>> saveLocalProfile(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 40) {
      throw DatabaseException('Please enter a name of 1 to 40 characters.');
    }
    final db = await database;
    // Restore before creating so setup never overwrites an existing profile.
    final existing = await restoreLocalProfile();
    if (existing == null) {
      final now = DateTime.now().toIso8601String();
      final id = await db.transaction((txn) async {
        final created = await txn.insert('users', {
          'name': trimmed,
          'email': 'local-$now@device.invalid',
          'password_hash': '',
          'created_at': now,
        });
        await txn.insert('app_metadata', {
          'key': tutorialProgressKey(created),
          'value': jsonEncode(const TutorialProgress().toJson())
        });
        return created;
      });
      setCurrentUserId(id);
    } else {
      await db.update(
        'users',
        {'name': trimmed},
        where: 'id = ?',
        whereArgs: [currentUserId],
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('local_profile_id', currentUserId);
    await ensurePlayerState();
    return getCurrentUser();
  }

  Future<void> ensurePlayerState() async {
    final db = await database;
    final userId = currentUserId;
    final prefs = await SharedPreferences.getInstance();
    await db.transaction((txn) async {
      if ((await txn.query(
        'player_state',
        where: 'user_id = ?',
        whereArgs: [userId],
      ))
          .isNotEmpty) {
        return;
      }
      final migrated = await txn.query(
        'app_metadata',
        where: 'key = ?',
        whereArgs: ['legacy_rewards_owner'],
      );
      final importLegacy = migrated.isEmpty;
      await txn.insert('player_state', {
        'user_id': userId,
        'xp': importLegacy ? prefs.getInt('gam_xp') ?? 0 : 0,
        'gold': importLegacy ? prefs.getInt('gam_gold') ?? 0 : 0,
        'owned': jsonEncode(
          importLegacy ? prefs.getStringList('gam_owned') ?? [] : [],
        ),
        'avatar': importLegacy
            ? prefs.getString('gam_avatar') ?? 'default'
            : 'default',
        'theme': importLegacy
            ? prefs.getString('gam_theme') ?? 'midnight_rpg'
            : 'midnight_rpg',
      });
      if (importLegacy) {
        await txn.insert('app_metadata', {
          'key': 'legacy_rewards_owner',
          'value': '$userId',
        });
      }
      // Old totals cannot be reliably attributed to individual tasks. Preserve
      // them, and start exact reversible accounting with new completions.
      await txn.rawInsert(
        '''INSERT OR IGNORE INTO task_rewards
        (task_id, user_id, xp, gold, active, earned_at)
        SELECT id, user_id, 0, 0, 1, completed_at FROM tasks
        WHERE user_id = ? AND status = 'completed' ''',
        [userId],
      );
    });
  }

  Future<Map<String, Object?>> getPlayerState() async {
    await ensurePlayerState();
    final userId = currentUserId;
    return (await database).transaction(
      (txn) => _unlockLevelRewards(txn, userId),
    );
  }

  Future<Task> setTaskCompletion(
    int id,
    bool completed, {
    String? expectedDay,
  }) async {
    await reconcileDailyQuests();
    await ensurePlayerState();
    final db = await database;
    final userId = currentUserId;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'tasks',
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
      if (rows.isEmpty) throw DatabaseException('Task no longer exists.');
      final row = rows.single;
      if (row['tracking'] != 'checkbox') {
        throw DatabaseException(row['tracking'] == 'milestones'
            ? 'Update the milestones to complete this quest.'
            : 'Use Log progress to update this quest.');
      }
      if (row['quest_type'] == 'daily' &&
          row['occurrence_day'] != localDay(clock())) {
        throw DatabaseException('A new day has started. Refresh this quest.');
      }
      if (expectedDay != null && row['occurrence_day'] != expectedDay) {
        throw DatabaseException('A new day has started. Refresh this quest.');
      }
      if ((row['status'] == 'completed') == completed) return _taskFromRow(row);
      final rewards = await txn.query(
        'task_rewards',
        where: 'task_id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
      final previous = rewards.isEmpty ? null : rewards.single;
      final now = clock().toIso8601String();
      var xp = 0;
      var gold = 0;
      if (completed) {
        xp = ProgressionPolicy.questXp(row['priority'] as String);
        gold = ProgressionPolicy.legacyGold(row['priority'] as String);
        await txn.insert(
            'task_rewards',
            {
              'task_id': id,
              'user_id': userId,
              'xp': xp,
              'gold': gold,
              'active': 1,
              'earned_at': now,
            },
            conflictAlgorithm: ConflictAlgorithm.replace);
      } else if (previous != null && previous['active'] == 1) {
        xp = -(previous['xp'] as int);
        gold = -(previous['gold'] as int);
        await txn.update(
          'task_rewards',
          {'active': 0},
          where: 'task_id = ?',
          whereArgs: [id],
        );
      }
      if (completed && previous == null) {
        await _queueQuestFeedback(
            txn, row, row['quest_type'] == 'daily' ? localDay(clock()) : '');
      }
      // A negative gold balance is repaid by future rewards; clamping would let
      // users keep purchased items and farm gold by undoing and redoing tasks.
      await txn.rawUpdate(
        'UPDATE player_state SET xp = MAX(0, xp + ?), gold = gold + ? WHERE user_id = ?',
        [xp, gold, userId],
      );
      await _unlockLevelRewards(txn, userId);
      await txn.update(
        'tasks',
        {
          'status': completed ? 'completed' : 'pending',
          'completed_at': completed ? now : null,
          'updated_at': now,
        },
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
      final changed = {
        ...row,
        'status': completed ? 'completed' : 'pending',
        'completed_at': completed ? now : null,
      };
      await _appendQuestEvent(
          txn,
          changed,
          completed ? 'completed' : 'reopened',
          completed ? 'Quest completed' : 'Quest reopened',
          clock());
      await _syncDailyEntry(txn, changed);
      if (row['quest_type'] != 'daily') {
        await txn.insert(
            'quest_completions',
            {
              'task_id': id,
              'user_id': userId,
              'quest_type': row['quest_type'],
              'completed_at': completed ? now : null,
              'active': completed ? 1 : 0,
            },
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await _syncNotice(txn, changed, clock());
      await _recalculateAndRecordGoalProgress(txn, row['goal_id'] as int);
      return _taskFromRow({
        ...row,
        'status': completed ? 'completed' : 'pending',
        'completed_at': completed ? now : null,
      });
    });
  }

  Future<bool> buyItem(String id, int price) async {
    if (price <= 0) return false;
    await ensurePlayerState();
    final db = await database;
    return db.transaction((txn) async {
      final state = (await txn.query(
        'player_state',
        where: 'user_id = ?',
        whereArgs: [currentUserId],
      ))
          .single;
      final owned = List<String>.from(jsonDecode(state['owned'] as String));
      if (owned.contains(id) || (state['gold'] as int) < price) return false;
      owned.add(id);
      await txn.update(
        'player_state',
        {'gold': (state['gold'] as int) - price, 'owned': jsonEncode(owned)},
        where: 'user_id = ?',
        whereArgs: [currentUserId],
      );
      return true;
    });
  }

  Future<void> equipItem(String id, {bool theme = false}) async {
    final state = await getPlayerState();
    final owned = List<String>.from(jsonDecode(state['owned'] as String));
    final level = ((state['xp'] as int) ~/ 500) + 1;
    final allowed = theme
        ? (realmPaletteFor(id).isUnlockedForLevel(level) ||
            owned.contains(id) ||
            owned.contains('theme_$id'))
        : (id == 'default' || owned.contains(id));
    if (!allowed) return;
    await (await database).update(
      'player_state',
      {theme ? 'theme' : 'avatar': id},
      where: 'user_id = ?',
      whereArgs: [currentUserId],
    );
  }

  /// Returns whole calendar days since the hero's most recent completed quest,
  /// daily entry, progress entry, or finished focus session (null if brand new).
  Future<int?> daysSinceLastActivity({DateTime? now}) async {
    final db = await database;
    final candidates = <DateTime>[];

    Future<void> collect(String query, List<Object?> args) async {
      final rows = await db.rawQuery(query, args);
      final raw = rows.isEmpty ? null : rows.single['ts'] as String?;
      final parsed = raw == null ? null : DateTime.tryParse(raw);
      if (parsed != null) candidates.add(parsed.toLocal());
    }

    await collect(
      "SELECT MAX(completed_at) AS ts FROM daily_entries WHERE user_id = ? AND status = 'completed' AND completed_at IS NOT NULL",
      [currentUserId],
    );
    await collect(
      'SELECT MAX(earned_at) AS ts FROM task_rewards WHERE user_id = ? AND active = 1 AND earned_at IS NOT NULL',
      [currentUserId],
    );
    await collect(
      'SELECT MAX(earned_at) AS ts FROM progress_rewards WHERE user_id = ? AND active = 1 AND earned_at IS NOT NULL',
      [currentUserId],
    );
    await collect(
      'SELECT MAX(ended_at) AS ts FROM timer_sessions WHERE user_id = ? AND ended_at IS NOT NULL',
      [currentUserId],
    );

    if (candidates.isEmpty) return null;
    candidates.sort();
    final last = candidates.last;
    final today = (now ?? clock()).toLocal();
    final lastDay = DateTime(last.year, last.month, last.day);
    final currentDay = DateTime(today.year, today.month, today.day);
    return currentDay.difference(lastDay).inDays.clamp(0, 9999);
  }

  Future<int> streakShieldCount() async {
    final rows = await (await database).query(
      'app_metadata',
      where: 'key = ?',
      whereArgs: ['streak_shields_$currentUserId'],
    );
    if (rows.isEmpty) return 0;
    return (int.tryParse(rows.single['value'] as String) ?? 0).clamp(0, 3);
  }

  Future<bool> buyStreakShield({int price = 250, int maxShields = 3}) async {
    if (price <= 0) return false;
    await ensurePlayerState();
    final db = await database;
    return db.transaction((txn) async {
      final state = (await txn.query(
        'player_state',
        where: 'user_id = ?',
        whereArgs: [currentUserId],
      ))
          .single;
      final gold = state['gold'] as int;
      final meta = await txn.query(
        'app_metadata',
        where: 'key = ?',
        whereArgs: ['streak_shields_$currentUserId'],
      );
      final current = meta.isEmpty
          ? 0
          : (int.tryParse(meta.single['value'] as String) ?? 0);
      if (gold < price || current >= maxShields) return false;
      await txn.update(
        'player_state',
        {'gold': gold - price},
        where: 'user_id = ?',
        whereArgs: [currentUserId],
      );
      await txn.insert(
        'app_metadata',
        {
          'key': 'streak_shields_$currentUserId',
          'value': '${current + 1}',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return true;
    });
  }

  Future<String> equippedFrame() async {
    final rows = await (await database).query(
      'app_metadata',
      where: 'key = ?',
      whereArgs: ['hero_frame_$currentUserId'],
    );
    if (rows.isEmpty) return 'frame_bronze';
    return rows.single['value'] as String;
  }

  Future<void> equipFrame(String frameId) async {
    final state = await getPlayerState();
    final owned = List<String>.from(jsonDecode(state['owned'] as String));
    if (frameId != 'frame_bronze' && !owned.contains(frameId)) return;
    await (await database).insert(
      'app_metadata',
      {
        'key': 'hero_frame_$currentUserId',
        'value': frameId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> equipAvatarBorder(int? tier) async {
    final value = tier == null ? 'auto' : '$tier';
    if (tier != null) {
      const minLevels = [1, 5, 10, 20, 30, 40];
      if (tier < 0 || tier >= minLevels.length) return;
      final state = await getPlayerState();
      final level = ((state['xp'] as int) ~/ 500) + 1;
      if (level < minLevels[tier]) return;
    }
    await (await database).insert(
      'app_metadata',
      {
        'key': 'avatar_border_$currentUserId',
        'value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, String>> playerMetaValues() async {
    final rows = await (await database).query(
      'app_metadata',
      columns: ['key', 'value'],
      where: 'key IN (?, ?, ?)',
      whereArgs: [
        'streak_shields_$currentUserId',
        'hero_frame_$currentUserId',
        'avatar_border_$currentUserId',
      ],
    );
    return {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
  }

  Future<int> activityStreak({DateTime? now, int? streakShields}) async {
    final rows = await (await database).query(
      'task_rewards',
      columns: ['earned_at'],
      where: 'user_id = ? AND active = 1 AND earned_at IS NOT NULL',
      whereArgs: [currentUserId],
    );
    final archived = await (await database).query(
      'daily_entries',
      columns: ['completed_at'],
      where:
          "user_id = ? AND status = 'completed' AND completed_at IS NOT NULL",
      whereArgs: [currentUserId],
    );
    final quantityRewards = await (await database).query('progress_rewards',
        columns: ['earned_at'],
        where: 'user_id = ? AND active = 1',
        whereArgs: [currentUserId]);
    final allRows = [
      ...quantityRewards,
      ...rows,
      ...archived.map((r) => {'earned_at': r['completed_at']}),
    ];
    final days = allRows
        .map((r) => DateTime.parse(r['earned_at'] as String).toLocal())
        .map((d) => DateTime.utc(d.year, d.month, d.day))
        .toSet();
    final today = now ?? DateTime.now();
    var cursor = DateTime.utc(today.year, today.month, today.day);
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var shieldsRemaining = streakShields ?? await streakShieldCount();
    var count = 0;
    while (true) {
      if (days.contains(cursor)) {
        count++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (count > 0 &&
          shieldsRemaining > 0 &&
          days.contains(cursor.subtract(const Duration(days: 1)))) {
        shieldsRemaining--;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return count;
  }
}
