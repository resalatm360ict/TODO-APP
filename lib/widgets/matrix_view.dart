import 'package:material_ui/material_ui.dart';

import '../models/todo_item.dart';

class MatrixView extends StatelessWidget {
  const MatrixView({
    super.key,
    required this.todos,
    required this.onTapTodo,
    required this.onToggleTodo,
  });

  final List<TodoItem> todos;
  final ValueChanged<TodoItem> onTapTodo;
  final ValueChanged<TodoItem> onToggleTodo;

  @override
  Widget build(BuildContext context) {
    final active = todos.where((item) => !item.isCompleted).toList();
    final q1 = <TodoItem>[]; // Do First: urgent & important
    final q2 = <TodoItem>[]; // Schedule: important, not urgent
    final q3 = <TodoItem>[]; // Quick/Delegate: urgent, lower priority
    final q4 = <TodoItem>[]; // Later: not urgent, low priority

    for (final item in active) {
      final isUrgent = item.isOverdue || item.isDueToday;
      final isImportant = item.priority == TodoPriority.high || item.isPinned;
      if (isUrgent && isImportant) {
        q1.add(item);
      } else if (isImportant || item.priority == TodoPriority.medium) {
        q2.add(item);
      } else if (isUrgent) {
        q3.add(item);
      } else {
        q4.add(item);
      }
    }

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.85,
      children: <Widget>[
        _QuadrantCard(
          title: 'Do First',
          subtitle: 'Urgent & Important',
          color: Colors.red,
          items: q1,
          onTapTodo: onTapTodo,
          onToggleTodo: onToggleTodo,
        ),
        _QuadrantCard(
          title: 'Schedule',
          subtitle: 'Important',
          color: Colors.indigo,
          items: q2,
          onTapTodo: onTapTodo,
          onToggleTodo: onToggleTodo,
        ),
        _QuadrantCard(
          title: 'Quick / Delegate',
          subtitle: 'Urgent',
          color: Colors.orange,
          items: q3,
          onTapTodo: onTapTodo,
          onToggleTodo: onToggleTodo,
        ),
        _QuadrantCard(
          title: 'Later',
          subtitle: 'Low Priority',
          color: Colors.teal,
          items: q4,
          onTapTodo: onTapTodo,
          onToggleTodo: onToggleTodo,
        ),
      ],
    );
  }
}

class _QuadrantCard extends StatelessWidget {
  const _QuadrantCard({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.items,
    required this.onTapTodo,
    required this.onToggleTodo,
  });

  final String title;
  final String subtitle;
  final Color color;
  final List<TodoItem> items;
  final ValueChanged<TodoItem> onTapTodo;
  final ValueChanged<TodoItem> onToggleTodo;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color.withValues(alpha: 0.85),
                  ),
            ),
            const Divider(height: 12),
            if (items.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    'Empty',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return InkWell(
                      onTap: () => onTapTodo(item),
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        children: <Widget>[
                          Checkbox(
                            value: item.isCompleted,
                            visualDensity: VisualDensity.compact,
                            onChanged: (_) => onToggleTodo(item),
                          ),
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
