enum TodoStatus {
  todo('To Do'),
  inProgress('In Progress'),
  done('Done');

  const TodoStatus(this.label);

  final String label;

  static TodoStatus fromName(String? value, {bool fallbackCompleted = false}) {
    for (final status in TodoStatus.values) {
      if (status.name == value) {
        return status;
      }
    }
    return fallbackCompleted ? TodoStatus.done : TodoStatus.todo;
  }
}

enum TodoPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const TodoPriority(this.label);

  final String label;

  int get sortWeight => switch (this) {
        TodoPriority.high => 0,
        TodoPriority.medium => 1,
        TodoPriority.low => 2,
      };

  static TodoPriority fromName(String? value) {
    for (final priority in TodoPriority.values) {
      if (priority.name == value) {
        return priority;
      }
    }
    return TodoPriority.medium;
  }
}

enum TodoCategory {
  personal('Personal'),
  work('Work'),
  study('Study'),
  shopping('Shopping'),
  health('Health'),
  other('Other');

  const TodoCategory(this.label);

  final String label;

  static TodoCategory fromName(String? value) {
    for (final category in TodoCategory.values) {
      if (category.name == value) {
        return category;
      }
    }
    return TodoCategory.personal;
  }
}

enum RecurrenceRule {
  none('None'),
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly');

  const RecurrenceRule(this.label);

  final String label;

  DateTime nextDate(DateTime base) {
    return switch (this) {
      RecurrenceRule.none => base,
      RecurrenceRule.daily => base.add(const Duration(days: 1)),
      RecurrenceRule.weekly => base.add(const Duration(days: 7)),
      RecurrenceRule.monthly => _addOneMonth(base),
    };
  }

  static DateTime _addOneMonth(DateTime date) {
    final nextYear = date.month == 12 ? date.year + 1 : date.year;
    final nextMonth = date.month == 12 ? 1 : date.month + 1;
    final daysInNextMonth = DateTime(nextYear, nextMonth + 1, 0).day;
    final clampedDay = date.day > daysInNextMonth ? daysInNextMonth : date.day;
    return DateTime(
      nextYear,
      nextMonth,
      clampedDay,
      date.hour,
      date.minute,
      date.second,
    );
  }

  static RecurrenceRule fromName(String? value) {
    for (final rule in RecurrenceRule.values) {
      if (rule.name == value) {
        return rule;
      }
    }
    return RecurrenceRule.none;
  }
}

class SubTask {
  const SubTask({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final bool isCompleted;

  SubTask copyWith({
    String? id,
    String? title,
    bool? isCompleted,
  }) {
    return SubTask(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'isCompleted': isCompleted,
    };
  }

  factory SubTask.fromJson(Map<String, dynamic> json) {
    return SubTask(
      id: (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: (json['title'] as String?) ?? '',
      isCompleted: (json['isCompleted'] as bool?) ?? false,
    );
  }
}

class TodoItem {
  const TodoItem({
    required this.id,
    required this.title,
    this.notes = '',
    this.isCompleted = false,
    this.status = TodoStatus.todo,
    this.priority = TodoPriority.medium,
    this.category = TodoCategory.personal,
    this.customCategoryId,
    this.isPinned = false,
    this.isMyDay = false,
    this.order = 0,
    this.trackedSeconds = 0,
    this.subtasks = const <SubTask>[],
    this.recurrence = RecurrenceRule.none,
    required this.createdAt,
    this.completedAt,
    this.dueDate,
    this.reminderAt,
    this.reminderFired = false,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String notes;
  final bool isCompleted;
  final TodoStatus status;
  final TodoPriority priority;
  final TodoCategory category;
  final String? customCategoryId;
  final bool isPinned;
  final bool isMyDay;
  final int order;
  final int trackedSeconds;
  final List<SubTask> subtasks;
  final RecurrenceRule recurrence;
  final DateTime createdAt;
  final DateTime? completedAt;
  final DateTime? dueDate;
  final DateTime? reminderAt;
  final bool reminderFired;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  int get completedSubtasksCount =>
      subtasks.where((subtask) => subtask.isCompleted).length;

  bool get isOverdue {
    if (isCompleted || isDeleted || dueDate == null) {
      return false;
    }
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return dueDay.isBefore(startOfToday);
  }

  bool get isDueToday {
    if (dueDate == null) {
      return false;
    }
    final now = DateTime.now();
    return dueDate!.year == now.year &&
        dueDate!.month == now.month &&
        dueDate!.day == now.day;
  }

  bool get isDueTomorrow {
    if (dueDate == null) {
      return false;
    }
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return dueDate!.year == tomorrow.year &&
        dueDate!.month == tomorrow.month &&
        dueDate!.day == tomorrow.day;
  }

  TodoItem copyWith({
    String? id,
    String? title,
    String? notes,
    bool? isCompleted,
    TodoStatus? status,
    TodoPriority? priority,
    TodoCategory? category,
    String? customCategoryId,
    bool clearCustomCategoryId = false,
    bool? isPinned,
    bool? isMyDay,
    int? order,
    int? trackedSeconds,
    List<SubTask>? subtasks,
    RecurrenceRule? recurrence,
    DateTime? createdAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? dueDate,
    bool clearDueDate = false,
    DateTime? reminderAt,
    bool clearReminderAt = false,
    bool? reminderFired,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return TodoItem(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      customCategoryId: clearCustomCategoryId
          ? null
          : (customCategoryId ?? this.customCategoryId),
      isPinned: isPinned ?? this.isPinned,
      isMyDay: isMyDay ?? this.isMyDay,
      order: order ?? this.order,
      trackedSeconds: trackedSeconds ?? this.trackedSeconds,
      subtasks: subtasks ?? this.subtasks,
      recurrence: recurrence ?? this.recurrence,
      createdAt: createdAt ?? this.createdAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      reminderAt: clearReminderAt ? null : (reminderAt ?? this.reminderAt),
      reminderFired: reminderFired ?? this.reminderFired,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'notes': notes,
      'isCompleted': isCompleted,
      'status': status.name,
      'priority': priority.name,
      'category': category.name,
      'customCategoryId': customCategoryId,
      'isPinned': isPinned,
      'isMyDay': isMyDay,
      'order': order,
      'trackedSeconds': trackedSeconds,
      'subtasks': subtasks.map((s) => s.toJson()).toList(),
      'recurrence': recurrence.name,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'reminderAt': reminderAt?.toIso8601String(),
      'reminderFired': reminderFired,
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  factory TodoItem.fromJson(Map<String, dynamic> json) {
    final createdAtRaw = json['createdAt'] as String?;
    final completedAtRaw = json['completedAt'] as String?;
    final dueDateRaw = json['dueDate'] as String?;
    final reminderAtRaw = json['reminderAt'] as String?;
    final deletedAtRaw = json['deletedAt'] as String?;
    final isCompleted = (json['isCompleted'] as bool?) ?? false;
    final subtasksRaw = json['subtasks'];
    final subtasks = subtasksRaw is List
        ? subtasksRaw
            .whereType<Map<String, dynamic>>()
            .map(SubTask.fromJson)
            .toList()
        : <SubTask>[];

    return TodoItem(
      id: (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: (json['title'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      isCompleted: isCompleted,
      status: TodoStatus.fromName(
        json['status'] as String?,
        fallbackCompleted: isCompleted,
      ),
      priority: TodoPriority.fromName(json['priority'] as String?),
      category: TodoCategory.fromName(json['category'] as String?),
      customCategoryId: json['customCategoryId'] as String?,
      isPinned: (json['isPinned'] as bool?) ?? false,
      isMyDay: (json['isMyDay'] as bool?) ?? false,
      order: (json['order'] as int?) ?? 0,
      trackedSeconds: (json['trackedSeconds'] as int?) ?? 0,
      subtasks: subtasks,
      recurrence: RecurrenceRule.fromName(json['recurrence'] as String?),
      createdAt: createdAtRaw != null
          ? DateTime.tryParse(createdAtRaw) ?? DateTime.now()
          : DateTime.now(),
      completedAt:
          completedAtRaw != null ? DateTime.tryParse(completedAtRaw) : null,
      dueDate: dueDateRaw != null ? DateTime.tryParse(dueDateRaw) : null,
      reminderAt:
          reminderAtRaw != null ? DateTime.tryParse(reminderAtRaw) : null,
      reminderFired: (json['reminderFired'] as bool?) ?? false,
      deletedAt: deletedAtRaw != null ? DateTime.tryParse(deletedAtRaw) : null,
    );
  }
}
