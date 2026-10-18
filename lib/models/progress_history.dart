class ProgressSnapshot {
  final int id;
  final int userId;
  final int goalId;
  final int completedTasks;
  final int totalTasks;
  final double progressPercentage;
  final DateTime recordedAt;
  final String? goalTitle;

  ProgressSnapshot({
    required this.id,
    required this.userId,
    required this.goalId,
    required this.completedTasks,
    required this.totalTasks,
    required this.progressPercentage,
    required this.recordedAt,
    this.goalTitle,
  });

  factory ProgressSnapshot.fromJson(Map<String, dynamic> json) {
    String? goalTitle;
    if (json['goal'] is Map<String, dynamic>) {
      goalTitle = json['goal']['title'];
    }

    return ProgressSnapshot(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      userId: json['user_id'] is int
          ? json['user_id']
          : int.parse(json['user_id'].toString()),
      goalId: json['goal_id'] is int
          ? json['goal_id']
          : int.parse(json['goal_id'].toString()),
      completedTasks: json['completed_tasks'] ?? 0,
      totalTasks: json['total_tasks'] ?? 0,
      progressPercentage: json['progress_percentage'] != null
          ? double.tryParse(json['progress_percentage'].toString()) ?? 0.0
          : 0.0,
      recordedAt: json['recorded_at'] != null
          ? DateTime.tryParse(json['recorded_at']) ?? DateTime.now()
          : DateTime.now(),
      goalTitle: goalTitle,
    );
  }
}
