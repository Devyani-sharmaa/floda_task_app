/// task.dart
/// ─────────────────────────────────────────────────────────────────────────────
/// This file defines the Task data model.
/// A "model" is just a class that represents the shape of your data.
/// Every task in the app will be an instance of this class.

class Task {
  final int? id;           // null when not yet saved to backend
  final String title;
  final String description;
  final String dueDate;    // "YYYY-MM-DD" format string
  final String status;     // "To-Do" | "In Progress" | "Done"
  final int? blockedById;  // ID of another task that must be Done first
  final bool isRecurring;
  final String? recurInterval; // "Daily" | "Weekly"
  final int sortOrder;

  const Task({
    this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    this.status = 'To-Do',
    this.blockedById,
    this.isRecurring = false,
    this.recurInterval,
    this.sortOrder = 0,
  });

  /// Creates a Task from a JSON map (received from the API)
  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as int?,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      dueDate: json['due_date'] as String,
      status: json['status'] as String? ?? 'To-Do',
      blockedById: json['blocked_by_id'] as int?,
      isRecurring: json['is_recurring'] as bool? ?? false,
      recurInterval: json['recur_interval'] as String?,
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  /// Converts this Task to a JSON map (to send to the API)
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'description': description,
      'due_date': dueDate,
      'status': status,
      'blocked_by_id': blockedById,
      'is_recurring': isRecurring,
      'recur_interval': recurInterval,
      'sort_order': sortOrder,
    };
  }

  /// Creates a copy of this task with some fields changed
  /// (used when updating a task)
  Task copyWith({
    int? id,
    String? title,
    String? description,
    String? dueDate,
    String? status,
    int? blockedById,
    bool? isRecurring,
    String? recurInterval,
    int? sortOrder,
    bool clearBlockedBy = false,
    bool clearRecurInterval = false,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      blockedById: clearBlockedBy ? null : (blockedById ?? this.blockedById),
      isRecurring: isRecurring ?? this.isRecurring,
      recurInterval: clearRecurInterval ? null : (recurInterval ?? this.recurInterval),
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  String toString() => 'Task(id: $id, title: $title, status: $status)';
}

/// All valid status options for a task
const List<String> kTaskStatuses = ['To-Do', 'In Progress', 'Done'];

/// All valid recurrence intervals
const List<String> kRecurIntervals = ['Daily', 'Weekly'];
