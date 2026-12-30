import 'package:material_ui/material_ui.dart';

import '../models/task_template.dart';
import '../models/todo_item.dart';
import '../widgets/category_style.dart';

class TemplatesScreen extends StatelessWidget {
  const TemplatesScreen({
    super.key,
    required this.templates,
    required this.onUseTemplate,
    required this.onAddTemplate,
    required this.onDeleteTemplate,
  });

  final List<TaskTemplate> templates;
  final ValueChanged<TaskTemplate> onUseTemplate;
  final ValueChanged<TaskTemplate> onAddTemplate;
  final ValueChanged<TaskTemplate> onDeleteTemplate;

  Future<void> _showCreateDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final notesController = TextEditingController();
    final subtasksController = TextEditingController();
    var category = TodoCategory.personal;
    var priority = TodoPriority.medium;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Template'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Template name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Default notes (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subtasksController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Subtasks (one per line)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<TodoCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: TodoCategory.values
                      .map(
                        (c) => DropdownMenuItem<TodoCategory>(
                          value: c,
                          child: Text(c.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() => category = v);
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<TodoPriority>(
                  initialValue: priority,
                  decoration: const InputDecoration(
                    labelText: 'Priority',
                    border: OutlineInputBorder(),
                  ),
                  items: TodoPriority.values
                      .map(
                        (p) => DropdownMenuItem<TodoPriority>(
                          value: p,
                          child: Text(p.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() => priority = v);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  return;
                }
                final subtasks = subtasksController.text
                    .split('\n')
                    .map((line) => line.trim())
                    .where((line) => line.isNotEmpty)
                    .toList();
                onAddTemplate(
                  TaskTemplate(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    name: name,
                    notes: notesController.text.trim(),
                    category: category,
                    priority: priority,
                    subtaskTitles: subtasks,
                  ),
                );
                Navigator.of(context).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    notesController.dispose();
    subtasksController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Templates'),
        actions: <Widget>[
          IconButton(
            tooltip: 'New Template',
            onPressed: () => _showCreateDialog(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: templates.isEmpty
          ? Center(
              child: Text(
                'No templates yet.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: templates.length,
              itemBuilder: (context, index) {
                final template = templates[index];
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              categoryIcon(template.category),
                              color: categoryColor(template.category),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                template.name,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            FilledButton.tonal(
                              onPressed: () {
                                onUseTemplate(template);
                                Navigator.of(context).pop();
                              },
                              child: const Text('Use'),
                            ),
                            IconButton(
                              tooltip: 'Delete template',
                              onPressed: () => onDeleteTemplate(template),
                              icon: const Icon(Icons.delete_outline, size: 20),
                            ),
                          ],
                        ),
                        if (template.notes.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            template.notes,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                        if (template.subtaskTitles.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            '${template.subtaskTitles.length} steps: ${template.subtaskTitles.join(' · ')}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
