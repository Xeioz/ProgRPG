part of 'database_service.dart';

const _backupTables = [
  'users',
  'goals',
  'tasks',
  'progress_history',
  'player_state',
  'task_rewards',
  'app_metadata',
  'daily_entries',
  'reminder_notices',
  'quest_completions',
  'timer_sessions',
  'timer_daily',
  'progress_entries',
  'progress_rewards',
  'task_milestones',
  'quest_events',
  'timer_quest_links',
  'timer_contributions',
  'weekly_targets',
  'weekly_reviews',
  'progress_badges',
];
const maxBackupBytes = 20 * 1024 * 1024;

class BackupInfo {
  final Map<String, dynamic> payload;
  BackupInfo(this.payload);
  int get profileId => payload['profileId'] as int;
  int get questCount => (payload['tables']['tasks'] as List).length;
  String get createdAt => payload['createdAt'] as String;
}

extension BackupStorage on DatabaseService {
  Future<void> _requireStoppedTimer(DatabaseExecutor db) async {
    if ((await db.query('timer_sessions', where: 'active = 1', limit: 1))
        .isNotEmpty) {
      throw DatabaseException(
          'End your active timer before backing up or restoring.');
    }
  }

  Future<String> _snapshot(DatabaseExecutor db) async {
    final tables = <String, Object?>{};
    for (final table in _backupTables) {
      tables[table] = await db.query(table);
    }
    final payload = jsonEncode({
      'schema': 10,
      'profileId': currentUserId,
      'createdAt': clock().toUtc().toIso8601String(),
      'tables': tables,
    });
    final encoded = jsonEncode({
      'format': 'progrpg-backup',
      'version': 1,
      'payload': payload,
      'sha256': sha256.convert(utf8.encode(payload)).toString(),
    });
    if (utf8.encode(encoded).length > maxBackupBytes) {
      throw DatabaseException(
          'Backup exceeds the supported 20 MB limit. No data was changed.');
    }
    return encoded;
  }

  Future<String> exportBackup() async {
    await ensurePlayerState();
    return (await database).transaction((txn) async {
      await _requireStoppedTimer(txn);
      return _snapshot(txn);
    });
  }

  Future<BackupInfo> inspectBackup(String text) async {
    try {
      if (utf8.encode(text).length > maxBackupBytes) {
        throw const FormatException();
      }
      final envelope = jsonDecode(text) as Map<String, dynamic>;
      if (envelope['format'] != 'progrpg-backup' || envelope['version'] != 1) {
        throw const FormatException();
      }
      final payload = envelope['payload'] as String;
      if (sha256.convert(utf8.encode(payload)).toString() !=
          envelope['sha256']) {
        throw const FormatException();
      }
      final data = jsonDecode(payload) as Map<String, dynamic>;
      if (![5, 6, 7, 8, 9, 10].contains(data['schema']) ||
          data['profileId'] is! int ||
          DateTime.tryParse(data['createdAt'] as String) == null) {
        throw const FormatException();
      }
      final tables = data['tables'] as Map<String, dynamic>;
      // Upgrade previous backups in memory; keep all previously earned rewards.
      if (data['schema'] == 5) {
        for (final row in tables['timer_sessions'] as List) {
          row['strict'] = 1;
          row['reward_version'] = 1;
        }
      }
      if ((data['schema'] as int) < 7) {
        tables['progress_entries'] = <dynamic>[];
        tables['progress_rewards'] = <dynamic>[];
        for (final table in ['tasks', 'daily_entries']) {
          for (final row in tables[table] as List) {
            row['tracking'] = 'checkbox';
            row['target'] = 1.0;
            row['unit'] = '';
            row['quantity'] = 0.0;
          }
        }
      }
      if ((data['schema'] as int) < 8) {
        tables['task_milestones'] = <dynamic>[];
        tables['quest_events'] = <dynamic>[];
      }
      if ((data['schema'] as int) < 9) {
        for (final table in [
          'timer_quest_links',
          'timer_contributions',
          'weekly_targets',
          'weekly_reviews',
          'progress_badges'
        ]) {
          tables[table] = <dynamic>[];
        }
      }
      if ((data['schema'] as int) < 10) {
        for (final row in tables['tasks'] as List) {
          row['daily_reminder_minute'] = null;
        }
        final latest = <int, Map<String, dynamic>>{};
        for (final raw in tables['timer_sessions'] as List) {
          final row = raw as Map<String, dynamic>;
          row['activity_open'] = 0;
          final user = row['user_id'] as int;
          if (latest[user] == null ||
              (row['id'] as int) > (latest[user]!['id'] as int)) {
            latest[user] = row;
          }
        }
        for (final row in latest.values) {
          row['activity_open'] = 1;
        }
      }
      if (tables.length != _backupTables.length ||
          !_backupTables.every(tables.containsKey)) {
        throw const FormatException();
      }
      final db = await database;
      final userIds = <int>{};
      for (final table in _backupTables) {
        final columns = await db.rawQuery('PRAGMA table_info($table)');
        final rows = tables[table] as List;
        if (rows.length > 200000) throw const FormatException();
        for (final raw in rows) {
          final row = raw as Map<String, dynamic>;
          if (row.length != columns.length) throw const FormatException();
          for (final column in columns) {
            final name = column['name'] as String;
            if (!row.containsKey(name)) throw const FormatException();
            final value = row[name];
            if (value == null) {
              if (column['notnull'] == 1 || column['pk'] == 1) {
                throw const FormatException();
              }
              continue;
            }
            switch (column['type']) {
              case 'INTEGER':
                if (value is! int ||
                    value < -9007199254740991 ||
                    value > 9007199254740991) {
                  throw const FormatException();
                }
              case 'REAL':
                if (value is! num || !value.isFinite) {
                  throw const FormatException();
                }
              case 'TEXT':
                if (value is! String || value.length > 100000) {
                  throw const FormatException();
                }
            }
            if ((name.endsWith('_at') ||
                    name == 'target_date' ||
                    name == 'due_date' ||
                    name == 'snapshot_date' ||
                    name == 'day' ||
                    name == 'occurrence_day') &&
                value is String &&
                !(table == 'progress_rewards' &&
                    name == 'day' &&
                    value.isEmpty) &&
                DateTime.tryParse(value) == null) {
              throw const FormatException();
            }
            if (['xp', 'gold', 'active_ms', 'break_ms', 'milliseconds']
                    .contains(name) &&
                value is num &&
                value < 0) {
              throw const FormatException();
            }
          }
          if (table == 'users') userIds.add(row['id'] as int);
          if (row.containsKey('user_id') && !userIds.contains(row['user_id'])) {
            throw const FormatException();
          }
          if (table == 'tasks' &&
              row['daily_reminder_minute'] != null &&
              (row['quest_type'] != 'daily' ||
                  (row['daily_reminder_minute'] as int) < 0 ||
                  (row['daily_reminder_minute'] as int) > 1439)) {
            throw const FormatException();
          }
          if (table == 'tasks' &&
              (!['daily', 'main', 'side'].contains(row['quest_type']) ||
                  !['pending', 'completed'].contains(row['status']) ||
                  !['low', 'medium', 'high'].contains(row['priority']) ||
                  (row['quest_type'] == 'daily' &&
                      row['occurrence_day'] == null))) {
            throw const FormatException();
          }
          if (['tasks', 'daily_entries'].contains(table)) {
            if (!['checkbox', 'quantity', 'milestones']
                    .contains(row['tracking']) ||
                (row['target'] as num) <
                    (row['tracking'] == 'milestones' ? 0 : .000001) ||
                (row['target'] as num) > maxProgressAmount ||
                (row['quantity'] as num) < 0 ||
                (row['unit'] as String).length > 24 ||
                (row['tracking'] == 'quantity' &&
                    (row['unit'] as String).trim().isEmpty)) {
              throw const FormatException();
            }
          }
          if (table == 'task_milestones' &&
              ((row['revision'] as int) < 1 ||
                  ![0, 1].contains(row['done']) ||
                  (row['title'] as String).trim().isEmpty ||
                  (row['title'] as String).length > 100 ||
                  (row['note'] as String).length > 1000 ||
                  (row['position'] as int) < 0 ||
                  (row['request_key'] as String).isEmpty ||
                  (row['request_key'] as String).length > 100)) {
            throw const FormatException();
          }
          if (table == 'progress_entries') {
            _validateAmount((row['amount'] as num).toDouble());
            if ((row['revision'] as int) < 1 ||
                (row['note'] as String).length > 1000 ||
                (row['request_key'] as String).isEmpty) {
              throw const FormatException();
            }
          }
          if (table == 'player_state') {
            final owned = jsonDecode(row['owned'] as String);
            if (owned is! List || owned.any((v) => v is! String)) {
              throw const FormatException();
            }
          }
          if (table == 'daily_entries' &&
              !['pending', 'completed', 'missed', 'cancelled']
                  .contains(row['status'])) {
            throw const FormatException();
          }
          for (final flag in [
            'active',
            'sound',
            'reminder_sent',
            'strict',
            'activity_open'
          ]) {
            if (row.containsKey(flag) && ![0, 1].contains(row[flag])) {
              throw const FormatException();
            }
          }
          if (table == 'timer_sessions' &&
              (row['active'] != 0 ||
                  ![1, 2].contains(row['reward_version']) ||
                  !['ended', 'completed'].contains(row['state']) ||
                  !['focus', 'busy', 'open'].contains(row['mode']))) {
            throw const FormatException();
          }
        }
      }
      final totals = <String, double>{};
      for (final entry in tables['progress_entries'] as List) {
        for (final day in ['', entry['day'] as String]) {
          final key = '${entry['user_id']}/${entry['task_id']}/$day';
          totals[key] =
              (totals[key] ?? 0) + (entry['amount'] as num).toDouble();
        }
      }
      for (final table in ['tasks', 'daily_entries']) {
        for (final row in tables[table] as List) {
          if (row['tracking'] != 'quantity') continue;
          final day = table == 'daily_entries'
              ? row['day']
              : row['quest_type'] == 'daily'
                  ? row['occurrence_day']
                  : '';
          final key =
              '${row['user_id']}/${table == 'tasks' ? row['id'] : row['task_id']}/$day';
          final sum = ((totals[key] ?? 0) * 100).roundToDouble() / 100;
          if (((row['quantity'] as num) - sum).abs() > .005 ||
              ((row['status'] == 'completed') !=
                  (sum >= (row['target'] as num)))) {
            throw const FormatException();
          }
        }
      }
      for (final milestone in tables['task_milestones'] as List) {
        final parents = (tables['tasks'] as List).where((t) =>
            t['id'] == milestone['task_id'] &&
            t['user_id'] == milestone['user_id'] &&
            t['tracking'] == 'milestones' &&
            t['quest_type'] == 'main');
        if (parents.length != 1 ||
            ((milestone['done'] == 1) != (milestone['completed_at'] != null))) {
          throw const FormatException();
        }
      }
      for (final row in tables['tasks'] as List) {
        if (row['tracking'] != 'milestones') continue;
        final milestones = (tables['task_milestones'] as List)
            .where((m) =>
                m['task_id'] == row['id'] && m['user_id'] == row['user_id'])
            .toList();
        if (milestones.map((m) => m['position']).toSet().length !=
            milestones.length) {
          throw const FormatException();
        }
        final done = milestones.where((m) => m['done'] == 1).length;
        if (row['quest_type'] != 'main' ||
            milestones.length > 50 ||
            row['target'] != milestones.length ||
            row['quantity'] != done ||
            ((row['status'] == 'completed') !=
                (milestones.isNotEmpty && done == milestones.length))) {
          throw const FormatException();
        }
      }
      for (final row in tables['timer_quest_links'] as List) {
        final sessions = (tables['timer_sessions'] as List).where((r) =>
            r['id'] == row['session_id'] && r['user_id'] == row['user_id']);
        if (sessions.length != 1 ||
            row['applied'] != 1 ||
            !['checkbox', 'quantity', 'milestones'].contains(row['tracking']) ||
            !['daily', 'main', 'side'].contains(row['quest_type'])) {
          throw const FormatException();
        }
      }
      for (final row in tables['timer_contributions'] as List) {
        final links = (tables['timer_quest_links'] as List).where((r) =>
            r['session_id'] == row['session_id'] &&
            r['user_id'] == row['user_id'] &&
            r['task_id'] == row['task_id']);
        final records = (tables['timer_daily'] as List).where((r) =>
            r['session_id'] == row['session_id'] &&
            r['user_id'] == row['user_id'] &&
            r['day'] == row['day'] &&
            r['mode'] == row['mode']);
        if (links.length != 1 ||
            records.length != 1 ||
            (row['milliseconds'] as num) <= 0 ||
            row['milliseconds'] != records.single['milliseconds'] ||
            !['focus', 'busy', 'open'].contains(row['mode']) ||
            (row['amount'] != null && (row['amount'] as num) <= 0)) {
          throw const FormatException();
        }
      }
      for (final table in ['weekly_targets', 'weekly_reviews']) {
        for (final row in tables[table] as List) {
          final date = DateTime.tryParse(row['week_start'] as String);
          if (date == null ||
              _weekKey(date) != row['week_start'] ||
              date.year < 1900 ||
              date.year > 2100 ||
              (row['revision'] as int) < 1) {
            throw const FormatException();
          }
          if (table == 'weekly_targets') {
            _validateAmount((row['target'] as num).toDouble());
            if (row['metric'] != 'focus' &&
                row['metric'] != 'quantity' &&
                (row['target'] as num) !=
                    (row['target'] as num).roundToDouble()) {
              throw const FormatException();
            }
            if (!weeklyMetrics.containsKey(row['metric']) ||
                (row['target'] as num) <= 0 ||
                (row['target'] as num) > maxProgressAmount ||
                (row['metric'] != 'quantity' && row['task_id'] != 0) ||
                (row['metric'] == 'quantity' && (row['task_id'] as int) <= 0)) {
              throw const FormatException();
            }
          } else if (['wins', 'blockers', 'next_step']
              .any((key) => (row[key] as String).length > 2000)) {
            throw const FormatException();
          }
        }
      }
      for (final row in tables['progress_badges'] as List) {
        if (!progressBadges.any((b) => b.id == row['badge'])) {
          throw const FormatException();
        }
      }
      if (!userIds.contains(data['profileId']) ||
          !(tables['player_state'] as List)
              .any((r) => r['user_id'] == data['profileId'])) {
        throw const FormatException();
      }
      return BackupInfo(data);
    } catch (_) {
      throw DatabaseException(
          'This backup is damaged, incompatible, or contains unsupported data. Your progress was not changed.');
    }
  }

  Future<String> restoreBackup(String text) async {
    final info = await inspectBackup(text);
    final db = await database;
    final recovery = File(
        join(dirname(db.path), '${basename(db.path)}.before-restore.json'));
    await db.transaction((txn) async {
      await _requireStoppedTimer(txn);
      // A durable recovery copy must succeed before any existing row is removed.
      final snapshot = await _snapshot(txn);
      final temporary = File('${recovery.path}.tmp');
      await temporary.writeAsString(snapshot, flush: true);
      // Write destination before deleting the temporary copy; failure rolls back.
      await recovery.writeAsString(await temporary.readAsString(), flush: true);
      await temporary.delete();
      for (final table in _backupTables.reversed) {
        await txn.delete(table);
      }
      final tables = info.payload['tables'] as Map<String, dynamic>;
      final batch = txn.batch();
      for (final table in _backupTables) {
        for (final row in tables[table] as List) {
          batch.insert(table, Map<String, Object?>.from(row as Map));
        }
      }
      await batch.commit(noResult: true);
      if ((await txn.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) {
        throw DatabaseException(
            'Backup relationships are invalid. Your progress was not changed.');
      }
      // Deleted quests deliberately retain rewards and completion history.
      // AUTOINCREMENT sees only inserted tasks, so reserve archived IDs too.
      final historicalId =
          (await txn.rawQuery('''SELECT MAX(task_id) AS highest FROM (
        SELECT id AS task_id FROM tasks UNION ALL SELECT task_id FROM task_rewards
        UNION ALL SELECT task_id FROM daily_entries UNION ALL SELECT task_id FROM quest_completions
        UNION ALL SELECT task_id FROM reminder_notices UNION ALL SELECT task_id FROM progress_entries UNION ALL SELECT task_id FROM progress_rewards UNION ALL SELECT task_id FROM quest_events UNION ALL SELECT task_id FROM timer_quest_links UNION ALL SELECT task_id FROM timer_contributions UNION ALL SELECT task_id FROM weekly_targets)'''))
                  .single['highest'] as int? ??
              0;
      await txn.rawInsert('''INSERT INTO sqlite_sequence(name, seq)
        SELECT 'tasks', ? WHERE NOT EXISTS (SELECT 1 FROM sqlite_sequence WHERE name = 'tasks')''',
          [historicalId]);
      await txn.rawUpdate(
          "UPDATE sqlite_sequence SET seq = MAX(seq, ?) WHERE name = 'tasks'",
          [historicalId]);
      await txn.insert(
          'app_metadata',
          {
            'key': 'restored_profile_id',
            'value': '${info.profileId}',
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    });
    setCurrentUserId(info.profileId);
    return recovery.path;
  }

  Future<String?> recoveryBackup() async {
    final path = (await database).path;
    final file =
        File(join(dirname(path), '${basename(path)}.before-restore.json'));
    return await file.exists() ? file.readAsString() : null;
  }
}
