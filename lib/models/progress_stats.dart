import 'task.dart';

enum StatsPeriod { day, week, month }

DateTime calendarDate(DateTime value) {
  final d = value.toLocal();
  return DateTime(d.year, d.month, d.day);
}

class StatsRange {
  final DateTime start;
  final DateTime end; // Exclusive local calendar boundary.
  const StatsRange(this.start, this.end);
  factory StatsRange.forDate(DateTime date, StatsPeriod period) {
    final d = calendarDate(date);
    switch (period) {
      case StatsPeriod.day:
        return StatsRange(d, DateTime(d.year, d.month, d.day + 1));
      case StatsPeriod.week:
        final monday = DateTime(d.year, d.month, d.day - d.weekday + 1);
        return StatsRange(
            monday, DateTime(monday.year, monday.month, monday.day + 7));
      case StatsPeriod.month:
        return StatsRange(
            DateTime(d.year, d.month), DateTime(d.year, d.month + 1));
    }
  }
  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);
  List<DateTime> get days {
    final result = <DateTime>[];
    for (var d = start;
        d.isBefore(end);
        d = DateTime(d.year, d.month, d.day + 1)) {
      result.add(d);
    }
    return result;
  }
}

class DailyStats {
  final DateTime day;
  final int scheduled, completed, missed;
  const DailyStats(
      {required this.day,
      this.scheduled = 0,
      this.completed = 0,
      this.missed = 0});
  factory DailyStats.fromRow(Map<String, Object?> r) => DailyStats(
        day: DateTime.parse(r['day'] as String),
        scheduled: (r['scheduled'] as num).toInt(),
        completed: (r['completed'] as num).toInt(),
        missed: (r['missed'] as num).toInt(),
      );
  int get pending => (scheduled - completed - missed).clamp(0, scheduled);
  double? get score => scheduled == 0 ? null : 100 * completed / scheduled;
}

class ProgressStats {
  final int xp, streak;
  final int? overdueCount;
  final List<QuestCompletion> completions;
  final DateTime asOf;
  final List<DailyStats> daily;
  final List<Task> tasks;
  ProgressStats(
      {required this.asOf,
      required this.daily,
      required this.tasks,
      this.xp = 0,
      this.streak = 0,
      this.completions = const [],
      this.overdueCount});
  StatsSummary summarize(StatsRange range) {
    final today = calendarDate(asOf);
    final days = range.days
        .map((d) => daily.firstWhere(
              (r) => calendarDate(r.day) == d,
              orElse: () => DailyStats(day: d),
            ))
        .toList();
    final recorded = days.where((d) => !d.day.isAfter(today));
    final scheduled = recorded.fold(0, (sum, d) => sum + d.scheduled);
    final completed = recorded.fold(0, (sum, d) => sum + d.completed);
    final missed = recorded.fold(0, (sum, d) => sum + d.missed);
    final completedTasks = completions.where((t) =>
        range.contains(t.completedAt.toLocal()) &&
        !t.completedAt.isAfter(asOf));
    return StatsSummary(
      days: days,
      scheduled: scheduled,
      completed: completed,
      missed: missed,
      mainCompleted:
          completedTasks.where((t) => t.questType == QuestType.main).length,
      sideCompleted:
          completedTasks.where((t) => t.questType == QuestType.side).length,
      overdue: overdueCount ??
          tasks
              .where((t) =>
                  t.questType != QuestType.daily &&
                  t.status == TaskStatus.pending &&
                  t.dueDate != null &&
                  t.dueDate!.isBefore(asOf))
              .length,
      inProgress: range.contains(today),
    );
  }
}

class QuestCompletion {
  final QuestType questType;
  final DateTime completedAt;
  const QuestCompletion(this.questType, this.completedAt);
}

class StatsSummary {
  final List<DailyStats> days;
  final int scheduled, completed, missed, mainCompleted, sideCompleted, overdue;
  final bool inProgress;
  const StatsSummary(
      {required this.days,
      required this.scheduled,
      required this.completed,
      required this.missed,
      required this.mainCompleted,
      required this.sideCompleted,
      required this.overdue,
      required this.inProgress});
  // Weighted by actual scheduled quests, never an average of day percentages.
  double? get score => scheduled == 0 ? null : 100 * completed / scheduled;
  int get pending => (scheduled - completed - missed).clamp(0, scheduled);
}
