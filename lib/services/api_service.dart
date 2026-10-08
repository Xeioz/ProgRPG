import 'dart:convert';
import 'dart:io' show SocketException;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/goal.dart';
import '../models/task.dart';
import '../models/progress_history.dart';

// ─── Physical Device Configuration ───────────────────────────────────────────
// When testing on a real Android device (not an emulator) over Wi-Fi,
// change this to your PC's local IPv4 address (e.g. '192.168.1.100').
// Run `ipconfig` on Windows to find it.
// ignore: unused_element — kept as a ready-to-edit config value for physical device Wi-Fi testing
const String _physicalDeviceIp = '192.168.1.100';
// ─────────────────────────────────────────────────────────────────────────────

/// Central API client for the Progress Tracker backend.
class ApiService {
  String baseUrl;
  String? _authToken;

  /// Automatically picks the right base URL based on runtime platform:
  /// - Web / Windows Desktop : http://127.0.0.1:8000/api
  /// - Android Emulator      : http://10.0.2.2:8000/api
  /// - Physical Android (Wi-Fi): http://<_physicalDeviceIp>:8000/api
  ///
  /// To test on a real device, update [_physicalDeviceIp] at the top of this file.
  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Emulator accesses host via 10.0.2.2. For a physical device, swap to LAN IP.
      return 'http://10.0.2.2:8000/api';
      // For physical device uncomment the line below and comment the above:
      // return 'http://$_physicalDeviceIp:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }

  ApiService({String? baseUrl}) : baseUrl = baseUrl ?? defaultBaseUrl;

  void setToken(String? token) => _authToken = token;
  String? get token => _authToken;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_authToken != null) 'Authorization': 'Bearer $_authToken',
      };

  // ---------------- AUTH ----------------

  Future<Map<String, dynamic>> login(String email, String password) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: _headers,
        body: jsonEncode({'email': email, 'password': password}),
      );
      _throwIfError(res);
      final data = jsonDecode(res.body);
      _authToken = data['token'];
      return data;
    });
  }

  Future<Map<String, dynamic>> register(
      String name, String email, String password, String passwordConfirmation) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: _headers,
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      );
      _throwIfError(res);
      final data = jsonDecode(res.body);
      _authToken = data['token'];
      return data;
    });
  }

  Future<void> logout() async {
    try {
      await http.post(Uri.parse('$baseUrl/logout'), headers: _headers);
    } catch (_) {}
    _authToken = null;
  }

  Future<Map<String, dynamic>> getCurrentUser() async {
    final res = await http.get(Uri.parse('$baseUrl/user'), headers: _headers);
    _throwIfError(res);
    return jsonDecode(res.body);
  }

  // ---------------- GOALS ----------------

  Future<List<Goal>> getGoals() async {
    final res = await http.get(Uri.parse('$baseUrl/goals'), headers: _headers);
    _throwIfError(res);
    final List data = jsonDecode(res.body);
    return data.map((g) => Goal.fromJson(g)).toList();
  }

  Future<Goal> createGoal(Goal goal) async {
    final res = await http.post(
      Uri.parse('$baseUrl/goals'),
      headers: _headers,
      body: jsonEncode(goal.toJson()),
    );
    _throwIfError(res);
    return Goal.fromJson(jsonDecode(res.body));
  }

  Future<Goal> updateGoal(int id, Goal goal) async {
    final res = await http.put(
      Uri.parse('$baseUrl/goals/$id'),
      headers: _headers,
      body: jsonEncode(goal.toJson()),
    );
    _throwIfError(res);
    return Goal.fromJson(jsonDecode(res.body));
  }

  Future<void> deleteGoal(int id) async {
    final res = await http.delete(Uri.parse('$baseUrl/goals/$id'), headers: _headers);
    _throwIfError(res);
  }

  Future<Map<String, dynamic>> getGoalProgress(int id) async {
    final res = await http.get(
      Uri.parse('$baseUrl/goals/$id/progress'),
      headers: _headers,
    );
    _throwIfError(res);
    return jsonDecode(res.body);
  }

  // ---------------- TASKS ----------------

  Future<List<Task>> getTasks({int? goalId, String? status, String? priority}) async {
    final query = <String, String>{};
    if (goalId != null) query['goal_id'] = goalId.toString();
    if (status != null) query['status'] = status;
    if (priority != null) query['priority'] = priority;

    final uri = Uri.parse('$baseUrl/tasks').replace(
      queryParameters: query.isEmpty ? null : query,
    );
    final res = await http.get(uri, headers: _headers);
    _throwIfError(res);
    final List data = jsonDecode(res.body);
    return data.map((t) => Task.fromJson(t)).toList();
  }

  Future<Task> createTask(Task task) async {
    final res = await http.post(
      Uri.parse('$baseUrl/tasks'),
      headers: _headers,
      body: jsonEncode(task.toJson()),
    );
    _throwIfError(res);
    return Task.fromJson(jsonDecode(res.body));
  }

  Future<Task> updateTask(int id, Task task) async {
    final res = await http.put(
      Uri.parse('$baseUrl/tasks/$id'),
      headers: _headers,
      body: jsonEncode(task.toJson()),
    );
    _throwIfError(res);
    return Task.fromJson(jsonDecode(res.body));
  }

  Future<void> deleteTask(int id) async {
    final res = await http.delete(Uri.parse('$baseUrl/tasks/$id'), headers: _headers);
    _throwIfError(res);
  }

  Future<Task> completeTask(int id) async {
    final res = await http.post(
      Uri.parse('$baseUrl/tasks/$id/complete'),
      headers: _headers,
    );
    _throwIfError(res);
    return Task.fromJson(jsonDecode(res.body));
  }

  Future<Task> reopenTask(int id) async {
    final res = await http.post(
      Uri.parse('$baseUrl/tasks/$id/reopen'),
      headers: _headers,
    );
    _throwIfError(res);
    return Task.fromJson(jsonDecode(res.body));
  }

  Future<List<Task>> getDueSoonTasks() async {
    final res = await http.get(Uri.parse('$baseUrl/tasks/due-soon'), headers: _headers);
    _throwIfError(res);
    final List data = jsonDecode(res.body);
    return data.map((t) => Task.fromJson(t)).toList();
  }

  // ---------------- DASHBOARD ----------------

  Future<Map<String, dynamic>> getDashboard() async {
    final res = await http.get(Uri.parse('$baseUrl/dashboard'), headers: _headers);
    _throwIfError(res);
    return jsonDecode(res.body);
  }

  // ---------------- HISTORY ----------------

  Future<List<ProgressSnapshot>> getHistory({int? goalId}) async {
    final uri = Uri.parse('$baseUrl/history').replace(
      queryParameters: goalId != null ? {'goal_id': goalId.toString()} : null,
    );
    final res = await http.get(uri, headers: _headers);
    _throwIfError(res);
    final List data = jsonDecode(res.body);
    return data.map((h) => ProgressSnapshot.fromJson(h)).toList();
  }

  // ---------------- INTERNAL HELPERS ----------------

  void _throwIfError(http.Response res) {
    if (res.statusCode >= 400) {
      String message = 'Request failed (${res.statusCode})';
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          if (decoded['message'] != null) {
            message = decoded['message'];
          } else if (decoded['errors'] != null) {
            final errors = decoded['errors'] as Map<String, dynamic>;
            final firstErrorList = errors.values.first;
            if (firstErrorList is List && firstErrorList.isNotEmpty) {
              message = firstErrorList.first.toString();
            }
          }
        }
      } catch (_) {}
      throw ApiException(res.statusCode, message);
    }
  }

  /// Wraps an HTTP call to convert low-level connection errors into a
  /// developer-friendly [ApiConnectionException] with an actionable message.
  Future<T> _safeCall<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on SocketException catch (e) {
      throw ApiConnectionException(
        'Cannot connect to backend at $baseUrl\n'
        'Cause: ${e.message}\n'
        'Fix: Run run_backend.bat (or php -S 0.0.0.0:8000 server.php in /backend)',
      );
    } on http.ClientException catch (e) {
      // Web (dart:html) throws ClientException with ERR_CONNECTION_REFUSED
      if (e.message.contains('ERR_CONNECTION_REFUSED') ||
          e.message.contains('Failed to fetch') ||
          e.message.contains('Connection refused')) {
        throw ApiConnectionException(
          'Cannot reach API at $baseUrl\n'
          'Fix: Run run_backend.bat (or run_all.bat) to start the PHP server.',
        );
      }
      rethrow;
    }
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

/// Thrown when the device cannot reach the backend server at all
/// (connection refused, network unreachable, etc.).
class ApiConnectionException implements Exception {
  final String message;
  ApiConnectionException(this.message);

  @override
  String toString() => message;
}
