enum QuestType { daily, main, side }

enum TaskPriority { low, medium, high }

enum TaskStatus { pending, completed }

enum TaskUrgency { overdue, dueSoon, dueToday, upcoming, none }

const _unchanged = Object();

class Task {
  final QuestType questType;
  final String? occurrenceDay;
  final DateTime? reminderAt;
  final int id;
  final int goalId;
  final int userId;
  final String title;
  final String? description;
  final TaskPriority priority;
  final DateTime? dueDate;
  final TaskStatus status;
  final DateTime? completedAt;
  final bool reminderSent;
  final String? goalTitle;

  Task({
    this.questType = QuestType.main,
    this.occurrenceDay,
    this.reminderAt,
    required this.id,
    required this.goalId,
    required this.userId,
    required this.title,
    this.description,
    this.priority = TaskPriority.medium,
    this.dueDate,
    this.status = TaskStatus.pending,
    this.completedAt,
    this.reminderSent = false,
    this.goalTitle,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    String? goalTitle;
    if (json['goal'] is Map<String, dynamic>) {
      goalTitle = json['goal']['title'];
    }

    return Task(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      goalId: json['goal_id'] is int
          ? json['goal_id']
          : int.parse(json['goal_id'].toString()),
      userId: json['user_id'] is int
          ? json['user_id']
          : int.parse(json['user_id'].toString()),
      questType: QuestType.values.firstWhere(
          (t) => t.name == json['quest_type'],
          orElse: () => QuestType.main),
      occurrenceDay: json['occurrence_day'],
      reminderAt: DateTime.tryParse(json['reminder_at']?.toString() ?? ''),
      title: json['title'] ?? '',
      description: json['description'],
      priority: _priorityFromString(json['priority']),
      dueDate:
          json['due_date'] != null ? DateTime.tryParse(json['due_date']) : null,
      status: json['status'] == 'completed'
          ? TaskStatus.completed
          : TaskStatus.pending,
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'])
          : null,
      reminderSent: json['reminder_sent'] == true || json['reminder_sent'] == 1,
      goalTitle: goalTitle,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quest_type': questType.name,
      'goal_id': goalId,
      'title': title,
      'description': description,
      'priority': priority.name,
      'due_date': dueDate?.toIso8601String(),
    };
  }

  static TaskPriority _priorityFromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'low':
        return TaskPriority.low;
      case 'high':
        return TaskPriority.high;
      default:
        return TaskPriority.medium;
    }
  }

  /// Urgency badge logic — ported from proven web prototype thresholds
  TaskUrgency get urgency {
    if (dueDate == null || status == TaskStatus.completed) {
      return TaskUrgency.none;
    }

    final now = DateTime.now();

    if (dueDate!.isBefore(now)) {
      return TaskUrgency.overdue;
    }

    if (dueDate!.difference(now).inMinutes <= 60) {
      return TaskUrgency.dueSoon;
    }

    final isToday = dueDate!.year == now.year &&
        dueDate!.month == now.month &&
        dueDate!.day == now.day;

    if (isToday) {
      return TaskUrgency.dueToday;
    }

    return TaskUrgency.upcoming;
  }

  Task copyWith({
    QuestType? questType,
    int? goalId,
    String? title,
    Object? description = _unchanged,
    TaskPriority? priority,
    Object? dueDate = _unchanged,
    TaskStatus? status,
    Object? completedAt = _unchanged,
    bool? reminderSent,
    String? goalTitle,
  }) {
    return Task(
      questType: questType ?? this.questType,
      occurrenceDay: occurrenceDay,
      reminderAt: reminderAt,
      id: id,
      goalId: goalId ?? this.goalId,
      userId: userId,
      title: title ?? this.title,
      description: identical(description, _unchanged)
          ? this.description
          : description as String?,
      priority: priority ?? this.priority,
      dueDate:
          identical(dueDate, _unchanged) ? this.dueDate : dueDate as DateTime?,
      status: status ?? this.status,
      completedAt: identical(completedAt, _unchanged)
          ? this.completedAt
          : completedAt as DateTime?,
      reminderSent: reminderSent ?? this.reminderSent,
      goalTitle: goalTitle ?? this.goalTitle,
    );
  }
}
