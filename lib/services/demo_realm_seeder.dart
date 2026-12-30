part of 'database_service.dart';

/// Seeds a realistic Level 22 showcase profile directly into local SQLite so
/// reviewers and new users can explore quests, milestones, streaks, charts,
/// focus sessions, weekly targets, and unlocked pixel avatars in one tap.
extension DemoRealmSeeder on DatabaseService {
  Future<Map<String, dynamic>> resetAndSeedDemoRealm({
    String name = 'Adventurer',
  }) async {
    final db = await database;
    if (await activeTimer() != null) {
      throw DatabaseException('End your active timer before loading Demo Realm.');
    }
    await db.transaction((txn) async {
      for (final table in [
        'timer_contributions',
        'timer_quest_links',
        'timer_daily',
        'timer_sessions',
        'weekly_targets',
        'weekly_reviews',
        'progress_badges',
        'task_milestones',
        'quest_events',
        'progress_entries',
        'progress_rewards',
        'daily_entries',
        'reminder_notices',
        'quest_completions',
        'task_rewards',
        'progress_history',
        'tasks',
        'goals',
        'player_state',
        'users',
        'app_metadata',
      ]) {
        await txn.delete(table);
      }
    });
    setCurrentUserId(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('local_profile_id');
    await prefs.remove('auth_user_id');
    return seedDemoRealm(name: name);
  }

  Future<Map<String, dynamic>> seedDemoRealm({
    String name = 'Adventurer',
  }) async {
    final trimmed = name.trim().isEmpty ? 'Adventurer' : name.trim();
    if (trimmed.length > 40) {
      throw DatabaseException('Please enter a name of 1 to 40 characters.');
    }

    final db = await database;
    final existing = await restoreLocalProfile();
    if (existing != null) {
      return existing;
    }

    final now = clock();
    final today = localDay(now);
    final createdAt = now.subtract(const Duration(days: 7));
    final createdIso = createdAt.toIso8601String();
    final nowIso = now.toIso8601String();

    String dayOffset(int daysAgo) =>
        localDay(DateTime(now.year, now.month, now.day - daysAgo));

    DateTime atNoon(int daysAgo, {int hour = 11}) =>
        DateTime(now.year, now.month, now.day - daysAgo, hour, 30);

    final userId = await db.transaction((txn) async {
      final uid = await txn.insert('users', {
        'name': trimmed,
        'email': 'demo-$nowIso@device.invalid',
        'password_hash': '',
        'created_at': createdIso,
      });

      // Mark first-launch tour as skipped so Demo Realm opens straight onto
      // the populated RPG dashboard (guide remains accessible in Menu).
      await txn.insert('app_metadata', {
        'key': tutorialProgressKey(uid),
        'value': jsonEncode(
          const TutorialProgress(
            status: 'skipped',
            step: 'home',
            lessons: {'home'},
          ).toJson(),
        ),
      });

      // Level 22 hero: 10,750 XP (250/500 toward Lvl 23), 1,850 Gold,
      // Novice Adventurer (Lvl 10) + Forest Ranger (Lvl 20) + Forest Shrine unlocked.
      await txn.insert('player_state', {
        'user_id': uid,
        'xp': 10750,
        'gold': 1850,
        'owned': jsonEncode([
          'milestone_adventurer',
          'milestone_ranger',
          'theme_forest_shrine',
        ]),
        'avatar': 'milestone_ranger',
        'theme': 'midnight_rpg',
      });
      await txn.insert('app_metadata', {
        'key': 'streak_shields_$uid',
        'value': '1',
      });

      // ── 1. Goals ────────────────────────────────────────────────────────
      final healthGoalId = await txn.insert('goals', {
        'user_id': uid,
        'title': 'Daily Discipline & Energy',
        'description': 'Consistent movement, deep focus, and restorative rest.',
        'target_date': dayOffset(-30),
        'status': 'active',
        'created_at': createdIso,
        'updated_at': nowIso,
      });

      final careerGoalId = await txn.insert('goals', {
        'user_id': uid,
        'title': 'Ship Portfolio & Engineering Craft',
        'description':
            'Deliver polished apps, sharpen algorithms, and maintain clean builds.',
        'target_date': dayOffset(-14),
        'status': 'active',
        'created_at': createdIso,
        'updated_at': nowIso,
      });

      final craftGoalId = await txn.insert('goals', {
        'user_id': uid,
        'title': 'Reading & Creative Mastery',
        'description': 'Daily technical reading and calm workspace habits.',
        'target_date': dayOffset(-21),
        'status': 'active',
        'created_at': createdIso,
        'updated_at': nowIso,
      });

      // ── 2. Daily Quests (2 completed today, 2 pending today) ────────────
      final dailyEndIso = _dailyEnd(now).toIso8601String();

      final morningId = await txn.insert('tasks', {
        'goal_id': healthGoalId,
        'user_id': uid,
        'title': 'Morning Mobility & Hydration',
        'description': '10-minute stretch and a full glass of water.',
        'priority': 'medium',
        'due_date': dailyEndIso,
        'status': 'completed',
        'completed_at': atNoon(0, hour: 8).toIso8601String(),
        'reminder_sent': 0,
        'created_at': createdIso,
        'updated_at': nowIso,
        'quest_type': 'daily',
        'occurrence_day': today,
        'reminder_at': null,
        'daily_reminder_minute': 480,
        'tracking': 'checkbox',
        'target': 1.0,
        'unit': '',
        'quantity': 0.0,
      });

      final deepWorkId = await txn.insert('tasks', {
        'goal_id': careerGoalId,
        'user_id': uid,
        'title': 'Deep Work Sprint',
        'description': 'Distraction-free coding linked to the Focus timer.',
        'priority': 'high',
        'due_date': dailyEndIso,
        'status': 'pending',
        'completed_at': null,
        'reminder_sent': 0,
        'created_at': createdIso,
        'updated_at': nowIso,
        'quest_type': 'daily',
        'occurrence_day': today,
        'reminder_at': null,
        'daily_reminder_minute': 570,
        'tracking': 'quantity',
        'target': 90.0,
        'unit': 'minutes',
        'quantity': 60.0,
      });

      final readingId = await txn.insert('tasks', {
        'goal_id': craftGoalId,
        'user_id': uid,
        'title': 'Read Technical Chapter',
        'description': 'Read architecture, systems, or clean code notes.',
        'priority': 'medium',
        'due_date': dailyEndIso,
        'status': 'completed',
        'completed_at': atNoon(0, hour: 12).toIso8601String(),
        'reminder_sent': 0,
        'created_at': createdIso,
        'updated_at': nowIso,
        'quest_type': 'daily',
        'occurrence_day': today,
        'reminder_at': null,
        'daily_reminder_minute': null,
        'tracking': 'quantity',
        'target': 20.0,
        'unit': 'pages',
        'quantity': 20.0,
      });

      final journalId = await txn.insert('tasks', {
        'goal_id': healthGoalId,
        'user_id': uid,
        'title': 'Evening Wind-Down Journal',
        'description': 'Log three wins and set tomorrow’s top priority.',
        'priority': 'low',
        'due_date': dailyEndIso,
        'status': 'pending',
        'completed_at': null,
        'reminder_sent': 0,
        'created_at': createdIso,
        'updated_at': nowIso,
        'quest_type': 'daily',
        'occurrence_day': today,
        'reminder_at': null,
        'daily_reminder_minute': 1260,
        'tracking': 'checkbox',
        'target': 1.0,
        'unit': '',
        'quantity': 0.0,
      });

      // Seed 7 days of daily history (days 6..0) so streak = 7 and charts shine.
      for (var ago = 6; ago >= 0; ago--) {
        final d = dayOffset(ago);
        final doneAt = atNoon(ago, hour: 9).toIso8601String();

        // Morning Mobility: completed every single day (7-day streak anchor)
        await txn.insert('daily_entries', {
          'task_id': morningId,
          'user_id': uid,
          'day': d,
          'title': 'Morning Mobility & Hydration',
          'status': 'completed',
          'completed_at': doneAt,
          'tracking': 'checkbox',
          'target': 1.0,
          'unit': '',
          'quantity': 0.0,
        });

        // Deep Work Sprint: 90/90 past days, 60/90 today (pending)
        final dwDone = ago > 0;
        final dwQty = dwDone ? 90.0 : 60.0;
        await txn.insert('daily_entries', {
          'task_id': deepWorkId,
          'user_id': uid,
          'day': d,
          'title': 'Deep Work Sprint',
          'status': dwDone ? 'completed' : 'pending',
          'completed_at':
              dwDone ? atNoon(ago, hour: 15).toIso8601String() : null,
          'tracking': 'quantity',
          'target': 90.0,
          'unit': 'minutes',
          'quantity': dwQty,
        });
        await txn.insert('progress_entries', {
          'task_id': deepWorkId,
          'user_id': uid,
          'amount': dwQty,
          'day': d,
          'note': dwDone
              ? 'Completed focused coding block'
              : 'Morning focus session — 30 min remaining',
          'revision': 1,
          'request_key': 'demo:dw:$d',
          'created_at': atNoon(ago, hour: 14).toIso8601String(),
          'updated_at': atNoon(ago, hour: 14).toIso8601String(),
        });
        if (dwDone) {
          await txn.insert('progress_rewards', {
            'task_id': deepWorkId,
            'user_id': uid,
            'day': d,
            'xp': ProgressionPolicy.questXp('high'),
            'gold': ProgressionPolicy.legacyGold('high'),
            'active': 1,
            'earned_at': atNoon(ago, hour: 15).toIso8601String(),
          });
        }

        // Read Technical Chapter: missed 4 days ago for realistic ~88% score
        final readDone = ago != 4;
        await txn.insert('daily_entries', {
          'task_id': readingId,
          'user_id': uid,
          'day': d,
          'title': 'Read Technical Chapter',
          'status': readDone ? 'completed' : 'missed',
          'completed_at':
              readDone ? atNoon(ago, hour: 12).toIso8601String() : null,
          'tracking': 'quantity',
          'target': 20.0,
          'unit': 'pages',
          'quantity': readDone ? 20.0 : 8.0,
        });
        await txn.insert('progress_entries', {
          'task_id': readingId,
          'user_id': uid,
          'amount': readDone ? 20.0 : 8.0,
          'day': d,
          'note': readDone
              ? 'Finished chapter & wrote key takeaways'
              : 'Short session before commute',
          'revision': 1,
          'request_key': 'demo:read:$d',
          'created_at': atNoon(ago, hour: 12).toIso8601String(),
          'updated_at': atNoon(ago, hour: 12).toIso8601String(),
        });
        if (readDone) {
          await txn.insert('progress_rewards', {
            'task_id': readingId,
            'user_id': uid,
            'day': d,
            'xp': ProgressionPolicy.questXp('medium'),
            'gold': ProgressionPolicy.legacyGold('medium'),
            'active': 1,
            'earned_at': atNoon(ago, hour: 12).toIso8601String(),
          });
        }

        // Evening Journal: completed past 6 days, pending tonight
        await txn.insert('daily_entries', {
          'task_id': journalId,
          'user_id': uid,
          'day': d,
          'title': 'Evening Wind-Down Journal',
          'status': ago > 0 ? 'completed' : 'pending',
          'completed_at':
              ago > 0 ? atNoon(ago, hour: 21).toIso8601String() : null,
          'tracking': 'checkbox',
          'target': 1.0,
          'unit': '',
          'quantity': 0.0,
        });
      }

      // Scatter 28 realistic historical days across weeks 2..8 (leaving days 7-9
      // clear so the current active streak remains cleanly at 7 days) to bring
      // the 12-week pixel activity heatmap to life.
      const historicDays = [
        10, 11, 12, 13, 15, 16, 18, 19, 20, 22, 24, 25, 26, 27,
        30, 31, 33, 34, 36, 38, 39, 41, 44, 45, 48, 50, 53, 55,
      ];
      for (final ago in historicDays) {
        final d = dayOffset(ago);
        final doneCount = (ago % 4) + 1;
        final ids = [morningId, deepWorkId, readingId, journalId];
        for (var i = 0; i < doneCount; i++) {
          await txn.insert(
            'daily_entries',
            {
              'task_id': ids[i],
              'user_id': uid,
              'day': d,
              'title': 'Historical Daily Quest',
              'status': 'completed',
              'completed_at': atNoon(ago, hour: 10 + i).toIso8601String(),
              'tracking': 'checkbox',
              'target': 1.0,
              'unit': '',
              'quantity': 0.0,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }

      // Today's active checkbox reward for Morning Mobility
      await txn.insert('task_rewards', {
        'task_id': morningId,
        'user_id': uid,
        'xp': ProgressionPolicy.questXp('medium'),
        'gold': ProgressionPolicy.legacyGold('medium'),
        'active': 1,
        'earned_at': atNoon(0, hour: 8).toIso8601String(),
      });

      // ── 3. Main Quests (Milestone pinned + Measurable + Completed) ──────
      final milestoneDue = DateTime(now.year, now.month, now.day + 4, 18, 0);
      final showcaseId = await txn.insert('tasks', {
        'goal_id': careerGoalId,
        'user_id': uid,
        'title': 'Launch ProgRPG Showcase Build',
        'description':
            'Prepare the offline RPG tracker for portfolio demo and release.',
        'priority': 'high',
        'due_date': milestoneDue.toIso8601String(),
        'status': 'pending',
        'completed_at': null,
        'reminder_sent': 0,
        'created_at': createdIso,
        'updated_at': nowIso,
        'quest_type': 'main',
        'occurrence_day': null,
        'reminder_at': milestoneDue
            .subtract(const Duration(minutes: 15))
            .toIso8601String(),
        'daily_reminder_minute': null,
        'tracking': 'milestones',
        'target': 4.0,
        'unit': 'milestones',
        'quantity': 2.0,
      });

      await txn.insert('task_milestones', {
        'task_id': showcaseId,
        'user_id': uid,
        'title': 'Audit SQLite v10 schema & migrations',
        'note': 'Verified transactional rollups and offline backups.',
        'position': 0,
        'done': 1,
        'revision': 2,
        'completed_at': atNoon(3, hour: 16).toIso8601String(),
        'request_key': 'demo:ms:1',
      });
      await txn.insert('task_milestones', {
        'task_id': showcaseId,
        'user_id': uid,
        'title': 'Polish pixel-art HUD & avatar unlocks',
        'note': 'Verified crisp rendering across phone & desktop sizes.',
        'position': 1,
        'done': 1,
        'revision': 2,
        'completed_at': atNoon(1, hour: 17).toIso8601String(),
        'request_key': 'demo:ms:2',
      });
      final pinnedMilestoneId = await txn.insert('task_milestones', {
        'task_id': showcaseId,
        'user_id': uid,
        'title': 'Record Demo Realm walkthrough',
        'note': 'Capture quests, focus timer, and level-up rewards.',
        'position': 2,
        'done': 0,
        'revision': 1,
        'completed_at': null,
        'request_key': 'demo:ms:3',
      });
      await txn.insert('task_milestones', {
        'task_id': showcaseId,
        'user_id': uid,
        'title': 'Publish signed release build',
        'note': 'Run flutter analyze and full widget test suite first.',
        'position': 3,
        'done': 0,
        'revision': 1,
        'completed_at': null,
        'request_key': 'demo:ms:4',
      });

      // Pin the next unfinished milestone as the Hero Priority Quest
      await txn.insert('app_metadata', {
        'key': _priorityKey(uid),
        'value': jsonEncode({
          'task_id': showcaseId,
          'milestone_id': pinnedMilestoneId,
          'day': null,
        }),
      });

      final algoDue = DateTime(now.year, now.month, now.day + 6, 20, 0);
      final algoId = await txn.insert('tasks', {
        'goal_id': careerGoalId,
        'user_id': uid,
        'title': 'Complete 12 Algorithm Drills',
        'description': 'Dynamic programming, graphs, and sliding window sets.',
        'priority': 'medium',
        'due_date': algoDue.toIso8601String(),
        'status': 'pending',
        'completed_at': null,
        'reminder_sent': 0,
        'created_at': createdIso,
        'updated_at': nowIso,
        'quest_type': 'main',
        'occurrence_day': null,
        'reminder_at':
            algoDue.subtract(const Duration(minutes: 15)).toIso8601String(),
        'daily_reminder_minute': null,
        'tracking': 'quantity',
        'target': 12.0,
        'unit': 'problems',
        'quantity': 9.0,
      });

      for (final entry in [
        (5, 3.0, 'Graph traversal & BFS practice'),
        (3, 3.0, 'Binary search & greedy intervals'),
        (1, 3.0, 'Dynamic programming state tables'),
      ]) {
        final d = dayOffset(entry.$1);
        await txn.insert('progress_entries', {
          'task_id': algoId,
          'user_id': uid,
          'amount': entry.$2,
          'day': d,
          'note': entry.$3,
          'revision': 1,
          'request_key': 'demo:algo:$d',
          'created_at': atNoon(entry.$1, hour: 18).toIso8601String(),
          'updated_at': atNoon(entry.$1, hour: 18).toIso8601String(),
        });
      }

      final completedMainAt = atNoon(2, hour: 19).toIso8601String();
      final backupMainId = await txn.insert('tasks', {
        'goal_id': careerGoalId,
        'user_id': uid,
        'title': 'Ship Offline Backup Engine',
        'description': 'JSON export/restore with recovery snapshot safety.',
        'priority': 'high',
        'due_date': atNoon(1, hour: 18).toIso8601String(),
        'status': 'completed',
        'completed_at': completedMainAt,
        'reminder_sent': 0,
        'created_at': createdIso,
        'updated_at': completedMainAt,
        'quest_type': 'main',
        'occurrence_day': null,
        'reminder_at': null,
        'daily_reminder_minute': null,
        'tracking': 'checkbox',
        'target': 1.0,
        'unit': '',
        'quantity': 0.0,
      });
      await txn.insert('task_rewards', {
        'task_id': backupMainId,
        'user_id': uid,
        'xp': ProgressionPolicy.questXp('high'),
        'gold': ProgressionPolicy.legacyGold('high'),
        'active': 1,
        'earned_at': completedMainAt,
      });
      await txn.insert('quest_completions', {
        'task_id': backupMainId,
        'user_id': uid,
        'quest_type': 'main',
        'completed_at': completedMainAt,
        'active': 1,
      });

      // ── 4. Side Quests (1 pending, 1 completed) ─────────────────────────
      final sideDue = DateTime(now.year, now.month, now.day + 2, 19, 0);
      await txn.insert('tasks', {
        'goal_id': craftGoalId,
        'user_id': uid,
        'title': 'Organize Desk & Studio Cables',
        'description': 'Clear workspace for focused evening builds.',
        'priority': 'low',
        'due_date': sideDue.toIso8601String(),
        'status': 'pending',
        'completed_at': null,
        'reminder_sent': 0,
        'created_at': createdIso,
        'updated_at': nowIso,
        'quest_type': 'side',
        'occurrence_day': null,
        'reminder_at':
            sideDue.subtract(const Duration(minutes: 15)).toIso8601String(),
        'daily_reminder_minute': null,
        'tracking': 'checkbox',
        'target': 1.0,
        'unit': '',
        'quantity': 0.0,
      });

      final completedSideAt = atNoon(4, hour: 16).toIso8601String();
      final sketchSideId = await txn.insert('tasks', {
        'goal_id': craftGoalId,
        'user_id': uid,
        'title': 'Sketch Pixel Knight Concept',
        'description': 'Draft 32x32 armor silhouette and palette swaps.',
        'priority': 'low',
        'due_date': atNoon(3, hour: 18).toIso8601String(),
        'status': 'completed',
        'completed_at': completedSideAt,
        'reminder_sent': 0,
        'created_at': createdIso,
        'updated_at': completedSideAt,
        'quest_type': 'side',
        'occurrence_day': null,
        'reminder_at': null,
        'daily_reminder_minute': null,
        'tracking': 'checkbox',
        'target': 1.0,
        'unit': '',
        'quantity': 0.0,
      });
      await txn.insert('task_rewards', {
        'task_id': sketchSideId,
        'user_id': uid,
        'xp': ProgressionPolicy.questXp('low'),
        'gold': ProgressionPolicy.legacyGold('low'),
        'active': 1,
        'earned_at': completedSideAt,
      });
      await txn.insert('quest_completions', {
        'task_id': sketchSideId,
        'user_id': uid,
        'quest_type': 'side',
        'completed_at': completedSideAt,
        'active': 1,
      });

      // ── 5. Focus Timer Sessions & Daily Minutes (250m total focus) ──────
      final timerPlans = [
        (5, 45, 5, 'SQLite Schema Architecture', false),
        (4, 50, 5, 'Pixel UI Component Polish', false),
        (2, 60, 10, 'Backup & Restore Engine', false),
        (1, 35, 5, 'Algorithm Practice Set', false),
        (0, 60, 5, 'Deep Work Sprint', true),
      ];
      for (final plan in timerPlans) {
        final start = atNoon(plan.$1, hour: 10);
        final activeMs = plan.$2 * 60000;
        final breakMs = plan.$3 * 60000;
        final end = start.add(Duration(milliseconds: activeMs + breakMs));
        final reward = FocusReward.forMilliseconds(activeMs, version: 2);
        final sessionId = await txn.insert('timer_sessions', {
          'user_id': uid,
          'mode': 'focus',
          'state': 'completed',
          'active': 0,
          'label': plan.$4,
          'target_ms': activeMs,
          'active_ms': activeMs,
          'break_ms': breakMs,
          'anchor_ms': end.millisecondsSinceEpoch,
          'break_until_ms': null,
          'started_at': start.toIso8601String(),
          'ended_at': end.toIso8601String(),
          'xp': reward.xp,
          'gold': reward.gold,
          'sound': 1,
          'strict': 1,
          'reward_version': 2,
          'activity_open': plan.$5 ? 1 : 0,
        });
        await txn.insert('timer_daily', {
          'session_id': sessionId,
          'user_id': uid,
          'day': dayOffset(plan.$1),
          'mode': 'focus',
          'milliseconds': activeMs,
        });
        await txn.insert('timer_daily', {
          'session_id': sessionId,
          'user_id': uid,
          'day': dayOffset(plan.$1),
          'mode': 'break',
          'milliseconds': breakMs,
        });
        if (plan.$5) {
          await txn.insert('timer_quest_links', {
            'session_id': sessionId,
            'user_id': uid,
            'task_id': deepWorkId,
            'title': 'Deep Work Sprint',
            'tracking': 'quantity',
            'unit': 'minutes',
            'quest_type': 'daily',
            'linked_at': start.toIso8601String(),
            'applied': 1,
          });
          await txn.insert('timer_contributions', {
            'session_id': sessionId,
            'day': today,
            'user_id': uid,
            'task_id': deepWorkId,
            'title': 'Deep Work Sprint',
            'mode': 'focus',
            'milliseconds': activeMs,
            'amount': 60.0,
            'unit': 'minutes',
            'progress_entry_id': null,
          });
        }
      }

      // ── 6. Weekly Targets & Review ──────────────────────────────────────
      final currentWeek = localDay(weekStart(now));
      await txn.insert('weekly_targets', {
        'user_id': uid,
        'week_start': currentWeek,
        'metric': 'focus',
        'task_id': 0,
        'title': 'Focus time',
        'unit': 'minutes',
        'target': 300.0,
        'revision': 1,
      });
      await txn.insert('weekly_targets', {
        'user_id': uid,
        'week_start': currentWeek,
        'metric': 'daily',
        'task_id': 0,
        'title': 'Daily quests',
        'unit': 'completions',
        'target': 20.0,
        'revision': 1,
      });
      await txn.insert('weekly_targets', {
        'user_id': uid,
        'week_start': currentWeek,
        'metric': 'quantity',
        'task_id': readingId,
        'title': 'Read Technical Chapter',
        'unit': 'pages',
        'target': 120.0,
        'revision': 1,
      });
      await txn.insert('weekly_reviews', {
        'user_id': uid,
        'week_start': currentWeek,
        'wins':
            'Maintained a 7-day daily quest streak and shipped the offline backup engine.',
        'blockers': 'Late-afternoon context switching cut into deep work.',
        'next_step': 'Finish the Demo Realm walkthrough milestone tomorrow.',
        'updated_at': nowIso,
        'revision': 1,
      });

      // ── 7. Quest Timeline Event + Goal Progress Snapshots ───────────────
      await txn.insert('quest_events', {
        'task_id': showcaseId,
        'user_id': uid,
        'kind': 'note',
        'title': 'Launch ProgRPG Showcase Build',
        'note': 'Two milestones cleared; ready to capture walkthrough next.',
        'occurred_at': atNoon(1, hour: 17).toIso8601String(),
        'request_key': 'demo:event:showcase',
      });

      for (final gid in [healthGoalId, careerGoalId, craftGoalId]) {
        await _recalculateAndRecordGoalProgress(txn, gid);
      }

      return uid;
    });

    setCurrentUserId(userId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('local_profile_id', currentUserId);
    await refreshProgressBadges();
    try {
      await claimRewardFeedback(quiet: true);
    } catch (_) {
      /* Audio baseline is best-effort. */
    }
    return getCurrentUser();
  }
}
