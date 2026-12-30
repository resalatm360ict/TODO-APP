import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/todo_item.dart';
import 'category_style.dart';
import 'todo_card.dart';

Future<TodoItem?> showTodoEditorSheet(
  BuildContext context, {
  TodoItem? existing,
  DateTime? initialDueDate,
  List<CustomCategory> customCategories = const <CustomCategory>[],
}) {
  return showModalBottomSheet<TodoItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => TodoEditorSheet(
      existing: existing,
      initialDueDate: initialDueDate,
      customCategories: customCategories,
    ),
  );
}

class TodoEditorSheet extends StatefulWidget {
  const TodoEditorSheet({
    super.key,
    this.existing,
    this.initialDueDate,
    this.customCategories = const <CustomCategory>[],
  });

  final TodoItem? existing;
  final DateTime? initialDueDate;
  final List<CustomCategory> customCategories;

  @override
  State<TodoEditorSheet> createState() => _TodoEditorSheetState();
}

class _TodoEditorSheetState extends State<TodoEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController =
      TextEditingController(text: widget.existing?.title ?? '');
  late final TextEditingController _notesController =
      TextEditingController(text: widget.existing?.notes ?? '');
  final TextEditingController _subtaskController = TextEditingController();

  late TodoPriority _priority =
      widget.existing?.priority ?? TodoPriority.medium;
  late TodoStatus _status = widget.existing?.status ?? TodoStatus.todo;
  late TodoCategory _category =
      widget.existing?.category ?? TodoCategory.personal;
  late String? _customCategoryId = widget.existing?.customCategoryId;
  late RecurrenceRule _recurrence =
      widget.existing?.recurrence ?? RecurrenceRule.none;
  late bool _isPinned = widget.existing?.isPinned ?? false;
  late bool _isMyDay = widget.existing?.isMyDay ?? false;
  late DateTime? _dueDate = widget.existing?.dueDate ?? widget.initialDueDate;
  late DateTime? _reminderAt = widget.existing?.reminderAt;
  late final List<SubTask> _subtasks =
      List<SubTask>.from(widget.existing?.subtasks ?? const <SubTask>[]);

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickReminder() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _reminderAt ?? _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (pickedDate == null || !mounted) {
      return;
    }
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _reminderAt != null
          ? TimeOfDay.fromDateTime(_reminderAt!)
          : TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (pickedTime == null) {
      return;
    }
    setState(() {
      _reminderAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _addSubtask() {
    final title = _subtaskController.text.trim();
    if (title.isEmpty) {
      return;
    }
    setState(() {
      _subtasks.add(
        SubTask(
          id: '${DateTime.now().microsecondsSinceEpoch}_${_subtasks.length}',
          title: title,
        ),
      );
      _subtaskController.clear();
    });
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final existing = widget.existing;
    final reminderChanged = existing?.reminderAt != _reminderAt;
    final isDone = _status == TodoStatus.done;
    final item = TodoItem(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      notes: _notesController.text.trim(),
      isCompleted: isDone,
      status: _status,
      priority: _priority,
      category: _category,
      customCategoryId: _customCategoryId,
      isPinned: _isPinned,
      isMyDay: _isMyDay,
      order: existing?.order ?? 0,
      trackedSeconds: existing?.trackedSeconds ?? 0,
      subtasks: _subtasks,
      recurrence: _recurrence,
      createdAt: existing?.createdAt ?? DateTime.now(),
      completedAt: isDone ? (existing?.completedAt ?? DateTime.now()) : null,
      dueDate: _dueDate,
      reminderAt: _reminderAt,
      reminderFired: reminderChanged ? false : (existing?.reminderFired ?? false),
      deletedAt: existing?.deletedAt,
    );
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                isEditing ? 'Edit Task' : 'New Task',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                autofocus: !isEditing,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a task title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Status',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              SegmentedButton<TodoStatus>(
                segments: TodoStatus.values
                    .map(
                      (status) => ButtonSegment<TodoStatus>(
                        value: status,
                        label: Text(status.label),
                      ),
                    )
                    .toList(),
                selected: <TodoStatus>{_status},
                onSelectionChanged: (selection) {
                  setState(() => _status = selection.first);
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Category',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  ...TodoCategory.values.map((category) {
                    return ChoiceChip(
                      avatar: Icon(categoryIcon(category), size: 16),
                      label: Text(category.label),
                      selected:
                          _customCategoryId == null && _category == category,
                      onSelected: (_) => setState(() {
                        _customCategoryId = null;
                        _category = category;
                      }),
                    );
                  }),
                  ...widget.customCategories.map((custom) {
                    return ChoiceChip(
                      avatar: Icon(
                        Icons.bookmark_outline,
                        size: 16,
                        color: custom.color,
                      ),
                      label: Text(custom.name),
                      selected: _customCategoryId == custom.id,
                      onSelected: (_) =>
                          setState(() => _customCategoryId = custom.id),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Priority',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              SegmentedButton<TodoPriority>(
                segments: TodoPriority.values
                    .map(
                      (priority) => ButtonSegment<TodoPriority>(
                        value: priority,
                        label: Text(priority.label),
                      ),
                    )
                    .toList(),
                selected: <TodoPriority>{_priority},
                onSelectionChanged: (selection) {
                  setState(() => _priority = selection.first);
                },
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Add to My Day'),
                secondary: const Icon(Icons.wb_sunny_outlined),
                value: _isMyDay,
                onChanged: (value) => setState(() => _isMyDay = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pin task to top'),
                secondary: const Icon(Icons.push_pin_outlined),
                value: _isPinned,
                onChanged: (value) => setState(() => _isPinned = value),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDueDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        _dueDate == null
                            ? 'Set due date'
                            : 'Due: ${formatShortDate(_dueDate!)}',
                      ),
                    ),
                  ),
                  if (_dueDate != null) ...<Widget>[
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Clear due date',
                      onPressed: () => setState(() => _dueDate = null),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickReminder,
                      icon: const Icon(Icons.notifications_outlined),
                      label: Text(
                        _reminderAt == null
                            ? 'Set reminder'
                            : 'Remind: ${formatDateTime(_reminderAt!)}',
                      ),
                    ),
                  ),
                  if (_reminderAt != null) ...<Widget>[
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Clear reminder',
                      onPressed: () => setState(() => _reminderAt = null),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Repeat',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: RecurrenceRule.values.map((rule) {
                  return ChoiceChip(
                    label: Text(rule.label),
                    selected: _recurrence == rule,
                    onSelected: (_) => setState(() => _recurrence = rule),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                'Subtasks / Checklist',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _subtaskController,
                      onSubmitted: (_) => _addSubtask(),
                      decoration: const InputDecoration(
                        hintText: 'Add a step...',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Add subtask',
                    onPressed: _addSubtask,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              if (_subtasks.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                ..._subtasks.map(
                  (subtask) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      subtask.isCompleted
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      size: 20,
                    ),
                    title: Text(subtask.title),
                    trailing: IconButton(
                      tooltip: 'Remove subtask',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(
                        () => _subtasks.removeWhere((s) => s.id == subtask.id),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _save,
                    child: Text(isEditing ? 'Save Changes' : 'Save Task'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
