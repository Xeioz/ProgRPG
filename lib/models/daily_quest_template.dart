import 'task.dart';

class DailyQuestTemplate {
  final String name, title, unit, description;
  final double target;
  final TrackingMethod tracking;
  const DailyQuestTemplate(
      this.name, this.title, this.unit, this.target, this.description,
      {this.tracking = TrackingMethod.quantity});
}

const dailyQuestTemplates = [
  DailyQuestTemplate(
      'Read', 'Read a little', 'pages', 10, 'Make time for a book.'),
  DailyQuestTemplate('Study', 'Study session', 'minutes', 25,
      'Use a linked timer while you study.'),
  DailyQuestTemplate('Exercise', 'Move your body', 'minutes', 20,
      'Choose an activity and target that suit you.'),
  DailyQuestTemplate('Practice', 'Practice a skill', 'minutes', 15,
      'Small practice sessions add up.'),
  DailyQuestTemplate('Hydration', 'Drink water', 'glasses', 6,
      'Customize the amount and unit for your routine.'),
  DailyQuestTemplate(
      'Routine', 'Personal routine', '', 1, 'Name one small daily action.',
      tracking: TrackingMethod.checkbox),
];
