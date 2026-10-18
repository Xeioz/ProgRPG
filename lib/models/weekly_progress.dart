class ProgressBadge {
  final String id, title, description;
  const ProgressBadge(this.id, this.title, this.description);
}

const progressBadges = [
  ProgressBadge('first_step', 'First Step',
      'Record your first positive quantity contribution.'),
  ProgressBadge(
      'project_finisher', 'Project Finisher', 'Complete a Main quest.'),
  ProgressBadge(
      'focus_hour', 'Focus Apprentice', 'Record 60 active Focus minutes.'),
  ProgressBadge('seven_days', 'Consistent Adventurer',
      'Complete Daily quests on 7 different dates.'),
];

class WeeklyProgress {
  final DateTime start, asOf;
  final Map<String, double> totals, previous;
  final List<Map<String, Object?>> targets, quantities;
  final Map<String, Object?>? review;
  final Set<String> badges;
  const WeeklyProgress(
      {required this.start,
      required this.asOf,
      required this.totals,
      required this.previous,
      required this.targets,
      required this.quantities,
      required this.review,
      required this.badges});
}

const weeklyMetrics = {
  'focus': 'Focus minutes',
  'daily': 'Daily completions',
  'projects': 'Main & Side completions',
  'milestones': 'Milestones completed',
  'quantity': 'Quest quantity'
};
