import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import '../models/priority_quest.dart';

class DashboardProvider extends ChangeNotifier {
  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  final DatabaseService _dbService;

  int unreadReminders = 0;
  PriorityQuest? priority;
  int _activeGoalsCount = 0;
  int _pendingTasksCount = 0;
  int _completedTasksCount = 0;
  double _overallProgressPercentage = 0.0;
  List<dynamic> _goals = [];
  List<Task> _upcomingTasks = [];
  bool _isLoading = false;
  String? _errorMessage;

  DashboardProvider(this._dbService);

  int get activeGoalsCount => _activeGoalsCount;
  int get pendingTasksCount => _pendingTasksCount;
  int get completedTasksCount => _completedTasksCount;
  double get overallProgressPercentage => _overallProgressPercentage;
  List<dynamic> get goals => _goals;
  List<Task> get upcomingTasks => _upcomingTasks;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchDashboard({bool quietly = false}) async {
    _isLoading = !quietly;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _dbService.getDashboard();
      priority = data['priority_quest'] as PriorityQuest?;
      unreadReminders = data['unread_reminders'] ?? 0;
      _activeGoalsCount = data['active_goals_count'] ?? 0;
      _pendingTasksCount = data['pending_tasks_count'] ?? 0;
      _completedTasksCount = data['completed_tasks_count'] ?? 0;
      _overallProgressPercentage = (data['overall_progress_percentage'] != null)
          ? double.tryParse(data['overall_progress_percentage'].toString()) ??
              0.0
          : 0.0;
      _goals = data['goals'] ?? [];

      final List rawUpcoming = data['upcoming_tasks'] ?? [];
      _upcomingTasks = rawUpcoming.map((item) {
        return Task(
          tracking: TrackingMethod.values.firstWhere(
              (t) => t.name == item['tracking'],
              orElse: () => TrackingMethod.checkbox),
          target: (item['target'] as num?)?.toDouble() ?? 1,
          quantity: (item['quantity'] as num?)?.toDouble() ?? 0,
          unit: item['unit'] as String? ?? '',
          createdAt: DateTime.tryParse(item['created_at']?.toString() ?? ''),
          questType: QuestType.values.firstWhere(
              (t) => t.name == item['quest_type'],
              orElse: () => QuestType.main),
          occurrenceDay: item['occurrence_day'],
          dailyReminderMinute: item['daily_reminder_minute'] as int?,
          completedAt:
              DateTime.tryParse(item['completed_at']?.toString() ?? ''),
          status: item['status'] == 'completed'
              ? TaskStatus.completed
              : TaskStatus.pending,
          description: item['description'],
          id: item['id'],
          goalId: item['goal_id'] ?? 0,
          userId: _dbService.currentUserId,
          title: item['title'] ?? '',
          priority: item['priority'] == 'high'
              ? TaskPriority.high
              : (item['priority'] == 'low'
                  ? TaskPriority.low
                  : TaskPriority.medium),
          dueDate: item['due_date'] != null
              ? DateTime.tryParse(item['due_date'])
              : null,
          goalTitle: item['goal']?['title'],
        );
      }).toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }
}
