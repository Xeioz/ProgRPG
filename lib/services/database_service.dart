import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/goal.dart';
import '../models/avatar_reward.dart';
import '../models/realm_theme.dart';
import '../models/progression_policy.dart';
import '../models/task.dart';
import '../models/tutorial_progress.dart';
import '../models/timer_session.dart';
import '../models/progress_history.dart';
import '../models/weekly_progress.dart';
import '../models/weekly_boss.dart';
import '../models/priority_quest.dart';

import 'package:shared_preferences/shared_preferences.dart';

part 'local_progress.dart';
part 'reward_feedback_storage.dart';
part 'daily_progress.dart';
part 'quest_statistics.dart';
part 'timer_storage.dart';
part 'backup_storage.dart';
part 'quantity_storage.dart';
part 'milestone_storage.dart';
part 'linked_progress_storage.dart';
part 'weekly_progress_storage.dart';
part 'priority_storage.dart';
part 'refinement_storage.dart';
part 'demo_realm_seeder.dart';

/// Central Local Database Service for the standalone offline mobile app.
/// Replaces the remote PHP/Laravel API service with direct, high-performance SQLite operations.
class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  Database? _database;
  Future<Database>? _opening;
  String? databasePath;
  DateTime Function() clock = DateTime.now;

  int? _currentUserId;

  DatabaseService._init();

  DatabaseService({int? currentUserId, this.databasePath})
      : _currentUserId = currentUserId;

  void setCurrentUserId(int? userId) {
    _currentUserId = userId;
  }

  int get currentUserId => _currentUserId ?? 1;

  Future<Database> get database async {
    if (_database != null) return _database!;
    try {
      _database = await (_opening ??= _initDB('progress_tracker.db'));
    } catch (_) {
      _opening = null;
      rethrow;
    }
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWebNoWebWorker;
    } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final path = kIsWeb
        ? (databasePath ?? filePath)
        : (databasePath ?? join(await getDatabasesPath(), filePath));

    return await openDatabase(
      path,
      version: 10,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createProgressTables(db);
        if (oldVersion < 3) await _createDailyTables(db, clock());
        if (oldVersion < 4) await _createQuestStatistics(db);
        if (oldVersion < 5) await _createTimerTables(db);
        if (oldVersion < 6) await _upgradePhaseTwo(db);
        if (oldVersion < 7) await _createQuantityTables(db);
        if (oldVersion < 8) await _createMilestoneTables(db);
        if (oldVersion < 9) await _createPlanningTables(db);
        if (oldVersion < 10) await _upgradeRefinements(db);
      },
      onCreate: _createDB,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _createDB(Database db, int version) async {
    // 1. Users Table
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // 2. Goals Table
    await db.execute('''
      CREATE TABLE goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        target_date TEXT,
        status TEXT NOT NULL DEFAULT 'active',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    // 3. Tasks Table
    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        priority TEXT NOT NULL DEFAULT 'medium',
        due_date TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        completed_at TEXT,
        reminder_sent INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (goal_id) REFERENCES goals(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    // 4. Progress History Table
    await db.execute('''
      CREATE TABLE progress_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        completed_tasks INTEGER NOT NULL,
        total_tasks INTEGER NOT NULL,
        progress_percentage REAL NOT NULL,
        snapshot_date TEXT NOT NULL,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (goal_id) REFERENCES goals(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    // Performance indexes
    await db.execute('CREATE INDEX idx_tasks_goal_id ON tasks(goal_id)');
    await db.execute('CREATE INDEX idx_tasks_status ON tasks(status)');
    await db.execute('CREATE INDEX idx_tasks_due_date ON tasks(due_date)');
    await db.execute(
      'CREATE INDEX idx_history_goal_id ON progress_history(goal_id)',
    );
    await _createProgressTables(db);
    await _createDailyTables(db, clock());
    await _createQuestStatistics(db);
    await _createTimerTables(db);
    await _upgradePhaseTwo(db);
    await _createQuantityTables(db);
    await _createMilestoneTables(db);
    await _createPlanningTables(db);
    await _upgradeRefinements(db);
  }

  // ---------------- PASSWORD HASHING ----------------

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  // ---------------- AUTHENTICATION ----------------

  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
    String passwordConfirmation,
  ) async {
    if (password != passwordConfirmation) {
      throw DatabaseException('Passwords do not match');
    }
    if (password.length < 6) {
      throw DatabaseException('Password must be at least 6 characters');
    }

    final db = await database;
    final normalizedEmail = email.trim().toLowerCase();

    // Check if email already registered
    final existing = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
    );

    if (existing.isNotEmpty) {
      throw DatabaseException('An account with this email already exists.');
    }

    final now = DateTime.now().toIso8601String();
    final userId = await db.insert('users', {
      'name': name.trim(),
      'email': normalizedEmail,
      'password_hash': _hashPassword(password),
      'created_at': now,
    });

    _currentUserId = userId;

    // Optional: Seed sample goal and task for demonstration if brand new user
    await _seedInitialData(db, userId);

    final user = {
      'id': userId,
      'name': name.trim(),
      'email': normalizedEmail,
      'created_at': now,
    };

    return {'token': 'local_session_$userId', 'user': user};
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final db = await database;
    final normalizedEmail = email.trim().toLowerCase();

    final results = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
    );

    if (results.isEmpty) {
      throw DatabaseException('No account found with this email.');
    }

    final userRow = results.first;
    final expectedHash = userRow['password_hash'] as String;

    if (expectedHash != _hashPassword(password)) {
      throw DatabaseException('Invalid password. Please try again.');
    }

    final userId = userRow['id'] as int;
    _currentUserId = userId;

    final user = {
      'id': userId,
      'name': userRow['name'],
      'email': userRow['email'],
      'created_at': userRow['created_at'],
    };

    return {'token': 'local_session_$userId', 'user': user};
  }

  Future<Map<String, dynamic>> getCurrentUser() async {
    final db = await database;
    final results = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [currentUserId],
    );

    if (results.isEmpty) {
      throw DatabaseException('User not found.');
    }

    final row = results.first;
    return {
      'id': row['id'],
      'name': row['name'],
      'email': row['email'],
      'created_at': row['created_at'],
    };
  }

  Future<void> logout() async {
    _currentUserId = null;
  }

  // ---------------- GOALS ----------------

  Future<List<Goal>> getGoals() async {
    final db = await database;
    final goalsData = await db.query(
      'goals',
      where: 'user_id = ?',
      whereArgs: [currentUserId],
      orderBy: 'id DESC',
    );

    final List<Goal> goals = [];
    for (final row in goalsData) {
      final goalId = row['id'] as int;

      // Count tasks for this goal
      final taskCounts = await _getTaskCountsForGoal(db, goalId);
      final total = taskCounts['total'] ?? 0;
      final completed = taskCounts['completed'] ?? 0;
      final percentage = total > 0 ? (completed / total) * 100.0 : 0.0;

      goals.add(
        Goal(
          id: goalId,
          userId: row['user_id'] as int,
          title: row['title'] as String,
          description: row['description'] as String?,
          targetDate: row['target_date'] != null
              ? DateTime.tryParse(row['target_date'] as String)
              : null,
          status: row['status'] as String? ?? 'active',
          progressPercentage: percentage,
          completedTasks: completed,
          totalTasks: total,
        ),
      );
    }
    return goals;
  }

  Future<Goal> createGoal(Goal goal) async {
    final db = await database;
    return db.transaction((txn) async {
      final now = DateTime.now().toIso8601String();
      final id = await txn.insert('goals', {
        'user_id': currentUserId,
        'title': goal.title,
        'description': goal.description,
        'target_date': goal.targetDate?.toIso8601String().split('T').first,
        'status': goal.status,
        'created_at': now,
        'updated_at': now,
      });
      await _recordProgressSnapshot(txn, id, currentUserId, 0, 0, 0);
      return goal.copyWith(
        id: id,
        progressPercentage: 0,
        completedTasks: 0,
        totalTasks: 0,
      );
    });
  }

  Future<Goal> updateGoal(int id, Goal goal) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.update(
      'goals',
      {
        'title': goal.title,
        'description': goal.description,
        'target_date': goal.targetDate?.toIso8601String().split('T').first,
        'status': goal.status,
        'updated_at': now,
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, currentUserId],
    );

    final counts = await _getTaskCountsForGoal(db, id);
    final total = counts['total'] ?? 0;
    final completed = counts['completed'] ?? 0;
    final percentage = total > 0 ? (completed / total) * 100.0 : 0.0;

    return goal.copyWith(
      progressPercentage: percentage,
      completedTasks: completed,
      totalTasks: total,
    );
  }

  Future<void> deleteGoal(int id) async {
    await reconcileDailyQuests();
    final db = await database;
    await db.transaction((txn) async {
      final tasks = await txn.query('tasks',
          where: 'goal_id = ? AND user_id = ?', whereArgs: [id, currentUserId]);
      for (final task in tasks) {
        await _cancelDailyEntry(txn, task['id'] as int, currentUserId, clock());
        await _cancelFutureNotices(
            txn, task['id'] as int, currentUserId, clock());
      }
      await txn.delete('goals',
          where: 'id = ? AND user_id = ?', whereArgs: [id, currentUserId]);
    });
  }

  Future<Map<String, dynamic>> getGoalProgress(int id) async {
    final db = await database;
    final counts = await _getTaskCountsForGoal(db, id);
    final total = counts['total'] ?? 0;
    final completed = counts['completed'] ?? 0;
    final percentage = total > 0 ? (completed / total) * 100.0 : 0.0;

    return {
      'goal_id': id,
      'total_tasks': total,
      'completed_tasks': completed,
      'progress_percentage': percentage,
    };
  }

  // ---------------- TASKS ----------------

  Future<TimerSession> timerCommand(int id, String action,
          {int focusDeltaMs = 0, Duration? breakTarget}) =>
      _timerCommand(id, action,
          focusDeltaMs: focusDeltaMs, breakTarget: breakTarget);

  Future<List<Task>> completedTasksPage(
      {int offset = 0, int limit = 50}) async {
    final rows = await (await database).rawQuery(
        '''SELECT tasks.*, goals.title AS goal_title FROM tasks
      LEFT JOIN goals ON tasks.goal_id = goals.id
      WHERE tasks.user_id = ? AND tasks.status = 'completed'
      ORDER BY tasks.completed_at DESC, tasks.id DESC LIMIT ? OFFSET ?''',
        [currentUserId, limit.clamp(1, 100), offset.clamp(0, 1 << 31)]);
    return rows.map(_taskFromRow).toList();
  }

  /// Daily records are occurrence snapshots, so resets and deletion cannot
  /// erase earned history. Filtering happens before pagination.
  Future<List<Map<String, Object?>>> completionHistoryPage(QuestType type,
      {int offset = 0, int limit = 50}) async {
    await reconcileDailyQuests();
    final db = await database;
    final paging = [limit.clamp(1, 100), offset.clamp(0, 1 << 31)];
    if (type == QuestType.daily) {
      return db.rawQuery('''SELECT task_id, title, completed_at, day
        FROM daily_entries WHERE user_id = ? AND status = 'completed'
        ORDER BY day DESC, completed_at DESC, task_id DESC LIMIT ? OFFSET ?''',
          [currentUserId, ...paging]);
    }
    return db.rawQuery('''SELECT id AS task_id, title, completed_at,
        NULL AS day FROM tasks
        WHERE user_id = ? AND status = 'completed' AND quest_type = ?
        ORDER BY completed_at DESC, id DESC LIMIT ? OFFSET ?''',
        [currentUserId, type.name, ...paging]);
  }

  Future<Task?> getTask(int id) async {
    await reconcileDailyQuests();
    final rows = await (await database)
        .rawQuery('''SELECT tasks.*, goals.title AS goal_title
      FROM tasks LEFT JOIN goals ON tasks.goal_id = goals.id
      WHERE tasks.id = ? AND tasks.user_id = ? LIMIT 1''', [id, currentUserId]);
    return rows.isEmpty ? null : _taskFromRow(rows.single);
  }

  Future<List<Task>> getTasks({
    int? goalId,
    String? status,
    String? priority,
  }) async {
    final db = await database;
    await reconcileDailyQuests();
    final whereClauses = <String>['tasks.user_id = ?'];
    final whereArgs = <dynamic>[currentUserId];

    if (goalId != null) {
      whereClauses.add('tasks.goal_id = ?');
      whereArgs.add(goalId);
    }
    if (status != null && status.isNotEmpty) {
      whereClauses.add('tasks.status = ?');
      whereArgs.add(status);
    }
    if (priority != null && priority.isNotEmpty) {
      whereClauses.add('tasks.priority = ?');
      whereArgs.add(priority);
    }

    final query = '''
      SELECT tasks.*, goals.title AS goal_title
      FROM tasks
      LEFT JOIN goals ON tasks.goal_id = goals.id
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY 
        CASE tasks.priority 
          WHEN 'high' THEN 1 
          WHEN 'medium' THEN 2 
          WHEN 'low' THEN 3 
          ELSE 4 
        END,
        tasks.due_date ASC,
        tasks.id DESC
    ''';

    final rows = await db.rawQuery(query, whereArgs);
    return rows.map((r) => _taskFromRow(r)).toList();
  }

  Future<Task> createTask(Task task) async {
    _validateTracking(task);
    _validateDailyReminder(task);
    await reconcileDailyQuests();
    final db = await database;
    return db.transaction((txn) async {
      final goals = await txn.query(
        'goals',
        where: 'id = ? AND user_id = ?',
        whereArgs: [task.goalId, currentUserId],
      );
      if (goals.isEmpty) {
        throw DatabaseException('Please choose an existing goal.');
      }
      final now = clock().toIso8601String();
      final row = <String, Object?>{
        'tracking': task.tracking.name,
        'target': task.isMilestone ? 0 : task.target,
        'unit': task.isMilestone ? 'milestones' : task.unit.trim(),
        'quantity': 0.0,
        'quest_type': task.questType.name,
        'occurrence_day':
            task.questType == QuestType.daily ? localDay(clock()) : null,
        'reminder_at': _reminderInstant(task, clock())?.toIso8601String(),
        'daily_reminder_minute':
            task.questType == QuestType.daily ? task.dailyReminderMinute : null,
        'goal_id': task.goalId,
        'user_id': currentUserId,
        'title': task.title,
        'description': task.description,
        'priority': task.priority.name,
        'due_date': task.dueDate?.toIso8601String(),
        'status': 'pending',
        'completed_at': null,
        'reminder_sent': 0,
        'created_at': now,
        'updated_at': now,
      };
      if (task.questType == QuestType.daily) {
        row['due_date'] = _dailyEnd(clock()).toIso8601String();
      }
      final id = await txn.insert('tasks', row);
      await _appendQuestEvent(
          txn, {...row, 'id': id}, 'created', 'Quest created', clock());
      await _syncDailyEntry(txn, {...row, 'id': id});
      await _syncNotice(txn, {...row, 'id': id}, clock());
      await _recalculateAndRecordGoalProgress(txn, task.goalId);
      return _taskFromRow({
        ...row,
        'id': id,
        'goal_title': goals.first['title'],
      });
    });
  }

  Future<Task> updateTask(int id, Task task) async {
    _validateTracking(task);
    _validateDailyReminder(task);
    await ensurePlayerState();
    await reconcileDailyQuests();
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'tasks',
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, currentUserId],
      );
      if (rows.isEmpty) throw DatabaseException('Task no longer exists.');
      final goals = await txn.query(
        'goals',
        where: 'id = ? AND user_id = ?',
        whereArgs: [task.goalId, currentUserId],
      );
      if (goals.isEmpty) {
        throw DatabaseException('Please choose an existing goal.');
      }
      if (rows.single['quest_type'] == 'daily' &&
          rows.single['occurrence_day'] != task.occurrenceDay) {
        throw DatabaseException(
            'A new daily quest has started. Reopen it before editing.');
      }
      final previous = rows.single;
      final hasEntries = Sqflite.firstIntValue(await txn.rawQuery(
              'SELECT COUNT(*) FROM progress_entries WHERE task_id = ? AND user_id = ?',
              [id, currentUserId]))! >
          0;
      final hasMilestones = Sqflite.firstIntValue(await txn.rawQuery(
              'SELECT COUNT(*) FROM task_milestones WHERE task_id = ?',
              [id]))! >
          0;
      final hasPlanning = (await txn.query('weekly_targets',
              where: 'task_id = ? AND user_id = ?',
              whereArgs: [id, currentUserId],
              limit: 1))
          .isNotEmpty;
      if ((hasEntries ||
              hasMilestones ||
              hasPlanning ||
              previous['status'] == 'completed') &&
          (previous['tracking'] != task.tracking.name ||
              previous['unit'] !=
                  (task.isMilestone ? 'milestones' : task.unit.trim()) ||
              previous['quest_type'] != task.questType.name)) {
        throw DatabaseException(
            'Tracking, unit and recurrence cannot change after progress. Create a new quest instead.');
      }
      final changes = <String, Object?>{
        'tracking': task.tracking.name,
        'target': task.isMilestone ? 0 : task.target,
        'unit': task.isMilestone ? 'milestones' : task.unit.trim(),
        'goal_id': task.goalId,
        'title': task.title,
        'description': task.description,
        'priority': task.priority.name,
        'daily_reminder_minute':
            task.questType == QuestType.daily ? task.dailyReminderMinute : null,
        'due_date': task.dueDate?.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (rows.single['status'] == 'completed' &&
          rows.single['quest_type'] != task.questType.name) {
        throw DatabaseException('Reopen the quest before changing its type.');
      }
      // Changing recurrence starts today; it never creates retroactive misses.
      changes['quest_type'] = task.questType.name;
      changes['occurrence_day'] =
          task.questType == QuestType.daily ? localDay(clock()) : null;
      if (task.questType == QuestType.daily) {
        changes['due_date'] = _dailyEnd(clock()).toIso8601String();
      }
      final unchangedDeadline =
          rows.single['due_date'] == changes['due_date'] &&
              rows.single['quest_type'] == changes['quest_type'];
      changes['reminder_at'] = unchangedDeadline
          ? rows.single['reminder_at']
          : _reminderInstant(task, clock())?.toIso8601String();
      if (rows.single['quest_type'] == 'daily' &&
          task.questType != QuestType.daily) {
        await _cancelDailyEntry(txn, id, currentUserId, clock());
      }
      await _syncDailyEntry(txn, {...rows.single, ...changes});
      await _syncNotice(txn, {...rows.single, ...changes}, clock());
      await txn.update(
        'tasks',
        changes,
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, currentUserId],
      );
      if (task.isMilestone) {
        await _refreshMilestones(this, txn, id, clock());
      }
      await _appendQuestEvent(txn, {...rows.single, ...changes}, 'edited',
          'Quest details updated', clock());
      if (task.isQuantity) {
        await _refreshQuantity(
            this,
            txn,
            id,
            task.questType == QuestType.daily ? localDay(clock()) : '',
            clock());
      }
      await _recalculateAndRecordGoalProgress(txn, task.goalId);
      final oldGoalId = rows.single['goal_id'] as int;
      if (oldGoalId != task.goalId) {
        await _recalculateAndRecordGoalProgress(txn, oldGoalId);
      }
      return _taskFromRow({
        ...(await txn.query('tasks', where: 'id = ?', whereArgs: [id])).single,
        'goal_title': goals.single['title'],
      });
    });
  }

  Future<void> deleteTask(int id) async {
    await reconcileDailyQuests();
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'tasks',
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, currentUserId],
      );
      if (rows.isEmpty) return;
      final activeLinks = await txn.rawQuery('''
        SELECT 1 FROM timer_quest_links link
        JOIN timer_sessions session ON session.id = link.session_id
          AND session.user_id = link.user_id
        WHERE link.task_id = ? AND link.user_id = ? AND session.active = 1
        LIMIT 1
      ''', [id, currentUserId]);
      if (activeLinks.isNotEmpty) {
        throw DatabaseException(
            'End the active timer linked to this quest before deleting it. '
            'Paused sessions and breaks must also be ended.');
      }
      await _cancelDailyEntry(txn, id, currentUserId, clock());
      await _cancelFutureNotices(txn, id, currentUserId, clock());
      await txn.delete(
        'tasks',
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, currentUserId],
      );
      await _recalculateAndRecordGoalProgress(
        txn,
        rows.single['goal_id'] as int,
      );
    });
  }

  Future<Task> completeTask(int id) => setTaskCompletion(id, true);

  Future<Task> reopenTask(int id) => setTaskCompletion(id, false);

  Future<List<Task>> getDueSoonTasks() async {
    final db = await database;
    final now = DateTime.now();
    final in24Hours = now.add(const Duration(hours: 24)).toIso8601String();

    const query = '''
      SELECT tasks.*, goals.title AS goal_title
      FROM tasks
      LEFT JOIN goals ON tasks.goal_id = goals.id
      WHERE tasks.user_id = ? 
        AND tasks.status = 'pending' 
        AND tasks.due_date IS NOT NULL
        AND tasks.due_date <= ?
      ORDER BY tasks.due_date ASC
      LIMIT 10
    ''';

    final rows = await db.rawQuery(query, [currentUserId, in24Hours]);
    return rows.map((r) => _taskFromRow(r)).toList();
  }

  // ---------------- DASHBOARD ----------------

  Future<Map<String, dynamic>> getDashboard() async {
    await reconcileDailyQuests();
    final db = await database;

    final selectedPriority = await priorityQuest();
    // 1. Active goals count
    final activeGoalsCountRes = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM goals WHERE user_id = ? AND status = 'active'",
            [currentUserId],
          ),
        ) ??
        0;

    // 2. Pending tasks count
    final pendingTasksCountRes = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM tasks WHERE user_id = ? AND status = 'pending'",
            [currentUserId],
          ),
        ) ??
        0;

    // 3. Completed tasks count
    final completedTasksCountRes = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM tasks WHERE user_id = ? AND status = 'completed'",
            [currentUserId],
          ),
        ) ??
        0;

    // 4. Overall progress percentage
    final totalTasks = pendingTasksCountRes + completedTasksCountRes;
    final overallProgress =
        totalTasks > 0 ? ((completedTasksCountRes / totalTasks) * 100.0) : 0.0;

    // 5. Goals with computed progress
    final goals = await getGoals();
    final goalsJson = goals.map((g) {
      return {
        'id': g.id,
        'title': g.title,
        'description': g.description,
        'status': g.status,
        'target_date': g.targetDate?.toIso8601String().split('T').first,
        'progress_percentage': g.progressPercentage,
        'completed_tasks': g.completedTasks,
        'total_tasks': g.totalTasks,
      };
    }).toList();

    // 6. Upcoming pending tasks
    final upcomingRows = await db.rawQuery(
      '''
      SELECT tasks.*, goals.title AS goal_title
      FROM tasks
      LEFT JOIN goals ON tasks.goal_id = goals.id
      WHERE tasks.user_id = ? AND (tasks.status = 'pending' OR tasks.quest_type = 'daily' OR tasks.completed_at >= ?)
      ORDER BY 
        CASE WHEN tasks.due_date IS NULL THEN 1 ELSE 0 END,
        tasks.due_date ASC,
        tasks.id DESC

    ''',
      [
        currentUserId,
        DateTime(clock().year, clock().month, clock().day).toIso8601String()
      ],
    );

    final upcomingTasks = upcomingRows.map((r) {
      return {
        'tracking': r['tracking'],
        'target': r['target'],
        'quantity': r['quantity'],
        'unit': r['unit'],
        'created_at': r['created_at'],
        'quest_type': r['quest_type'],
        'occurrence_day': r['occurrence_day'],
        'reminder_at': r['reminder_at'],
        'daily_reminder_minute': r['daily_reminder_minute'],
        'completed_at': r['completed_at'],
        'status': r['status'],
        'description': r['description'],
        'id': r['id'],
        'goal_id': r['goal_id'],
        'title': r['title'],
        'priority': r['priority'],
        'due_date': r['due_date'],
        'goal': {'title': r['goal_title'] ?? ''},
      };
    }).toList();

    return {
      'priority_quest': selectedPriority,
      'unread_reminders':
          (await reminderInbox()).where((n) => n['read_at'] == null).length,
      'active_goals_count': activeGoalsCountRes,
      'pending_tasks_count': pendingTasksCountRes,
      'completed_tasks_count': completedTasksCountRes,
      'overall_progress_percentage': overallProgress.toStringAsFixed(1),
      'goals': goalsJson,
      'upcoming_tasks': upcomingTasks,
    };
  }

  // ---------------- PROGRESS HISTORY ----------------

  Future<List<ProgressSnapshot>> getHistory({int? goalId}) async {
    final db = await database;
    final whereClauses = <String>['progress_history.user_id = ?'];
    final whereArgs = <dynamic>[currentUserId];

    if (goalId != null) {
      whereClauses.add('progress_history.goal_id = ?');
      whereArgs.add(goalId);
    }

    final query = '''
      SELECT progress_history.*, goals.title AS goal_title
      FROM progress_history
      LEFT JOIN goals ON progress_history.goal_id = goals.id
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY progress_history.recorded_at DESC
      LIMIT 100
    ''';

    final rows = await db.rawQuery(query, whereArgs);
    return rows.map((r) {
      return ProgressSnapshot(
        id: r['id'] as int,
        userId: r['user_id'] as int,
        goalId: r['goal_id'] as int,
        completedTasks: r['completed_tasks'] as int,
        totalTasks: r['total_tasks'] as int,
        progressPercentage: (r['progress_percentage'] as num).toDouble(),
        recordedAt:
            DateTime.tryParse(r['recorded_at'] as String) ?? DateTime.now(),
        goalTitle: r['goal_title'] as String?,
      );
    }).toList();
  }

  // ---------------- HELPER METHODS ----------------

  Future<Map<String, int>> _getTaskCountsForGoal(
    DatabaseExecutor db,
    int goalId,
  ) async {
    final total = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM tasks WHERE goal_id = ?', [
            goalId,
          ]),
        ) ??
        0;

    final completed = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM tasks WHERE goal_id = ? AND status = 'completed'",
            [goalId],
          ),
        ) ??
        0;

    return {'total': total, 'completed': completed};
  }

  Future<void> _recalculateAndRecordGoalProgress(
    DatabaseExecutor db,
    int goalId,
  ) async {
    await _reconcilePriority(db, currentUserId, clock());
    final counts = await _getTaskCountsForGoal(db, goalId);
    final total = counts['total'] ?? 0;
    final completed = counts['completed'] ?? 0;
    final percentage = total > 0 ? (completed / total) * 100.0 : 0.0;

    // Check if goal is complete
    if (total > 0 && completed == total) {
      await db.update(
        'goals',
        {'status': 'completed', 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ? AND status = ?',
        whereArgs: [goalId, 'active'],
      );
    } else {
      // Reopen goal if task was uncompleted
      await db.update(
        'goals',
        {'status': 'active', 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ? AND status = ?',
        whereArgs: [goalId, 'completed'],
      );
    }

    await _recordProgressSnapshot(
      db,
      goalId,
      currentUserId,
      completed,
      total,
      percentage,
    );
  }

  Future<void> _recordProgressSnapshot(
    DatabaseExecutor db,
    int goalId,
    int userId,
    int completed,
    int total,
    double percentage,
  ) async {
    final now = DateTime.now();
    await db.insert('progress_history', {
      'goal_id': goalId,
      'user_id': userId,
      'completed_tasks': completed,
      'total_tasks': total,
      'progress_percentage': percentage,
      'snapshot_date': now.toIso8601String().split('T').first,
      'recorded_at': now.toIso8601String(),
    });
  }

  Task _taskFromRow(Map<String, dynamic> r) {
    TaskPriority priority = TaskPriority.medium;
    if (r['priority'] == 'high') priority = TaskPriority.high;
    if (r['priority'] == 'low') priority = TaskPriority.low;

    return Task(
      createdAt: DateTime.tryParse(r['created_at']?.toString() ?? ''),
      tracking: TrackingMethod.values.firstWhere((t) => t.name == r['tracking'],
          orElse: () => TrackingMethod.checkbox),
      target: (r['target'] as num?)?.toDouble() ?? 1,
      quantity: (r['quantity'] as num?)?.toDouble() ?? 0,
      unit: r['unit'] as String? ?? '',
      questType: QuestType.values.firstWhere((t) => t.name == r['quest_type'],
          orElse: () => QuestType.main),
      occurrenceDay: r['occurrence_day'] as String?,
      reminderAt: DateTime.tryParse(r['reminder_at']?.toString() ?? ''),
      dailyReminderMinute: r['daily_reminder_minute'] as int?,
      id: r['id'] as int,
      goalId: r['goal_id'] as int,
      userId: r['user_id'] as int,
      title: r['title'] as String,
      description: r['description'] as String?,
      priority: priority,
      dueDate: r['due_date'] != null
          ? DateTime.tryParse(r['due_date'] as String)
          : null,
      status: r['status'] == 'completed'
          ? TaskStatus.completed
          : TaskStatus.pending,
      completedAt: r['completed_at'] != null
          ? DateTime.tryParse(r['completed_at'] as String)
          : null,
      reminderSent: (r['reminder_sent'] as int? ?? 0) == 1,
      goalTitle: r['goal_title'] as String?,
    );
  }

  Future<void> _seedInitialData(Database db, int userId) async {
    final now = DateTime.now();
    final target = now.add(const Duration(days: 30));

    // Sample initial goal
    final goalId = await db.insert('goals', {
      'user_id': userId,
      'title': 'Get Started with Progress Tracker',
      'description':
          'Explore features: create tasks, set deadlines, and track automated progress.',
      'target_date': target.toIso8601String().split('T').first,
      'status': 'active',
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });

    // Sample task 1
    await db.insert('tasks', {
      'goal_id': goalId,
      'user_id': userId,
      'title': 'Explore your Dashboard & Progress metrics',
      'description':
          'Tap on the progress rings to see your stats update in real-time.',
      'priority': 'high',
      'due_date': now.add(const Duration(days: 1)).toIso8601String(),
      'status': 'completed',
      'completed_at': now.toIso8601String(),
      'reminder_sent': 0,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });

    // Sample task 2
    await db.insert('tasks', {
      'goal_id': goalId,
      'user_id': userId,
      'title': 'Create your first personal goal',
      'description':
          'Go to the Goals tab and press the + button to add a new goal.',
      'priority': 'medium',
      'due_date': now.add(const Duration(days: 2)).toIso8601String(),
      'status': 'pending',
      'completed_at': null,
      'reminder_sent': 0,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });

    // Initial snapshot
    await _recordProgressSnapshot(db, goalId, userId, 1, 2, 50.0);
  }
}

class DatabaseException implements Exception {
  final String message;
  DatabaseException(this.message);

  @override
  String toString() => message;
}
