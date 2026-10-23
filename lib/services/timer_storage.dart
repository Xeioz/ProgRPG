part of 'database_service.dart';

Future<void> _upgradePhaseTwo(DatabaseExecutor db) async {
  final columns = (await db.rawQuery('PRAGMA table_info(timer_sessions)'))
      .map((r) => r['name'])
      .toSet();
  if (!columns.contains('strict')) {
    await db.execute(
        'ALTER TABLE timer_sessions ADD COLUMN strict INTEGER NOT NULL DEFAULT 1');
  }
  if (!columns.contains('reward_version')) {
    await db.execute(
        'ALTER TABLE timer_sessions ADD COLUMN reward_version INTEGER NOT NULL DEFAULT 1');
  }
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tasks_user_status ON tasks(user_id, status)');
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_timer_day_user ON timer_daily(user_id, day)');
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_timer_ended_user ON timer_sessions(user_id, ended_at)');
  await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_completion_user_date ON quest_completions(user_id, completed_at)');
}

Future<void> _createTimerTables(DatabaseExecutor db) async {
  await db.execute('''CREATE TABLE timer_sessions (
    id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL,
    mode TEXT NOT NULL, state TEXT NOT NULL, active INTEGER NOT NULL DEFAULT 1,
    label TEXT NOT NULL DEFAULT '', target_ms INTEGER, active_ms INTEGER NOT NULL DEFAULT 0,
    break_ms INTEGER NOT NULL DEFAULT 0, anchor_ms INTEGER NOT NULL,
    break_until_ms INTEGER, started_at TEXT NOT NULL, ended_at TEXT,
    xp INTEGER NOT NULL DEFAULT 0, gold INTEGER NOT NULL DEFAULT 0,
    sound INTEGER NOT NULL DEFAULT 1)''');
  await db.execute(
      'CREATE UNIQUE INDEX one_active_timer_per_user ON timer_sessions(user_id) WHERE active = 1');
  await db.execute('''CREATE TABLE timer_daily (
    session_id INTEGER NOT NULL, user_id INTEGER NOT NULL, day TEXT NOT NULL,
    mode TEXT NOT NULL, milliseconds INTEGER NOT NULL,
    PRIMARY KEY(session_id, day, mode))''');
}

Future<void> _recordTimerTime(DatabaseExecutor db, Map<String, Object?> row,
    String mode, DateTime start, int milliseconds) async {
  var cursor = start.toLocal();
  var remaining = milliseconds;
  while (remaining > 0) {
    final midnight = DateTime(cursor.year, cursor.month, cursor.day + 1);
    final chunk = remaining < midnight.difference(cursor).inMilliseconds
        ? remaining
        : midnight.difference(cursor).inMilliseconds;
    final changed = await db.rawUpdate(
        'UPDATE timer_daily SET milliseconds = milliseconds + ? WHERE session_id = ? AND day = ? AND mode = ?',
        [chunk, row['id'], localDay(cursor), mode]);
    if (changed == 0) {
      await db.insert('timer_daily', {
        'session_id': row['id'],
        'user_id': row['user_id'],
        'day': localDay(cursor),
        'mode': mode,
        'milliseconds': chunk,
      });
    }
    remaining -= chunk;
    cursor = midnight;
  }
}

extension TimerStorage on DatabaseService {
  Future<TimerSession?> activeTimer() async {
    final rows = await (await database).query('timer_sessions',
        where: 'user_id = ? AND active = 1', whereArgs: [currentUserId]);
    return rows.isEmpty ? null : TimerSession.fromRow(rows.single);
  }

  Future<TimerSession> startTimer(TimerMode mode,
      {Duration? target,
      String label = '',
      bool sound = true,
      bool strict = true,
      int rewardVersion = 2,
      int? taskId,
      int? continuationOf}) async {
    if (mode != TimerMode.open &&
        (target == null ||
            target.inMilliseconds <= 0 ||
            target.inMilliseconds > 10800000 ||
            (target.inSeconds < 60 && taskId == null))) {
      throw DatabaseException('Choose a duration between 1 and 180 minutes.');
    }
    await ensurePlayerState();
    await reconcileDailyQuests();
    final now = clock();
    return (await database).transaction((txn) async {
      if ((await txn.query('timer_sessions',
              where: 'user_id = ? AND active = 1', whereArgs: [currentUserId]))
          .isNotEmpty) {
        throw DatabaseException(
            'Finish your current session before starting another.');
      }
      if (mode != TimerMode.open && target!.inSeconds < 60) {
        final tasks = await txn.query('tasks',
            where: 'id = ? AND user_id = ?',
            whereArgs: [taskId, currentUserId]);
        if (tasks.isEmpty || !Task.fromJson(tasks.single).isTimerDriven) {
          throw DatabaseException(
              'Sub-minute countdowns require a linked time target.');
        }
      }
      if (continuationOf != null) {
        final prior = await txn.query('timer_sessions',
            where:
                'id = ? AND user_id = ? AND active = 0 AND activity_open = 1',
            whereArgs: [continuationOf, currentUserId]);
        if (prior.isEmpty) {
          throw DatabaseException(
              'This activity has already been continued or stopped.');
        }
      }
      final row = <String, Object?>{
        'user_id': currentUserId,
        'mode': mode.name,
        'state': 'running',
        'active': 1,
        'label': label.trim(),
        'target_ms': mode == TimerMode.open ? null : target!.inMilliseconds,
        'active_ms': 0,
        'break_ms': 0,
        'anchor_ms': now.millisecondsSinceEpoch,
        'break_until_ms': null,
        'started_at': now.toIso8601String(),
        'xp': 0,
        'gold': 0,
        'sound': sound ? 1 : 0,
        'strict': strict ? 1 : 0,
        'reward_version': rewardVersion
      };
      final id = await txn.insert('timer_sessions', row);
      if (taskId != null) {
        await _linkTimerQuest(txn, id, currentUserId, taskId, now);
      }
      if (continuationOf != null) {
        await txn.update('timer_sessions', {'activity_open': 0},
            where: 'id = ? AND user_id = ?',
            whereArgs: [continuationOf, currentUserId]);
      }
      return TimerSession.fromRow({...row, 'id': id});
    });
  }

  /// Every transition and reward payout is atomic and idempotent. Focus elapsed
  /// time is supplied by a foreground monotonic clock, never recovered wall time.
  Future<TimerSession> _timerCommand(int id, String action,
      {int focusDeltaMs = 0, Duration? breakTarget}) async {
    await reconcileDailyQuests();
    return (await database).transaction((txn) async {
      final records = await txn.query('timer_sessions',
          where: 'id = ? AND user_id = ?', whereArgs: [id, currentUserId]);
      if (records.isEmpty) throw DatabaseException('Timer session not found.');
      final row = Map<String, Object?>.from(records.single);
      if (row['active'] == 0) return TimerSession.fromRow(row);
      final now = clock();
      final previousAnchor =
          DateTime.fromMillisecondsSinceEpoch(row['anchor_ms'] as int);
      var activeMs = row['active_ms'] as int;
      var breakMs = row['break_ms'] as int;
      var endingAt = now;
      if (row['state'] == 'running') {
        final foregroundFocus = row['mode'] == 'focus' && row['strict'] == 1;
        var delta = foregroundFocus
            ? focusDeltaMs
            : now.difference(previousAnchor).inMilliseconds;
        delta = delta < 0 ? 0 : delta;
        final measuredDelta = delta;
        final target = row['target_ms'] as int?;
        if (target != null && delta > target - activeMs) {
          delta = target - activeMs;
        }
        final start = foregroundFocus
            ? now.subtract(Duration(milliseconds: measuredDelta))
            : previousAnchor;
        await _recordTimerTime(txn, row, row['mode'] as String, start, delta);
        activeMs += delta;
        if (target != null && activeMs >= target) {
          row['state'] = 'completed';
          endingAt = start.add(Duration(milliseconds: delta));
        }
      } else if (row['state'] == 'break') {
        final delta = now.difference(previousAnchor).inMilliseconds;
        if (delta > 0) {
          await _recordTimerTime(txn, row, 'break', previousAnchor, delta);
          breakMs += delta;
        }
      }
      if (row['state'] != 'completed') {
        switch (action) {
          case 'pause':
            row['state'] = 'paused';
            row['break_until_ms'] = null;
          case 'resume':
            row['state'] = 'running';
            row['break_until_ms'] = null;
          case 'break':
            if (row['state'] != 'break') {
              row['state'] = 'break';
              row['break_until_ms'] = breakTarget == null
                  ? null
                  : now.add(breakTarget).millisecondsSinceEpoch;
            }
          case 'end':
            row['state'] = 'ended';
          case 'recover':
            if (row['mode'] == 'focus' &&
                row['strict'] == 1 &&
                row['state'] == 'running') {
              row['state'] = 'paused';
            }
          case 'tick':
            break;
          default:
            throw DatabaseException('Unknown timer action.');
        }
      }
      row['active_ms'] = activeMs;
      row['break_ms'] = breakMs;
      // A backward wall-clock change must not make the same interval count twice.
      row['anchor_ms'] = now.isBefore(previousAnchor) &&
              (action == 'tick' || action == 'recover')
          ? previousAnchor.millisecondsSinceEpoch
          : now.millisecondsSinceEpoch;
      if (row['state'] == 'ended' || row['state'] == 'completed') {
        final reward = row['mode'] == 'focus'
            ? FocusReward.forMilliseconds(activeMs,
                version: row['reward_version'] as int)
            : const FocusReward(0, 0);
        row['xp'] = reward.xp;
        row['gold'] = reward.gold;
        row['active'] = 0;
        row['ended_at'] = endingAt.toIso8601String();
        row['break_until_ms'] = null;
        await txn.rawUpdate(
            'UPDATE player_state SET xp = xp + ?, gold = gold + ? WHERE user_id = ?',
            [reward.xp, reward.gold, currentUserId]);
        await _applyTimerQuest(this, txn, row, now);
        await _unlockLevelRewards(txn, currentUserId);
      }
      await txn.update('timer_sessions', row, where: 'id = ?', whereArgs: [id]);
      return TimerSession.fromRow(row);
    });
  }

  Future<List<Map<String, Object?>>> timerTimeRecords(
          {String? start, String? end}) async =>
      (await database).rawQuery(
          '''SELECT day, mode, SUM(milliseconds) AS milliseconds FROM timer_daily
        WHERE user_id = ? ${start == null ? '' : 'AND day >= ?'} ${end == null ? '' : 'AND day < ?'}
        GROUP BY day, mode ORDER BY day DESC''',
          [currentUserId, if (start != null) start, if (end != null) end]);
  Future<List<Map<String, Object?>>> timerSessionRecords(
          {DateTime? start, DateTime? end}) async =>
      (await database).query('timer_sessions',
          where:
              "user_id = ? ${start == null ? '' : 'AND ended_at >= ?'} ${end == null ? '' : 'AND ended_at < ?'}",
          whereArgs: [
            currentUserId,
            if (start != null) start.toIso8601String(),
            if (end != null) end.toIso8601String()
          ],
          orderBy: 'id DESC');
}
