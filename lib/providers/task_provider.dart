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
  String? _fetchError;

  final GamificationProvider _gamification;
  final Future<void> Function(Task) _scheduleReminder;
  final Future<void> Function(int) _cancelReminder;
  final Future<void> Function(Task) _notifyTaskCreated;
  final Future<void> Function(Task) _notifyDueSoon;
  final Set<int> _updatingTaskIds = {};
  int _request = 0;
  bool _disposed = false, _creating = false;
  bool get isMutating => _creating || _updatingTaskIds.isNotEmpty;
  bool isUpdating(int id) => _updatingTaskIds.contains(id);
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _invalidateReads() {
    _request++;
    _isLoading = false;
  }

  @override
  void dispose() {
    _disposed = true;
    _request++;
    super.dispose();
  }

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

  List<Task> get tasks => List.unmodifiable(_tasks);
  List<Task> get pendingTasks =>
      _tasks.where((t) => t.status == TaskStatus.pending).toList();
  List<Task> get completedTasks =>
      _tasks.where((t) => t.status == TaskStatus.completed).toList();
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage ?? _fetchError;

  Future<void> fetchTasks() async {
    final request = ++_request;
    _fetchError = null;
    _isLoading = true;
    _notify();
    try {
      final result = await _dbService.getTasks();
      if (_disposed || request != _request) return;
      _tasks = result;
    } catch (_) {
      if (_disposed || request != _request) return;
      _fetchError = 'Could not refresh quests. Pull to refresh and try again.';
    } finally {
      if (!_disposed && request == _request) {
        _isLoading = false;
        _notify();
      }
    }
  }

  Future<void> refreshCurrentTasks() => fetchTasks();

  Future<bool> createTask({
    required int goalId,
    required String title,
    String? description,
    QuestType questType = QuestType.main,
    TaskPriority priority = TaskPriority.medium,
    DateTime? dueDate,
    int? dailyReminderMinute,
    TrackingMethod tracking = TrackingMethod.checkbox,
    double target = 1,
    String unit = '',
  }) async {
    if (_creating) return false;
    _creating = true;
    _invalidateReads();
    _errorMessage = null;
    _notify();

    try {
      final taskToCreate = Task(
        tracking: tracking,
        target: target,
        unit: unit,
        questType: questType,
        id: 0,
        goalId: goalId,
        userId: _dbService.currentUserId,
        title: title,
        description: description,
        priority: priority,
        dueDate: dueDate,
        dailyReminderMinute: dailyReminderMinute,
      );

      final created = await _dbService.createTask(taskToCreate);
      _invalidateReads();
      _tasks.insert(0, created);

      // Schedule reminder if due date is set
      await _updateReminder(created, allowImmediate: true);
      try {
        if (created.questType != QuestType.daily) {
          await _notifyTaskCreated(created);
        }
      } catch (_) {
        _errorMessage = 'Task saved. Its notification could not be shown.';
      }

      _isLoading = false;
      _notify();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      _notify();
      return false;
    } finally {
      _creating = false;
      _invalidateReads();
      _notify();
    }
  }

  Future<bool> updateTask(Task task) async {
    if (!_updatingTaskIds.add(task.id)) return false;
    _invalidateReads();
    _errorMessage = null;
    _notify();

    try {
      final previous = await _dbService.getTask(task.id);
      if (previous == null) {
        throw DatabaseException('This quest no longer exists.');
      }
      final updated = await _dbService.updateTask(task.id, task);
      _invalidateReads();
      final index = _tasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _tasks[index] = updated;
      }

      await _updateReminder(updated,
          allowImmediate: previous.reminderAt != updated.reminderAt);
      await _gamification.reloadWithCelebration();

      _isLoading = false;
      _notify();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      _notify();
      return false;
    } finally {
      _updatingTaskIds.remove(task.id);
      _invalidateReads();
      _notify();
    }
  }

  Future<bool> deleteTask(int id) async {
    if (!_updatingTaskIds.add(id)) return false;
    _invalidateReads();
    _errorMessage = null;
    _notify();
    try {
      await _dbService.deleteTask(id);
      _invalidateReads();
      _tasks.removeWhere((t) => t.id == id);
      await _updateReminder(null, deletedId: id);
      if (_errorMessage != null) {
        _errorMessage =
            'Quest deleted. Its phone reminder could not be cancelled. '
            'Check Android notification settings.';
      }
      _notify();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _notify();
      return false;
    } finally {
      _updatingTaskIds.remove(id);
      _invalidateReads();
      _notify();
    }
  }

  Future<void> _updateReminder(Task? task,
      {int? deletedId, bool allowImmediate = false}) async {
    try {
      if (task?.questType == QuestType.daily) {
        if (task!.dailyReminderMinute == null) {
          await _cancelReminder(task.id);
        } else {
          await _scheduleReminder(task);
        }
        return;
      }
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

  Future<int?> saveProgress(Task task,
      {required double amount,
      required DateTime date,
      required String requestKey,
      String note = '',
      int? entryId,
      int? expectedRevision}) async {
    if (!_updatingTaskIds.add(task.id)) return null;
    _invalidateReads();
    _errorMessage = null;
    _notify();
    try {
      final id = await _dbService.saveProgress(
          taskId: task.id,
          amount: amount,
          date: date,
          requestKey: requestKey,
          note: note,
          entryId: entryId,
          expectedDay: task.occurrenceDay,
          expectedRevision: expectedRevision);
      await _publishProgress(task.id);
      return id;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _updatingTaskIds.remove(task.id);
      _notify();
    }
  }

  Future<bool> deleteProgress(Task task, int id) async {
    if (!_updatingTaskIds.add(task.id)) return false;
    _invalidateReads();
    _errorMessage = null;
    _notify();
    try {
      await _dbService.deleteProgress(task.id, id);
      await _publishProgress(task.id);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _updatingTaskIds.remove(task.id);
      _notify();
    }
  }

  Future<void> refreshTrackedTask(int id) async {
    await _publishProgress(id);
    _notify();
  }

  Future<void> refreshLinkedTask(int id) async {
    await _publishProgress(id, celebrate: false);
    _notify();
  }

  Future<void> _publishProgress(int id, {bool celebrate = true}) async {
    final updated = await _dbService.getTask(id);
    if (updated != null) {
      final index = _tasks.indexWhere((t) => t.id == id);
      if (index >= 0) _tasks[index] = updated;
      await _updateReminder(updated);
    }
    if (celebrate) {
      await _gamification.reloadWithCelebration();
    } else {
      await _gamification.reload();
    }
  }

  Future<bool> toggleTaskStatus(Task task) async {
    if (!_updatingTaskIds.add(task.id)) return false;
    _invalidateReads();
    _notify();
    _errorMessage = null;
    try {
      await _gamification.ready;
      // Read persisted state so an old screen cannot award the same completion twice.
      final current = await _dbService.getTask(task.id);
      if (current == null) {
        throw DatabaseException('This quest no longer exists.');
      }
      if (current.status != task.status ||
          current.occurrenceDay != task.occurrenceDay) {
        _errorMessage = "This quest changed. Refresh and try again.";
        _notify();
        return false;
      }

      final reopening = current.status == TaskStatus.completed;
      final updated = await _dbService.setTaskCompletion(current.id, !reopening,
          expectedDay: current.occurrenceDay);

      _invalidateReads();
      final index = _tasks.indexWhere((item) => item.id == updated.id);
      if (index != -1) _tasks[index] = updated;

      await _gamification.reloadWithCelebration();

      await _updateReminder(updated);
      _notify();
      return true;
    } catch (error) {
      _errorMessage = error.toString();
      _notify();
      return false;
    } finally {
      _updatingTaskIds.remove(task.id);
      _invalidateReads();
      _notify();
    }
  }
}
