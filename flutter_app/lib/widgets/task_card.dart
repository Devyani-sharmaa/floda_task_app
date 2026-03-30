/// task_card.dart
/// ─────────────────────────────────────────────────────────────────────────────
/// A beautiful card widget displayed for each task in the list.
/// Handles the "blocked" visual state when a dependency isn't Done yet.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final ValueChanged<String> onStatusChange;

  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.onDelete,
    required this.onStatusChange,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();

    // Check if this task is currently blocked
    final isBlocked = _isTaskBlocked(task, provider);

    // The task that is blocking this one (for display)
    final blockingTask =
        task.blockedById != null ? provider.getTaskById(task.blockedById!) : null;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        // Blocked tasks are greyed out
        opacity: isBlocked ? 0.45 : 1.0,
        duration: const Duration(milliseconds: 300),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isBlocked ? const Color(0xFF141418) : const Color(0xFF1A1A28),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isBlocked
                  ? Colors.white10
                  : _statusColor(task.status).withOpacity(0.3),
              width: 1.2,
            ),
            boxShadow: isBlocked
                ? []
                : [
                    BoxShadow(
                      color: _statusColor(task.status).withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top Row: Title + Delete ──────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status dot
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(top: 4, right: 10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isBlocked
                            ? Colors.white24
                            : _statusColor(task.status),
                      ),
                    ),

                    // Title
                    Expanded(
                      child: Text(
                        task.title,
                        style: TextStyle(
                          color: isBlocked ? Colors.white38 : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          decoration: task.status == 'Done'
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: Colors.white38,
                        ),
                      ),
                    ),

                    // Delete button
                    GestureDetector(
                      onTap: onDelete,
                      child: const Icon(
                        Icons.delete_outline,
                        color: Colors.white24,
                        size: 18,
                      ),
                    ),
                  ],
                ),

                // ── Description ──────────────────────────────────────────────
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 20),
                    child: Text(
                      task.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isBlocked ? Colors.white24 : Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                // ── Bottom Row: Due date, Tags, Status menu ──────────────────
                Padding(
                  padding: const EdgeInsets.only(left: 20),
                  child: Row(
                    children: [
                      // Due date
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 12,
                        color: isBlocked ? Colors.white24 : Colors.white38,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        task.dueDate,
                        style: TextStyle(
                          color: isBlocked ? Colors.white24 : Colors.white38,
                          fontSize: 12,
                        ),
                      ),

                      // Recurring badge
                      if (task.isRecurring) ...[
                        const SizedBox(width: 8),
                        _badge(
                          Icons.repeat,
                          task.recurInterval ?? 'Recurring',
                          const Color(0xFF2196F3),
                          isBlocked,
                        ),
                      ],

                      const Spacer(),

                      // Status quick-change dropdown
                      if (!isBlocked)
                        GestureDetector(
                          onTap: () => _showStatusMenu(context),
                          child: _statusChip(task.status),
                        )
                      else
                        _lockedChip(blockingTask?.title ?? 'another task'),
                    ],
                  ),
                ),

                // ── Blocked Warning ──────────────────────────────────────────
                if (isBlocked && blockingTask != null) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 20),
                    child: Row(
                      children: [
                        const Icon(Icons.lock_outline,
                            size: 12, color: Colors.orangeAccent),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Waiting for "${blockingTask.title}" to be Done',
                            style: const TextStyle(
                              color: Colors.orangeAccent,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showStatusMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Change Status',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...kTaskStatuses.map(
              (status) => ListTile(
                leading: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _statusColor(status),
                  ),
                ),
                title: Text(status, style: const TextStyle(color: Colors.white)),
                trailing: task.status == status
                    ? const Icon(Icons.check, color: Color(0xFF7B61FF))
                    : null,
                onTap: () {
                  Navigator.pop(ctx);
                  onStatusChange(status);
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// Returns true if this task is blocked by another task that isn't Done
  bool _isTaskBlocked(Task task, TaskProvider provider) {
    if (task.blockedById == null) return false;
    final blockingTask = provider.getTaskById(task.blockedById!);
    if (blockingTask == null) return false;
    return blockingTask.status != 'Done';
  }

  Widget _statusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _statusColor(status).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _statusColor(status).withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            status,
            style: TextStyle(
              color: _statusColor(status),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down,
              size: 12, color: _statusColor(status)),
        ],
      ),
    );
  }

  Widget _lockedChip(String blockingTitle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline, size: 11, color: Colors.orangeAccent),
          SizedBox(width: 4),
          Text(
            'Blocked',
            style: TextStyle(
              color: Colors.orangeAccent,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, String label, Color color, bool isBlocked) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: (isBlocked ? Colors.white : color).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: isBlocked ? Colors.white30 : color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: isBlocked ? Colors.white30 : color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'To-Do':
        return const Color(0xFF7B61FF);
      case 'In Progress':
        return const Color(0xFFFFB700);
      case 'Done':
        return const Color(0xFF4CAF50);
      default:
        return Colors.white38;
    }
  }
}
