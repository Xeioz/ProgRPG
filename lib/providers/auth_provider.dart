import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/database_service.dart';

const _kTokenKey = 'auth_token';
const _kUserIdKey = 'auth_user_id';

class AuthProvider extends ChangeNotifier {
  final DatabaseService _dbService;

  bool _isLoading = false;
  bool _isInitializing = true;
  String? _token;
  Map<String, dynamic>? _user;
  String? _errorMessage;

  AuthProvider(this._dbService);

  bool get isAuthenticated => _token != null;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  Map<String, dynamic>? get user => _user;
  String? get errorMessage => _errorMessage;

  /// Called at app launch to restore a saved session from local storage.
  Future<void> tryAutoLogin() async {
    _errorMessage = null;
    try {
      _user = await _dbService.restoreLocalProfile();
      _token = _user == null ? null : 'local_profile';
    } catch (error) {
      _errorMessage = 'Could not open your saved progress. Please try again.';
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> saveName(String name) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await _dbService.saveLocalProfile(name);
      _token = 'local_profile';
      return true;
    } catch (error) {
      _errorMessage = error.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _dbService.login(email, password);
      _token = res['token'];
      _user = res['user'];
      final userId = _user?['id'] as int?;
      if (userId != null) {
        _dbService.setCurrentUserId(userId);
        await _saveSession(_token!, userId);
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

  Future<bool> register(
    String name,
    String email,
    String password,
    String passwordConfirmation,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _dbService.register(
        name,
        email,
        password,
        passwordConfirmation,
      );
      _token = res['token'];
      _user = res['user'];
      final userId = _user?['id'] as int?;
      if (userId != null) {
        _dbService.setCurrentUserId(userId);
        await _saveSession(_token!, userId);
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

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    await _dbService.logout();
    _token = null;
    _user = null;
    await _clearStoredSession();
    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _saveSession(String token, int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, token);
    await prefs.setInt(_kUserIdKey, userId);
  }

  Future<void> _clearStoredSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kUserIdKey);
    _token = null;
    _dbService.setCurrentUserId(null);
  }
}
