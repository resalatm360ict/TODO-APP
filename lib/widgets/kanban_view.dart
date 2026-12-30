import 'package:material_ui/material_ui.dart';

import '../models/todo_item.dart';
import 'category_style.dart';

class KanbanView extends StatelessWidget {
  const KanbanView({
    super.key,
    required this.todos,
    required this.onMoveStatus,
    required this.onTapTodo,
  });

  final List<TodoItem> todos;
  final void Function(TodoItem item, TodoStatus status) onMoveStatus;
  final ValueChanged<TodoItem> onTapTodo;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: TodoStatus.values.map((status) {
          final columnItems =
              todos.where((item) => item.status == status).toList();
          return _KanbanColumn(
            status: status,
            items: columnItems,
            onAcceptId: (id) {
              for (final item in todos) {
                if (item.id == id && item.status != status) {
                  onMoveStatus(item, status);
                  break;
                }
              }
            },
            onMoveStatus: onMoveStatus,
            onTapTodo: onTapTodo,
          );
        }).toList(),
      ),
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  const _KanbanColumn({
    required this.status,
    required this.items,
    required this.onAcceptId,
    required this.onMoveStatus,
    required this.onTapTodo,
  });

  final TodoStatus status;
  final List<TodoItem> items;
  final ValueChanged<String> onAcceptId;
  final void Function(TodoItem item, TodoStatus status) onMoveStatus;
  final ValueChanged<TodoItem> onTapTodo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final nextStatus = switch (status) {
      TodoStatus.todo => TodoStatus.inProgress,
      TodoStatus.inProgress => TodoStatus.done,
      TodoStatus.done => null,
    };
    final prevStatus = switch (status) {
      TodoStatus.todo => null,
      TodoStatus.inProgress => TodoStatus.todo,
      TodoStatus.done => TodoStatus.inProgress,
    };

    return DragTarget<String>(
      onAcceptWithDetails: (details) => onAcceptId(details.data),
      builder: (context, candidateData, rejectedData) {
        final isHighlighted = candidateData.isNotEmpty;
        return Container(
          width: 280,
          margin: const EdgeInsets.only(right: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isHighlighted
                ? scheme.primaryContainer.withValues(alpha: 0.6)
                : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(16),
            border: isHighlighted
                ? Border.all(color: scheme.primary, width: 1.5)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      status.label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  Chip(
                    label: Text('${items.length}'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'Drop tasks here',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                )
              else
                ...items.map((item) {
                  final card = Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 8),
                    color: scheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onTapTodo(item),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              item.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w500,
                                    decoration: item.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: priorityColor(item.priority, scheme),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    item.priority.label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall,
                                  ),
                                ),
                                if (prevStatus != null)
                                  IconButton(
                                    tooltip: 'Move to ${prevStatus.label}',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.chevron_left, size: 18),
                                    onPressed: () =>
                                        onMoveStatus(item, prevStatus),
                                  ),
                                if (nextStatus != null)
                                  IconButton(
                                    tooltip: 'Move to ${nextStatus.label}',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.chevron_right, size: 18),
                                    onPressed: () =>
                                        onMoveStatus(item, nextStatus),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );

                  return LongPressDraggable<String>(
                    data: item.id,
                    feedback: Material(
                      elevation: 6,
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(width: 256, child: card),
                    ),
                    childWhenDragging: Opacity(opacity: 0.4, child: card),
                    child: card,
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
