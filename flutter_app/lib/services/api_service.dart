/// api_service.dart
/// ─────────────────────────────────────────────────────────────────────────────
/// This file handles ALL communication with the Python FastAPI backend.
/// Think of it as the "middleman" between your UI and the server.

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/task.dart';

class ApiService {
  // Change this if your backend runs on a different port or machine
  // For Android emulator: use 10.0.2.2 instead of localhost
  // For physical device: use your computer's local IP (e.g., 192.168.1.10)
  static const String baseUrl = 'http://10.0.2.2:8000';

  // HTTP headers we send with every request
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
  };

  /// Fetch all tasks from the server
  Future<List<Task>> getTasks() async {
    final response = await http.get(Uri.parse('$baseUrl/tasks'));

    if (response.statusCode == 200) {
      final List<dynamic> jsonList = jsonDecode(response.body);
      return jsonList.map((json) => Task.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load tasks: ${response.statusCode}');
    }
  }

  /// Create a new task on the server
  /// Returns the created task (with its new ID from the database)
  Future<Task> createTask(Task task) async {
    final response = await http.post(
      Uri.parse('$baseUrl/tasks'),
      headers: _headers,
      body: jsonEncode(task.toJson()),
    );

    if (response.statusCode == 201) {
      return Task.fromJson(jsonDecode(response.body));
    } else {
      final error = jsonDecode(response.body);
      throw Exception('Failed to create task: ${error['detail'] ?? response.statusCode}');
    }
  }

  /// Update an existing task
  Future<Task> updateTask(int taskId, Map<String, dynamic> updates) async {
    final response = await http.put(
      Uri.parse('$baseUrl/tasks/$taskId'),
      headers: _headers,
      body: jsonEncode(updates),
    );

    if (response.statusCode == 200) {
      return Task.fromJson(jsonDecode(response.body));
    } else {
      final error = jsonDecode(response.body);
      throw Exception('Failed to update task: ${error['detail'] ?? response.statusCode}');
    }
  }

  /// Delete a task by ID
  Future<void> deleteTask(int taskId) async {
    final response = await http.delete(Uri.parse('$baseUrl/tasks/$taskId'));

    if (response.statusCode != 204) {
      throw Exception('Failed to delete task: ${response.statusCode}');
    }
  }
}
