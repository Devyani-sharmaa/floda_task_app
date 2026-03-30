/// task_form_screen.dart
/// ─────────────────────────────────────────────────────────────────────────────
/// Screen for creating a new task OR editing an existing one.
/// KEY FEATURE: Draft saving — if user navigates away while typing,
/// their text is saved and restored when they come back.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../providers/task_provider.dart';
import '../models/task.dart';

class TaskFormScreen extends StatefulWidget {
  /// Pass an existing task to enter "edit mode"
  final Task? existingTask;

  const TaskFormScreen({super.key, this.existingTask});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  // Form key used for validation
  final _formKey = GlobalKey<FormState>();

  // Text controllers — hold the text shown in each field
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  // Form field values
  String _status = 'To-Do';
  String _dueDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
  int? _blockedById;
  bool _isRecurring = false;
  String _recurInterval = 'Daily';

  // Whether the save button is processing (prevents double-tap)
  bool _isSaving = false;

  bool get _isEditMode => widget.existingTask != null;

  // Key used to store drafts in SharedPreferences (only for new tasks)
  static const String _draftTitleKey = 'draft_task_title';
  static const String _draftDescKey = 'draft_task_description';

  @override
  void initState() {
    super.initState();

    if (_isEditMode) {
      // Pre-fill form with existing task data
      final t = widget.existingTask!;
      _titleController.text = t.title;
      _descriptionController.text = t.description;
      _status = t.status;
      _dueDate = t.dueDate;
      _blockedById = t.blockedById;
      _isRecurring = t.isRecurring;
      _recurInterval = t.recurInterval ?? 'Daily';
    } else {
      // New task: try to restore any saved draft
      _loadDraft();
    }

    // Listen for text changes to auto-save drafts
    _titleController.addListener(_saveDraft);
    _descriptionController.addListener(_saveDraft);
  }

  @override
  void dispose() {
    _titleController.removeListener(_saveDraft);
    _descriptionController.removeListener(_saveDraft);
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ── Draft Management ───────────────────────────────────────────────────────

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTitle = prefs.getString(_draftTitleKey) ?? '';
    final savedDesc = prefs.getString(_draftDescKey) ?? '';

    if (savedTitle.isNotEmpty || savedDesc.isNotEmpty) {
      setState(() {
        _titleController.text = savedTitle;
        _descriptionController.text = savedDesc;
      });
    }
  }

  Future<void> _saveDraft() async {
    if (_isEditMode) return; // Don't save drafts in edit mode
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_draftTitleKey, _titleController.text);
    await prefs.setString(_draftDescKey, _descriptionController.text);
  }

  Future<void> _clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_draftTitleKey);
    await prefs.remove(_draftDescKey);
  }

  // ── Date Picker ────────────────────────────────────────────────────────────

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_dueDate) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF7B61FF),
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        _dueDate = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  // ── Save Logic ─────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return; // Prevent double-tap

    setState(() => _isSaving = true);

    final provider = context.read<TaskProvider>();
    bool success;

    if (_isEditMode) {
      // Update existing task
      success = await provider.updateTask(widget.existingTask!.id!, {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'due_date': _dueDate,
        'status': _status,
        'blocked_by_id': _blockedById,
        'is_recurring': _isRecurring,
        'recur_interval': _isRecurring ? _recurInterval : null,
      });
    } else {
      // Create new task
      final newTask = Task(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        dueDate: _dueDate,
        status: _status,
        blockedById: _blockedById,
        isRecurring: _isRecurring,
        recurInterval: _isRecurring ? _recurInterval : null,
      );
      success = await provider.createTask(newTask);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      if (!_isEditMode) await _clearDraft(); // Clear draft on successful save
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditMode ? 'Task updated!' : 'Task created!'),
          backgroundColor: const Color(0xFF7B61FF),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.error ?? 'Something went wrong'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final allTasks = context.watch<TaskProvider>().allTasks;

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F14),
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF7B61FF)),
        title: Text(
          _isEditMode ? 'Edit Task' : 'New Task',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Title Field ──────────────────────────────────────────────────
            _buildLabel('Title *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('Enter task title'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Title is required'
                  : null,
            ),
            const SizedBox(height: 20),

            // ── Description Field ────────────────────────────────────────────
            _buildLabel('Description'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _descriptionController,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('Add more details (optional)'),
              maxLines: 3,
            ),
            const SizedBox(height: 20),

            // ── Due Date ─────────────────────────────────────────────────────
            _buildLabel('Due Date *'),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A24),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Color(0xFF7B61FF), size: 18),
                    const SizedBox(width: 10),
                    Text(
                      _dueDate,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    const Spacer(),
                    const Icon(Icons.chevron_right, color: Colors.white38),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Status Dropdown ───────────────────────────────────────────────
            _buildLabel('Status'),
            const SizedBox(height: 6),
            _buildDropdown<String>(
              value: _status,
              items: kTaskStatuses,
              itemLabel: (s) => s,
              onChanged: (val) => setState(() => _status = val!),
            ),
            const SizedBox(height: 20),

            // ── Blocked By Dropdown ───────────────────────────────────────────
            _buildLabel('Blocked By (optional)'),
            const SizedBox(height: 6),
            _buildBlockedByDropdown(allTasks),
            const SizedBox(height: 20),

            // ── Recurring Toggle ──────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A24),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.repeat, color: Color(0xFF7B61FF), size: 18),
                      const SizedBox(width: 8),
                      const Text(
                        'Recurring Task',
                        style: TextStyle(color: Colors.white, fontSize: 15),
                      ),
                      const Spacer(),
                      Switch(
                        value: _isRecurring,
                        onChanged: (val) => setState(() => _isRecurring = val),
                        activeColor: const Color(0xFF7B61FF),
                      ),
                    ],
                  ),
                  if (_isRecurring) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'When marked Done, a new copy will be created with the next due date.',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: kRecurIntervals.map((interval) {
                        final selected = _recurInterval == interval;
                        return GestureDetector(
                          onTap: () => setState(() => _recurInterval = interval),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFF7B61FF)
                                  : Colors.white10,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              interval,
                              style: TextStyle(
                                color: selected ? Colors.white : Colors.white54,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ── Save Button ───────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                // Disabled when saving (prevents double-tap)
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B61FF),
                  disabledBackgroundColor: Colors.white12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: _isSaving
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Saving...',
                            style: TextStyle(color: Colors.white54, fontSize: 16),
                          ),
                        ],
                      )
                    : Text(
                        _isEditMode ? 'Update Task' : 'Create Task',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ── UI Helpers ─────────────────────────────────────────────────────────────

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white70,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white30),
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required T value,
    required List<T> items,
    required String Function(T) itemLabel,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: DropdownButton<T>(
        value: value,
        isExpanded: true,
        dropdownColor: const Color(0xFF1A1A24),
        underline: const SizedBox(),
        icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF7B61FF)),
        style: const TextStyle(color: Colors.white, fontSize: 15),
        items: items
            .map((item) => DropdownMenuItem<T>(
                  value: item,
                  child: Text(itemLabel(item)),
                ))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildBlockedByDropdown(List<Task> allTasks) {
    // Filter out the current task from options (can't block itself)
    final options = allTasks
        .where((t) => t.id != widget.existingTask?.id)
        .toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: DropdownButton<int?>(
        value: _blockedById,
        isExpanded: true,
        dropdownColor: const Color(0xFF1A1A24),
        underline: const SizedBox(),
        icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF7B61FF)),
        style: const TextStyle(color: Colors.white, fontSize: 15),
        hint: const Text('None', style: TextStyle(color: Colors.white38)),
        items: [
          const DropdownMenuItem<int?>(
            value: null,
            child: Text('None', style: TextStyle(color: Colors.white54)),
          ),
          ...options.map(
            (task) => DropdownMenuItem<int?>(
              value: task.id,
              child: Text(
                task.title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
        onChanged: (val) => setState(() => _blockedById = val),
      ),
    );
  }
}
