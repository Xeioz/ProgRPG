part of 'database_service.dart';

DateTime weekStart(DateTime date) {
  final d = date.toLocal();
  return DateTime(d.year, d.month, d.day - d.weekday + 1);
}

String _weekKey(DateTime date) => localDay(weekStart(date));
void _validateWeek(DateTime start) {
  if (start.year < 1900 || start.year > 2100) {
    throw DatabaseException('Choose a week between 1900 and 2100.');
  }
}

Future<Map<String, double>> _weekTotals(
    DatabaseExecutor txn, int user, DateTime week, DateTime now) async {
  final start = localDay(week),
      end = localDay(DateTime(week.year, week.month, week.day + 7));
  final daily = (await txn.rawQuery(
          "SELECT COUNT(*) AS scheduled, COALESCE(SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END),0) AS done FROM daily_entries WHERE user_id = ? AND day >= ? AND day < ? AND day <= ? AND status != 'cancelled'",
          [user, start, end, localDay(now)]))
      .single;
  final focus = (await txn.rawQuery(
          "SELECT COALESCE(SUM(milliseconds),0) AS total FROM timer_daily WHERE user_id = ? AND day >= ? AND day < ? AND mode = 'focus'",
          [user, start, end]))
      .single['total'] as num;
  final projects = (await txn.rawQuery(
          'SELECT COUNT(*) AS total FROM quest_completions WHERE user_id = ? AND active = 1 AND completed_at >= ? AND completed_at < ?',
          [user, start, end]))
      .single['total'] as num;
  final stages = (await txn.rawQuery(
          'SELECT COUNT(*) AS total FROM task_milestones WHERE user_id = ? AND done = 1 AND completed_at >= ? AND completed_at < ?',
          [user, start, end]))
      .single['total'] as num;
  return {
    'focus': focus.toDouble() / 60000,
    'daily': (daily['done'] as num).toDouble(),
    'scheduled': (daily['scheduled'] as num).toDouble(),
    'projects': projects.toDouble(),
    'milestones': stages.toDouble()
  };
}

Future<double> _targetActual(DatabaseExecutor txn, int user,
    Map<String, Object?> target, Map<String, double> totals, String end) async {
  if (target['metric'] != 'quantity') return totals[target['metric']] ?? 0;
  final result = await txn.rawQuery(
      'SELECT COALESCE(SUM(amount),0) AS total FROM progress_entries WHERE user_id = ? AND task_id = ? AND day >= ? AND day < ?',
      [user, target['task_id'], target['week_start'], end]);
  return ((result.single['total'] as num).toDouble() * 100).roundToDouble() /
      100;
}

extension WeeklyProgressStorage on DatabaseService {
  Future<Set<String>> earnedProgressBadges() async =>
      (await (await database).query('progress_badges',
              where: 'user_id = ?', whereArgs: [currentUserId]))
          .map((r) => r['badge'] as String)
          .toSet();
  Future<Map<String, double>> progressBadgeProgress() async {
    final db = await database;
    final result = <String, double>{};
    final queries = {
      'first_step':
          'SELECT COUNT(*) AS n FROM progress_entries WHERE user_id = ?',
      'project_finisher':
          "SELECT COUNT(*) AS n FROM quest_completions WHERE user_id = ? AND quest_type = 'main' AND active = 1",
      'focus_hour':
          "SELECT COALESCE(SUM(milliseconds),0) / 60000.0 AS n FROM timer_daily WHERE user_id = ? AND mode = 'focus'",
      'seven_days':
          "SELECT COUNT(DISTINCT day) AS n FROM daily_entries WHERE user_id = ? AND status = 'completed'",
    };
    for (final query in queries.entries) {
      result[query.key] =
          ((await db.rawQuery(query.value, [currentUserId])).single['n'] as num)
              .toDouble();
    }
    return result;
  }

  Future<void> refreshProgressBadges() async {
    await (await database).transaction((txn) async {
      final tests = <String, String>{
        'first_step':
            'SELECT COUNT(*) AS n FROM progress_entries WHERE user_id = ?',
        'project_finisher':
            "SELECT COUNT(*) AS n FROM quest_completions WHERE user_id = ? AND quest_type = 'main' AND active = 1",
        'focus_hour':
            "SELECT COALESCE(SUM(milliseconds),0) / 3600000 AS n FROM timer_daily WHERE user_id = ? AND mode = 'focus'",
        'seven_days':
            "SELECT COUNT(DISTINCT day) / 7 AS n FROM daily_entries WHERE user_id = ? AND status = 'completed'",
      };
      for (final test in tests.entries) {
        final value = (await txn.rawQuery(test.value, [currentUserId]))
            .single['n'] as num;
        if (value >= 1) {
          await txn.insert(
              'progress_badges',
              {
                'user_id': currentUserId,
                'badge': test.key,
                'earned_at': clock().toIso8601String()
              },
              conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    });
  }

  Future<WeeklyProgress> weeklyProgress(DateTime anchor) async {
    await reconcileDailyQuests();
    await refreshProgressBadges();
    final start = weekStart(anchor);
    _validateWeek(start);
    final end = localDay(DateTime(start.year, start.month, start.day + 7));
    return (await database).transaction((txn) async {
      final totals = await _weekTotals(txn, currentUserId, start, clock());
      final previous = await _weekTotals(txn, currentUserId,
          DateTime(start.year, start.month, start.day - 7), clock());
      final rows = await txn.query('weekly_targets',
          where: 'user_id = ? AND week_start = ?',
          whereArgs: [currentUserId, localDay(start)],
          orderBy: 'id');
      final targets = <Map<String, Object?>>[];
      for (final row in rows) {
        targets.add({
          ...row,
          'actual': await _targetActual(txn, currentUserId, row, totals, end)
        });
      }
      final reviews = await txn.query('weekly_reviews',
          where: 'user_id = ? AND week_start = ?',
          whereArgs: [currentUserId, localDay(start)]);
      final quantities = await txn.rawQuery(
          '''SELECT p.task_id, COALESCE(t.title, 'Archived quest') AS title, COALESCE(t.unit, (SELECT unit FROM weekly_targets w WHERE w.user_id=p.user_id AND w.task_id=p.task_id ORDER BY id DESC LIMIT 1), 'units (archived)') AS unit, SUM(p.amount) AS amount
        FROM progress_entries p LEFT JOIN tasks t ON t.id = p.task_id AND t.user_id = p.user_id
        WHERE p.user_id = ? AND p.day >= ? AND p.day < ? GROUP BY p.task_id ORDER BY amount DESC LIMIT 100''',
          [currentUserId, localDay(start), end]);
      final badges = (await txn.query('progress_badges',
              where: 'user_id = ?', whereArgs: [currentUserId]))
          .map((r) => r['badge'] as String)
          .toSet();
      return WeeklyProgress(
          start: start,
          asOf: clock(),
          totals: totals,
          previous: previous,
          targets: targets,
          quantities: quantities,
          review: reviews.isEmpty ? null : reviews.single,
          badges: badges);
    });
  }

  Future<void> saveWeeklyTarget(DateTime week, String metric, double target,
      {int taskId = 0, int? expectedRevision}) async {
    final start = weekStart(week);
    _validateWeek(start);
    if (start.isBefore(weekStart(clock()))) {
      throw DatabaseException('Past weekly targets are read-only.');
    }
    _validateAmount(target);
    if (!weeklyMetrics.containsKey(metric) ||
        (metric != 'quantity' && taskId != 0)) {
      throw DatabaseException('Choose a valid target metric.');
    }
    if (metric != 'quantity' &&
        metric != 'focus' &&
        target != target.roundToDouble()) {
      throw DatabaseException('Completion targets use whole numbers.');
    }
    await (await database).transaction((txn) async {
      var title = weeklyMetrics[metric]!,
          unit = metric == 'focus' ? 'minutes' : 'completions';
      if (metric == 'quantity') {
        final tasks = await txn.query('tasks',
            where: "id = ? AND user_id = ? AND tracking = 'quantity'",
            whereArgs: [taskId, currentUserId]);
        if (tasks.isEmpty) {
          throw DatabaseException('Choose an existing quantity quest.');
        }
        title = tasks.single['title'] as String;
        unit = tasks.single['unit'] as String;
      }
      final rows = await txn.query('weekly_targets',
          where:
              'user_id = ? AND week_start = ? AND metric = ? AND task_id = ?',
          whereArgs: [currentUserId, localDay(start), metric, taskId]);
      final previous = rows.isEmpty ? null : rows.single;
      if ((previous == null && expectedRevision != null) ||
          (previous != null && previous['revision'] != expectedRevision)) {
        throw DatabaseException('This target changed. Refresh before saving.');
      }
      if (previous == null &&
          (await txn.query('weekly_targets',
                      where: 'user_id = ? AND week_start = ?',
                      whereArgs: [currentUserId, localDay(start)]))
                  .length >=
              20) {
        throw DatabaseException('Use up to 20 targets per week.');
      }
      if (previous == null) {
        await txn.insert('weekly_targets', {
          'user_id': currentUserId,
          'week_start': localDay(start),
          'metric': metric,
          'task_id': taskId,
          'title': title,
          'unit': unit,
          'target': target
        });
      } else {
        await txn.update('weekly_targets',
            {'target': target, 'revision': (previous['revision'] as int) + 1},
            where: 'id = ?', whereArgs: [previous['id']]);
      }
    });
  }

  Future<int> copyPreviousWeeklyTargets(DateTime week) async {
    final start = weekStart(week);
    _validateWeek(start);
    if (start.isBefore(weekStart(clock()))) {
      throw DatabaseException('Past weekly targets are read-only.');
    }
    return (await database).transaction((txn) async {
      final rows = await txn.query('weekly_targets',
          where: 'user_id = ? AND week_start = ?',
          whereArgs: [
            currentUserId,
            localDay(DateTime(start.year, start.month, start.day - 7))
          ],
          orderBy: 'id');
      var count = (await txn.query('weekly_targets',
              where: 'user_id = ? AND week_start = ?',
              whereArgs: [currentUserId, localDay(start)]))
          .length;
      var copied = 0;
      for (final row in rows) {
        if (count >= 20) break;
        if ((await txn.query('weekly_targets',
                where:
                    'user_id = ? AND week_start = ? AND metric = ? AND task_id = ?',
                whereArgs: [
              currentUserId,
              localDay(start),
              row['metric'],
              row['task_id']
            ]))
            .isNotEmpty) {
          continue;
        }
        if (row['metric'] == 'quantity' &&
            (await txn.query('tasks',
                    where:
                        "id = ? AND user_id = ? AND tracking = 'quantity' AND unit = ?",
                    whereArgs: [row['task_id'], currentUserId, row['unit']]))
                .isEmpty) {
          continue;
        }
        await txn.insert('weekly_targets', {
          for (final key in [
            'user_id',
            'metric',
            'task_id',
            'title',
            'unit',
            'target'
          ])
            key: row[key],
          'week_start': localDay(start)
        });
        count++;
        copied++;
      }
      return copied;
    });
  }

  Future<void> deleteWeeklyTarget(int id, int revision) async {
    await (await database).transaction((txn) async {
      final rows = await txn.query('weekly_targets',
          where: 'id = ? AND user_id = ?', whereArgs: [id, currentUserId]);
      if (rows.isEmpty ||
          rows.single['revision'] != revision ||
          (rows.single['week_start'] as String).compareTo(_weekKey(clock())) <
              0) {
        throw DatabaseException(
            'This target changed or belongs to a past week.');
      }
      await txn.delete('weekly_targets', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> saveWeeklyReview(DateTime week,
      {required String wins,
      required String blockers,
      required String nextStep,
      int? expectedRevision}) async {
    final start = weekStart(week);
    _validateWeek(start);
    if (start.isAfter(weekStart(clock()))) {
      throw DatabaseException('Review a week after it starts.');
    }
    if ([wins, blockers, nextStep].any((s) => s.length > 2000) ||
        [wins, blockers, nextStep].every((s) => s.trim().isEmpty)) {
      throw DatabaseException(
          'Write at least one reflection, up to 2000 characters per field.');
    }
    await (await database).transaction((txn) async {
      final rows = await txn.query('weekly_reviews',
          where: 'user_id = ? AND week_start = ?',
          whereArgs: [currentUserId, localDay(start)]);
      final previous = rows.isEmpty ? null : rows.single;
      if ((previous == null && expectedRevision != null) ||
          (previous != null && previous['revision'] != expectedRevision)) {
        throw DatabaseException('This review changed. Refresh before saving.');
      }
      await txn.insert(
          'weekly_reviews',
          {
            'user_id': currentUserId,
            'week_start': localDay(start),
            'wins': wins.trim(),
            'blockers': blockers.trim(),
            'next_step': nextStep.trim(),
            'updated_at': clock().toIso8601String(),
            'revision': (previous?['revision'] as int? ?? 0) + 1
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<WeeklyBossStatus> weeklyBossStatus() async {
    final now = clock();
    final start = weekStart(now);
    final db = await database;
    final totals = await _weekTotals(db, currentUserId, start, now);
    return WeeklyBossStatus(
      boss: WeeklyBossStatus.bossForWeek(start),
      dailyCount: (totals['daily'] ?? 0).round(),
      projectCount: (totals['projects'] ?? 0).round(),
      milestoneCount: (totals['milestones'] ?? 0).round(),
      focusMinutes: (totals['focus'] ?? 0).round(),
    );
  }

  Future<Map<String, HeatmapDay>> activityHeatmap({int weeks = 12}) async {
    final db = await database;
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: weeks * 7));
    final startKey = localDay(start);

    final dailyRows = await db.rawQuery(
      '''SELECT day, COUNT(*) AS n FROM daily_entries
         WHERE user_id = ? AND status = 'completed' AND day >= ?
         GROUP BY day''',
      [currentUserId, startKey],
    );
    final questRows = await db.rawQuery(
      '''SELECT substr(completed_at, 1, 10) AS day, COUNT(*) AS n
         FROM quest_completions
         WHERE user_id = ? AND active = 1 AND completed_at IS NOT NULL AND substr(completed_at, 1, 10) >= ?
         GROUP BY substr(completed_at, 1, 10)''',
      [currentUserId, startKey],
    );
    final focusRows = await db.rawQuery(
      '''SELECT day, COALESCE(SUM(milliseconds), 0) AS ms FROM timer_daily
         WHERE user_id = ? AND mode = 'focus' AND day >= ?
         GROUP BY day''',
      [currentUserId, startKey],
    );

    final questsByDay = <String, int>{};
    for (final row in dailyRows) {
      final d = row['day'] as String;
      questsByDay[d] = (questsByDay[d] ?? 0) + (row['n'] as num).toInt();
    }
    for (final row in questRows) {
      final d = row['day'] as String;
      questsByDay[d] = (questsByDay[d] ?? 0) + (row['n'] as num).toInt();
    }
    final focusByDay = <String, int>{};
    for (final row in focusRows) {
      final d = row['day'] as String;
      focusByDay[d] = ((row['ms'] as num).toDouble() / 60000).round();
    }

    final keys = {...questsByDay.keys, ...focusByDay.keys};
    return {
      for (final k in keys)
        k: HeatmapDay(
          dayKey: k,
          quests: questsByDay[k] ?? 0,
          focusMinutes: focusByDay[k] ?? 0,
        ),
    };
  }
}
