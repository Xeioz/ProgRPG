import 'progress_stats.dart';

class TimerStats {
  final DateTime asOf;
  final List<Map<String, Object?>> times, sessions;
  const TimerStats(
      {required this.asOf, required this.times, required this.sessions});

  int time(String mode, StatsRange range) => times
      .where((r) =>
          r['mode'] == mode &&
          range.contains(DateTime.parse(r['day'] as String)) &&
          !DateTime.parse(r['day'] as String).isAfter(calendarDate(asOf)))
      .fold(0, (sum, r) => sum + (r['milliseconds'] as int));

  List<Map<String, Object?>> ended(StatsRange range) => sessions.where((r) {
        final end = r['ended_at'] == null
            ? null
            : DateTime.parse(r['ended_at'] as String).toLocal();
        return end != null && range.contains(end) && !end.isAfter(asOf);
      }).toList();
  int paid(String currency, StatsRange range) =>
      ended(range).fold(0, (sum, r) => sum + (r[currency] as int));
}
