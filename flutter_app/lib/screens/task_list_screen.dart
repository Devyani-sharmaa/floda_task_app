/// task_list_screen.dart
/// ─────────────────────────────────────────────────────────────────────────────
/// The main screen users see first. Shows all tasks with search/filter controls.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../models/task.dart';
import '../widgets/task_card.dart';
import 'task_form_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Load tasks when this screen first appears
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaskProvider>().loadTasks();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F14),
        elevation: 0,
        title: const Text(
          'FLODO',
          style: TextStyle(
            color: Color(0xFF7B61FF),
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: 6,
          ),
        ),
        actions: [
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF7B61FF)),
            onPressed: () => provider.loadTasks(),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search & Filter Bar ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              children: [
                // Search field
                TextField(
                  controller: _searchController,
                  onChanged: (val) => provider.setSearchQuery(val),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search tasks...',
                    hintStyle: TextStyle(color: Colors.white38),
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF7B61FF)),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.white38),
                            onPressed: () {
                              _searchController.clear();
                              provider.setSearchQuery('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFF1A1A24),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF7B61FF), width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Status filter chips
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: ['All', 'To-Do', 'In Progress', 'Done']
                        .map((status) => _FilterChip(
                              label: status,
                              isSelected: provider.statusFilter == status,
                              onTap: () => provider.setStatusFilter(status),
                            ))
                        .toList(),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // ── Task List ──────────────────────────────────────────────────────
          Expanded(
            child: _buildTaskList(provider),
          ),
        ],
      ),

      // ── FAB: Add New Task ──────────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateScreen(context),
        backgroundColor: const Color(0xFF7B61FF),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'New Task',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildTaskList(TaskProvider provider) {
    // Show loading spinner
    if (provider.isLoading && provider.allTasks.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF7B61FF)),
      );
    }

    // Show error message
    if (provider.error != null && provider.allTasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.white30),
            const SizedBox(height: 12),
            Text(
              'Cannot connect to server',
              style: TextStyle(color: Colors.white54, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'Make sure the Python backend is running\non port 8000',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 13),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => provider.loadTasks(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7B61FF),
              ),
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    final tasks = provider.filteredTasks;

    // Show empty state
    if (tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline, size: 56, color: Colors.white12),
            const SizedBox(height: 12),
            Text(
              provider.searchQuery.isNotEmpty || provider.statusFilter != 'All'
                  ? 'No tasks match your filters'
                  : 'No tasks yet!\nTap + to create your first task.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 15),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        return TaskCard(
          task: task,
          onTap: () => _openEditScreen(context, task),
          onDelete: () => _deleteTask(context, task),
          onStatusChange: (newStatus) => _updateStatus(context, task, newStatus),
        );
      },
    );
  }

  Future<void> _openCreateScreen(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TaskFormScreen()),
    );
  }

  Future<void> _openEditScreen(BuildContext context, Task task) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TaskFormScreen(existingTask: task)),
    );
  }

  Future<void> _updateStatus(BuildContext context, Task task, String newStatus) async {
    final provider = context.read<TaskProvider>();
    await provider.updateTask(task.id!, {
      'status': newStatus,
      'due_date': task.dueDate,
      'is_recurring': task.isRecurring,
      'recur_interval': task.recurInterval,
    });
  }

  Future<void> _deleteTask(BuildContext context, Task task) async {
    // Show confirmation dialog first
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A24),
        title: const Text('Delete Task?', style: TextStyle(color: Colors.white)),
        content: Text(
          '"${task.title}" will be permanently deleted.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<TaskProvider>().deleteTask(task.id!);
    }
  }
}

/// A small filter chip button
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF7B61FF) : const Color(0xFF1A1A24),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF7B61FF) : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white54,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
