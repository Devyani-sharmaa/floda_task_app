/// task_provider.dart
/// ─────────────────────────────────────────────────────────────────────────────
/// This is the "brain" of the app — it manages all task state.
/// Provider pattern: UI widgets listen to this class and rebuild when data changes.
/// Think of it as a shared store that all screens can read from and write to.

import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../services/api_service.dart';

class TaskProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  // ── Internal State ────────────────────────────────────────────────────────
  List<Task> _tasks = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  String _statusFilter = 'All'; // "All" | "To-Do" | "In Progress" | "Done"

  // ── Getters (read-only access for UI) ─────────────────────────────────────
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  List<Task> get allTasks => _tasks;

  /// Returns the filtered + searched list of tasks
  List<Task> get filteredTasks {
    return _tasks.where((task) {
      // Apply search filter
      final matchesSearch = _searchQuery.isEmpty ||
          task.title.toLowerCase().contains(_searchQuery.toLowerCase());

      // Apply status filter
      final matchesStatus =
          _statusFilter == 'All' || task.status == _statusFilter;

      return matchesSearch && matchesStatus;
    }).toList();
  }

  /// Find a task by its ID (used for showing "blocked by" task name)
  Task? getTaskById(int id) {
    try {
      return _tasks.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  /// Load all tasks from the backend
  Future<void> loadTasks() async {
    _setLoading(true);
    try {
      _tasks = await _api.getTasks();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Create a new task
  Future<bool> createTask(Task task) async {
    _setLoading(true);
    try {
      final created = await _api.createTask(task);
      _tasks.add(created);
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Update an existing task
  Future<bool> updateTask(int taskId, Map<String, dynamic> updates) async {
    _setLoading(true);
    try {
      final updated = await _api.updateTask(taskId, updates);

      // Replace old version in list with updated version
      final index = _tasks.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        _tasks[index] = updated;
      }

      // If this was a recurring task marked Done, reload to get the new occurrence
      if (updates['status'] == 'Done') {
        final freshTasks = await _api.getTasks();
        _tasks = freshTasks;
      }

      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Delete a task
  Future<bool> deleteTask(int taskId) async {
    try {
      await _api.deleteTask(taskId);
      _tasks.removeWhere((t) => t.id == taskId);
      // Clear any blocked_by references pointing to this task
      _tasks = _tasks.map((t) {
        if (t.blockedById == taskId) return t.copyWith(clearBlockedBy: true);
        return t;
      }).toList();
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ── Search & Filter ───────────────────────────────────────────────────────

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(String filter) {
    _statusFilter = filter;
    notifyListeners();
  }

  // ── Private Helpers ───────────────────────────────────────────────────────

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
