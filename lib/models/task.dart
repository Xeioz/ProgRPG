enum QuestType { daily, main, side }

enum TrackingMethod { checkbox, quantity, milestones }

String formatQuantity(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');

enum TaskPriority { low, medium, high }

enum TaskStatus { pending, completed }

enum TaskUrgency { overdue, dueSoon, dueToday, upcoming, none }

const _unchanged = Object();

class Task {
  final DateTime? createdAt;
  final TrackingMethod tracking;
  final double target, quantity;
  final String unit;
  bool get isMilestone => tracking == TrackingMethod.milestones;
  bool get hasProgressTracking => tracking != TrackingMethod.checkbox;
  static double? timeUnitMilliseconds(String unit) =>
      switch (unit.trim().toLowerCase()) {
        'minute' || 'minutes' || 'min' || 'mins' => 60000,
        'hour' || 'hours' || 'hr' || 'hrs' => 3600000,
        _ => null,
      };
  bool get isTimerDriven => isQuantity && timeUnitMilliseconds(unit) != null;
  bool get isQuantity => tracking == TrackingMethod.quantity;
  String get progressLabel => isMilestone
      ? (target == 0
          ? 'No milestones yet'
          : '${quantity.toInt()} of ${target.toInt()} milestones completed')
      : '${formatQuantity(quantity)} / ${formatQuantity(target)} $unit';
  double get fraction => target <= 0 ? 0 : (quantity / target).clamp(0, 1);
  final QuestType questType;
  final String? occurrenceDay;
  final DateTime? reminderAt;
  final int? dailyReminderMinute;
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
    this.createdAt,
    this.tracking = TrackingMethod.checkbox,
    this.target = 1,
    this.quantity = 0,
    this.unit = '',
    this.questType = QuestType.main,
    this.occurrenceDay,
    this.reminderAt,
    this.dailyReminderMinute,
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
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      tracking: TrackingMethod.values.firstWhere(
          (t) => t.name == json['tracking'],
          orElse: () => TrackingMethod.checkbox),
      target: (json['target'] as num?)?.toDouble() ?? 1,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      unit: json['unit'] as String? ?? '',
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
      dailyReminderMinute: json['daily_reminder_minute'] as int?,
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
      'tracking': tracking.name,
      'target': target,
      'unit': unit,
      'quest_type': questType.name,
      'daily_reminder_minute': dailyReminderMinute,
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
    TrackingMethod? tracking,
    double? target,
    double? quantity,
    String? unit,
    QuestType? questType,
    int? goalId,
    String? title,
    Object? description = _unchanged,
    TaskPriority? priority,
    Object? dueDate = _unchanged,
    Object? dailyReminderMinute = _unchanged,
    TaskStatus? status,
    Object? completedAt = _unchanged,
    bool? reminderSent,
    String? goalTitle,
  }) {
    return Task(
      createdAt: createdAt,
      tracking: tracking ?? this.tracking,
      target: target ?? this.target,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      questType: questType ?? this.questType,
      occurrenceDay: occurrenceDay,
      reminderAt: reminderAt,
      dailyReminderMinute: identical(dailyReminderMinute, _unchanged)
          ? this.dailyReminderMinute
          : dailyReminderMinute as int?,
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

/// A linked countdown uses the outstanding target, in blocks of at most 3h.
/// Null denotes a quest with no time unit, zero denotes a completed target.
Duration? linkedQuestDuration(Task task) {
  if (!task.isTimerDriven) return null;
  final remaining =
      (task.target - task.quantity) * Task.timeUnitMilliseconds(task.unit)!;
  return Duration(milliseconds: remaining.ceil().clamp(0, 10800000));
}
