import 'package:flutter/material.dart';

import '../models/goal.dart';
import '../services/notification_service.dart';
import '../models/progress_history.dart';
import '../services/database_service.dart';

class GoalProvider extends ChangeNotifier {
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

  List<Goal> _goals = [];
  Goal? _currentGoal;
  List<ProgressSnapshot> _currentGoalHistory = [];
  bool _isLoading = false;
  String? _errorMessage;

  GoalProvider(this._dbService);

  List<Goal> get goals => _goals;
  List<Goal> get activeGoals =>
      _goals.where((g) => g.status == 'active').toList();
  List<Goal> get completedGoals =>
      _goals.where((g) => g.status == 'completed').toList();
  Goal? get currentGoal => _currentGoal;
  List<ProgressSnapshot> get currentGoalHistory => _currentGoalHistory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchGoals() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _goals = await _dbService.getGoals();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createGoal(
    String title,
    String? description,
    DateTime? targetDate,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newGoal = Goal(
        id: 0,
        userId: _dbService.currentUserId,
        title: title,
        description: description,
        targetDate: targetDate,
        status: 'active',
      );
      final created = await _dbService.createGoal(newGoal);
      _goals.insert(0, created);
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

  Future<bool> updateGoal(
    int id,
    String title,
    String? description,
    DateTime? targetDate,
    String status,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _dbService.updateGoal(
        id,
        Goal(
          id: id,
          userId: _dbService.currentUserId,
          title: title,
          description: description,
          targetDate: targetDate,
          status: status,
        ),
      );

      final index = _goals.indexWhere((g) => g.id == id);
      if (index != -1) {
        _goals[index] = updated;
      }
      if (_currentGoal?.id == id) {
        _currentGoal = updated;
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

  Future<bool> deleteGoal(int id) async {
    try {
      await _dbService.deleteGoal(id);
      try {
        await NotificationService().reconcile(await _dbService.getTasks());
      } catch (_) {
        /* Reconciled again on resume. */
      }
      _goals.removeWhere((g) => g.id == id);
      if (_currentGoal?.id == id) {
        _currentGoal = null;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchGoalHistory(int id) async {
    try {
      _currentGoalHistory = await _dbService.getHistory(goalId: id);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void setCurrentGoal(Goal? goal) {
    _currentGoal = goal;
    notifyListeners();
  }
}
