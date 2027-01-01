import '../models/task.dart';

/// Curated RPG-flavored quest suggestion that Pip can recommend for Daily,
/// Side, or Main quests — either from the floating Pip companion or directly
/// inside Create Quest.
class PipQuestSuggestion {
  final QuestType type;
  final String title;
  final String description;
  final TrackingMethod tracking;
  final double target;
  final String unit;
  final TaskPriority priority;
  final String pipLine;

  const PipQuestSuggestion({
    required this.type,
    required this.title,
    required this.description,
    required this.tracking,
    this.target = 1,
    this.unit = '',
    this.priority = TaskPriority.medium,
    required this.pipLine,
  });
}

/// Short, clear coaching tip Pip shows for each quest type in Create Quest.
String pipTypeCoachingTip(QuestType type) => switch (type) {
      QuestType.daily =>
        'Daily quests reset every morning and guard your streak. Keep them small enough to clear even on busy days!',
      QuestType.side =>
        'Side quests are standalone one-time wins — errands, quick skills, or cleanup tasks you can finish in one sitting.',
      QuestType.main =>
        'Main quests are big story goals. Break them into Milestones and pin one as your Priority Quest!',
    };

const pipSuggestionsByType = <QuestType, List<PipQuestSuggestion>>{
  QuestType.daily: [
    PipQuestSuggestion(
      type: QuestType.daily,
      title: '25-Min Deep Focus Sprint',
      description: 'One distraction-free focus block on your top priority.',
      tracking: TrackingMethod.quantity,
      target: 25,
      unit: 'minutes',
      priority: TaskPriority.medium,
      pipLine: 'Link this to the Focus Timer to damage the Weekly Boss live!',
    ),
    PipQuestSuggestion(
      type: QuestType.daily,
      title: 'Read 15 Pages',
      description: 'Steady daily reading without rushing.',
      tracking: TrackingMethod.quantity,
      target: 15,
      unit: 'pages',
      priority: TaskPriority.low,
      pipLine: 'A light daily page count builds unstoppable momentum.',
    ),
    PipQuestSuggestion(
      type: QuestType.daily,
      title: 'Hydrate & Stretch Reset',
      description: 'Drink a full glass of water and stretch for 5 minutes.',
      tracking: TrackingMethod.checkbox,
      priority: TaskPriority.low,
      pipLine: 'Easy wins keep your streak alive even on chaotic days!',
    ),
    PipQuestSuggestion(
      type: QuestType.daily,
      title: 'Evening 3-Win Journal',
      description: 'Note 3 wins from today and pick tomorrow’s first step.',
      tracking: TrackingMethod.checkbox,
      priority: TaskPriority.low,
      pipLine: 'Pair with a 9:00 PM Daily reminder to wind down smoothly.',
    ),
  ],
  QuestType.side: [
    PipQuestSuggestion(
      type: QuestType.side,
      title: 'Reset Desk & Workspace',
      description: 'Clear clutter, wipe surfaces, and prep your gear.',
      tracking: TrackingMethod.checkbox,
      priority: TaskPriority.low,
      pipLine: 'A clean guild table makes starting big quests way easier!',
    ),
    PipQuestSuggestion(
      type: QuestType.side,
      title: 'Clear Inbox & Messages',
      description: 'Reply to urgent notes and archive what is done.',
      tracking: TrackingMethod.checkbox,
      priority: TaskPriority.medium,
      pipLine: 'Knock out mental clutter in one quick Side Quest.',
    ),
    PipQuestSuggestion(
      type: QuestType.side,
      title: 'Study 1 Short Tutorial',
      description: 'Watch or read one lesson and jot down 3 key takeaways.',
      tracking: TrackingMethod.quantity,
      target: 30,
      unit: 'minutes',
      priority: TaskPriority.medium,
      pipLine: 'Timed Side Quests pair smoothly with Focus or Busy mode.',
    ),
    PipQuestSuggestion(
      type: QuestType.side,
      title: 'Plan Next Week’s Quests',
      description: 'Review upcoming dates on the Calendar and trim overload.',
      tracking: TrackingMethod.checkbox,
      priority: TaskPriority.low,
      pipLine: 'Great Sunday ritual to keep deadlines from sneaking up.',
    ),
  ],
  QuestType.main: [
    PipQuestSuggestion(
      type: QuestType.main,
      title: 'Ship Core Project Milestone',
      description: 'Break your flagship project into clear finishable stages.',
      tracking: TrackingMethod.milestones,
      priority: TaskPriority.high,
      pipLine: 'Main Quests with Milestones shine on the Priority Card!',
    ),
    PipQuestSuggestion(
      type: QuestType.main,
      title: 'Complete Study Module',
      description: 'Work through chapters, practice drills, and final review.',
      tracking: TrackingMethod.milestones,
      priority: TaskPriority.high,
      pipLine: 'Add a target deadline so it glows on your Quest Calendar.',
    ),
    PipQuestSuggestion(
      type: QuestType.main,
      title: 'Build Portfolio Showcase',
      description: 'Polish screenshots, write notes, and publish live.',
      tracking: TrackingMethod.milestones,
      priority: TaskPriority.high,
      pipLine: 'High-difficulty Main Quests earn royal relic frames & big XP!',
    ),
    PipQuestSuggestion(
      type: QuestType.main,
      title: 'Practice 12 Skill Drills',
      description: 'Track steady measurable reps toward mastery.',
      tracking: TrackingMethod.quantity,
      target: 12,
      unit: 'drills',
      priority: TaskPriority.medium,
      pipLine: 'Quantity tracking shows every rep pushing you closer to victory.',
    ),
  ],
};

/// Returns all suggestions ordered so the requested [preferredType] appears first.
List<PipQuestSuggestion> pipSuggestionsOrdered(QuestType preferredType) {
  final order = [
    preferredType,
    for (final t in QuestType.values)
      if (t != preferredType) t,
  ];
  return [
    for (final t in order) ...?pipSuggestionsByType[t],
  ];
}
