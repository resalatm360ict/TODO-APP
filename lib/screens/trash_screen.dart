import 'package:material_ui/material_ui.dart';

import '../models/todo_item.dart';
import '../widgets/todo_card.dart';

class TrashScreen extends StatelessWidget {
  const TrashScreen({
    super.key,
    required this.deletedTodos,
    required this.onRestore,
    required this.onDeleteForever,
    required this.onEmptyTrash,
  });

  final List<TodoItem> deletedTodos;
  final ValueChanged<TodoItem> onRestore;
  final ValueChanged<TodoItem> onDeleteForever;
  final VoidCallback onEmptyTrash;

  Future<void> _confirmEmptyTrash(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Empty Trash?'),
        content: const Text(
          'All tasks in Trash will be permanently deleted. This cannot be undone.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Empty Trash'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      onEmptyTrash();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trash'),
        actions: <Widget>[
          if (deletedTodos.isNotEmpty)
            TextButton.icon(
              onPressed: () => _confirmEmptyTrash(context),
              icon: const Icon(Icons.delete_sweep_outlined),
              label: const Text('Empty'),
            ),
        ],
      ),
      body: deletedTodos.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.delete_outline,
                    size: 56,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Trash is empty.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: deletedTodos.length,
              itemBuilder: (context, index) {
                final item = deletedTodos[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    elevation: 0,
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      title: Text(
                        item.title,
                        style: const TextStyle(
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      subtitle: item.deletedAt != null
                          ? Text('Deleted ${formatDateTime(item.deletedAt!)}')
                          : null,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          IconButton(
                            tooltip: 'Restore task',
                            onPressed: () => onRestore(item),
                            icon: const Icon(Icons.restore_from_trash),
                          ),
                          IconButton(
                            tooltip: 'Delete permanently',
                            onPressed: () => onDeleteForever(item),
                            icon: Icon(
                              Icons.delete_forever_outlined,
                              color: scheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
