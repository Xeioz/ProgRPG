class Goal {
  final int id;
  final int userId;
  final String title;
  final String? description;
  final DateTime? targetDate;
  final String status; // 'active' | 'completed' | 'archived'
  final double progressPercentage;
  final int completedTasks;
  final int totalTasks;

  Goal({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.targetDate,
    required this.status,
    this.progressPercentage = 0.0,
    this.completedTasks = 0,
    this.totalTasks = 0,
  });

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      userId: json['user_id'] is int
          ? json['user_id']
          : int.parse(json['user_id'].toString()),
      title: json['title'] ?? '',
      description: json['description'],
      targetDate: json['target_date'] != null
          ? DateTime.tryParse(json['target_date'])
          : null,
      status: json['status'] ?? 'active',
      progressPercentage: json['progress_percentage'] != null
          ? double.tryParse(json['progress_percentage'].toString()) ?? 0.0
          : 0.0,
      completedTasks: json['completed_tasks'] ?? 0,
      totalTasks: json['total_tasks'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'target_date': targetDate?.toIso8601String().split('T').first,
      'status': status,
    };
  }

  Goal copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? targetDate,
    String? status,
    double? progressPercentage,
    int? completedTasks,
    int? totalTasks,
  }) {
    return Goal(
      id: id ?? this.id,
      userId: userId,
      title: title ?? this.title,
      description: description ?? this.description,
      targetDate: targetDate ?? this.targetDate,
      status: status ?? this.status,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      completedTasks: completedTasks ?? this.completedTasks,
      totalTasks: totalTasks ?? this.totalTasks,
    );
  }
}
