import 'todo_item.dart';

class TaskTemplate {
  const TaskTemplate({
    required this.id,
    required this.name,
    this.category = TodoCategory.personal,
    this.priority = TodoPriority.medium,
    this.notes = '',
    this.subtaskTitles = const <String>[],
  });

  final String id;
  final String name;
  final TodoCategory category;
  final TodoPriority priority;
  final String notes;
  final List<String> subtaskTitles;

  TodoItem toTodoItem({int order = 0}) {
    final now = DateTime.now();
    final baseId = now.microsecondsSinceEpoch;
    return TodoItem(
      id: '${baseId}_tpl',
      title: name,
      notes: notes,
      category: category,
      priority: priority,
      createdAt: now,
      order: order,
      subtasks: List<SubTask>.generate(
        subtaskTitles.length,
        (i) => SubTask(id: '${baseId}_s$i', title: subtaskTitles[i]),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'category': category.name,
      'priority': priority.name,
      'notes': notes,
      'subtaskTitles': subtaskTitles,
    };
  }

  factory TaskTemplate.fromJson(Map<String, dynamic> json) {
    final subtasksRaw = json['subtaskTitles'];
    return TaskTemplate(
      id: (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: (json['name'] as String?) ?? '',
      category: TodoCategory.fromName(json['category'] as String?),
      priority: TodoPriority.fromName(json['priority'] as String?),
      notes: (json['notes'] as String?) ?? '',
      subtaskTitles: subtasksRaw is List
          ? subtasksRaw.whereType<String>().toList()
          : <String>[],
    );
  }
}

List<TaskTemplate> defaultTaskTemplates() {
  return const <TaskTemplate>[
    TaskTemplate(
      id: 'tpl_travel',
      name: 'Travel Packing',
      category: TodoCategory.personal,
      priority: TodoPriority.medium,
      notes: 'Checklist before heading out on a trip.',
      subtaskTitles: <String>[
        'ID / Passport & tickets',
        'Phone charger & power bank',
        'Clothes & toiletries',
        'Water bottle & snacks',
      ],
    ),
    TaskTemplate(
      id: 'tpl_weekly',
      name: 'Weekly Review',
      category: TodoCategory.work,
      priority: TodoPriority.high,
      notes: 'Reflect on progress and plan the upcoming week.',
      subtaskTitles: <String>[
        'Clear inbox & notes',
        'Review completed goals',
        'Reschedule overdue tasks',
        'Pick top 3 priorities for next week',
      ],
    ),
    TaskTemplate(
      id: 'tpl_launch',
      name: 'Project Launch',
      category: TodoCategory.work,
      priority: TodoPriority.high,
      notes: 'Final verification before shipping.',
      subtaskTitles: <String>[
        'Run automated tests',
        'Check analytics & error logs',
        'Update documentation / README',
        'Share announcement with team',
      ],
    ),
  ];
}
