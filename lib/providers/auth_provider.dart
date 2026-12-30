import 'package:flutter/material.dart';

import '../services/database_service.dart';
import '../services/diagnostics.dart';

class AuthProvider extends ChangeNotifier {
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

  bool _isLoading = false;
  bool _isInitializing = true;
  Map<String, dynamic>? _user;
  String? _errorMessage;

  AuthProvider(this._dbService);

  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  Map<String, dynamic>? get user => _user;
  String? get errorMessage => _errorMessage;

  /// Called at app launch to restore a saved session from local storage.
  bool _restoring = false;
  Future<void> tryAutoLogin() async {
    if (_restoring) return;
    _restoring = true;
    _isInitializing = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await _dbService.restoreLocalProfile();
    } catch (error, stack) {
      final code = await Diagnostics.record(error, stack);
      _errorMessage =
          'Could not open saved progress ($code). Please try again.';
    } finally {
      _restoring = false;
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> saveName(String name) async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await _dbService.saveLocalProfile(name);
      return true;
    } catch (error) {
      _errorMessage = error is DatabaseException
          ? error.message
          : 'Could not save your name. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> launchDemoRealm({String name = 'Adventurer'}) async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await _dbService.seedDemoRealm(name: name);
      return true;
    } catch (error) {
      _errorMessage = error is DatabaseException
          ? error.message
          : 'Could not load Demo Realm. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
