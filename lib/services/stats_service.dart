import '../models/progress_stats.dart';
import '../models/task.dart';
import 'database_service.dart';

class StatsService {
  final DatabaseService db;
  StatsService(this.db);
  Future<ProgressStats> load() async {
    final rows = await db.dailyStats();
    final tasks = await db.getTasks();
    final player = await db.getPlayerState();
    final completions = await db.questCompletions();
    return ProgressStats(
        asOf: db.clock(),
        daily: rows.map(DailyStats.fromRow).toList(),
        tasks: tasks,
        xp: player['xp'] as int,
        streak: await db.activityStreak(now: db.clock()),
        completions: completions
            .map((r) => QuestCompletion(
                r['quest_type'] == 'side' ? QuestType.side : QuestType.main,
                DateTime.parse(r['completed_at'] as String)))
            .toList());
  }
}
