import '../models/progress_stats.dart';
import '../models/task.dart';
import 'database_service.dart';

class StatsService {
  final DatabaseService db;
  StatsService(this.db);
  Future<ProgressStats> load({StatsRange? range}) async {
    final rows = await db.dailyStats(
        start: range == null ? null : localDay(range.start),
        end: range == null ? null : localDay(range.end));
    final overdue = await (await db.database).rawQuery(
        "SELECT COUNT(*) AS total FROM tasks WHERE user_id = ? AND quest_type != 'daily' AND status = 'pending' AND due_date < ?",
        [db.currentUserId, db.clock().toIso8601String()]);
    final player = await db.getPlayerState();
    final completions =
        await db.questCompletions(start: range?.start, end: range?.end);
    return ProgressStats(
        asOf: db.clock(),
        daily: rows.map(DailyStats.fromRow).toList(),
        tasks: const [],
        overdueCount: overdue.single['total'] as int,
        xp: player['xp'] as int,
        streak: await db.activityStreak(now: db.clock()),
        completions: completions
            .map((r) => QuestCompletion(
                r['quest_type'] == 'side' ? QuestType.side : QuestType.main,
                DateTime.parse(r['completed_at'] as String)))
            .toList());
  }
}
