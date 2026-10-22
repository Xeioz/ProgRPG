import 'task.dart';

class PriorityQuest {
  final Task task;
  final int? milestoneId;
  final String? milestoneTitle;
  const PriorityQuest(this.task, {this.milestoneId, this.milestoneTitle});
}
