import 'package:flutter/material.dart';

import '../models/task.dart';
import 'gamification_provider.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class TaskProvider extends ChangeNotifier {
  final DatabaseService _dbService;

  List<Task> _tasks = [];
  bool _isLoading = false;
  String? _errorMessage;

  final GamificationProvider _gamification;
  final Future<void> Function(Task) _scheduleReminder;
  final Future<void> Function(int) _cancelReminder;
  final Future<void> Function(Task) _notifyTaskCreated;
  final Future<void> Function(Task) _notifyDueSoon;
  final Set<int> _updatingTaskIds = {};
  int? _goalFilter;
  String? _statusFilter;

  TaskProvider(
    this._dbService,
    this._gamification, {
    Future<void> Function(Task)? scheduleReminder,
    Future<void> Function(int)? cancelReminder,
    Future<void> Function(Task)? notifyTaskCreated,
    Future<void> Function(Task)? notifyDueSoon,
  })  : _scheduleReminder =
            scheduleReminder ?? NotificationService().scheduleTaskReminder,
        _cancelReminder =
            cancelReminder ?? NotificationService().cancelReminder,
        _notifyTaskCreated =
            notifyTaskCreated ?? NotificationService().showTaskCreated,
        _notifyDueSoon = notifyDueSoon ?? NotificationService().showDueSoon;

  List<Task> get tasks => _tasks;
  List<Task> get pendingTasks =>
      _tasks.where((t) => t.status == TaskStatus.pending).toList();
  List<Task> get completedTasks =>
      _tasks.where((t) => t.status == TaskStatus.completed).toList();
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchTasks({int? goalId, String? status}) async {
    _goalFilter = goalId;
    _statusFilter = status;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _tasks = await _dbService.getTasks(goalId: goalId, status: status);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshCurrentTasks() =>
      fetchTasks(goalId: _goalFilter, status: _statusFilter);

  Future<bool> createTask({
    required int goalId,
    required String title,
    String? description,
    QuestType questType = QuestType.main,
    TaskPriority priority = TaskPriority.medium,
    DateTime? dueDate,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final taskToCreate = Task(
        questType: questType,
        id: 0,
        goalId: goalId,
        userId: _dbService.currentUserId,
        title: title,
        description: description,
        priority: priority,
        dueDate: dueDate,
      );

      final created = await _dbService.createTask(taskToCreate);
      _tasks.insert(0, created);

      // Schedule reminder if due date is set
      await _updateReminder(created, allowImmediate: true);
      try {
        await _notifyTaskCreated(created);
      } catch (_) {
        _errorMessage = 'Task saved. Its notification could not be shown.';
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTask(Task task) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final previous =
          (await _dbService.getTasks()).firstWhere((t) => t.id == task.id);
      final updated = await _dbService.updateTask(task.id, task);
      final index = _tasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _tasks[index] = updated;
      }

      await _updateReminder(updated,
          allowImmediate: previous.reminderAt != updated.reminderAt);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTask(int id) async {
    try {
      await _dbService.deleteTask(id);
      _tasks.removeWhere((t) => t.id == id);
      await _updateReminder(null, deletedId: id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> _updateReminder(Task? task,
      {int? deletedId, bool allowImmediate = false}) async {
    try {
      if (task == null ||
          task.status == TaskStatus.completed ||
          task.questType == QuestType.daily ||
          task.dueDate == null ||
          !task.dueDate!.isAfter(_dbService.clock())) {
        await _cancelReminder(task?.id ?? deletedId!);
      }
      if (task != null &&
          task.questType != QuestType.daily &&
          task.status == TaskStatus.pending &&
          task.dueDate != null) {
        if (allowImmediate &&
            task.dueDate!.isAfter(_dbService.clock()) &&
            task.reminderAt != null &&
            !task.reminderAt!.isAfter(_dbService.clock())) {
          await _cancelReminder(task.id);
          await _notifyDueSoon(task);
        } else {
          await _scheduleReminder(task);
        }
      }
    } catch (_) {
      _errorMessage = 'Task saved. Its reminder could not be updated.';
    }
  }

  Future<bool> toggleTaskStatus(Task task) async {
    if (!_updatingTaskIds.add(task.id)) return false;
    _errorMessage = null;
    try {
      await _gamification.ready;
      // Read persisted state so an old screen cannot award the same completion twice.
      final storedTasks = await _dbService.getTasks();
      final current = storedTasks.firstWhere((item) => item.id == task.id);
      if (current.status != task.status ||
          current.occurrenceDay != task.occurrenceDay) {
        _errorMessage = "This quest changed. Refresh and try again.";
        notifyListeners();
        return false;
      }

      final reopening = current.status == TaskStatus.completed;
      final updated = await _dbService.setTaskCompletion(current.id, !reopening,
          expectedDay: current.occurrenceDay);

      final index = _tasks.indexWhere((item) => item.id == updated.id);
      if (index != -1) _tasks[index] = updated;

      await _gamification.reload();

      await _updateReminder(updated);
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      return false;
    } finally {
      _updatingTaskIds.remove(task.id);
    }
  }
}
