import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/app_settings.dart';
import '../models/todo_item.dart';
import '../services/auth_service.dart';
import '../widgets/category_style.dart';
import '../widgets/kanban_view.dart';
import '../widgets/matrix_view.dart';
import '../widgets/todo_card.dart';

enum TodoFilter {
  all,
  myDay,
  active,
  completed,
  today,
  overdue;

  String label(AppStrings s) => switch (this) {
        TodoFilter.all => s.filterAll,
        TodoFilter.myDay => s.filterMyDay,
        TodoFilter.active => s.filterActive,
        TodoFilter.completed => s.filterCompleted,
        TodoFilter.today => s.filterToday,
        TodoFilter.overdue => s.filterOverdue,
      };
}

enum TodoSort {
  manual('Manual'),
  dueDate('Due Date'),
  priority('Priority'),
  newest('Newest');

  const TodoSort(this.label);

  final String label;
}

enum TodoViewMode { list, kanban, matrix }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.todos,
    required this.strings,
    required this.customCategories,
    required this.trackingTodoId,
    required this.currentUser,
    required this.onOpenAuth,
    required this.onQuickAdd,
    required this.onOpenEditor,
    required this.onToggleTodo,
    required this.onTogglePin,
    required this.onToggleMyDay,
    required this.onToggleTimeTracking,
    required this.onMoveStatus,
    required this.onToggleSubtask,
    required this.onSoftDelete,
    required this.onBulkComplete,
    required this.onBulkToggleMyDay,
    required this.onBulkDelete,
    required this.onReorder,
    required this.onClearCompleted,
    required this.onOpenTemplates,
  });

  final List<TodoItem> todos;
  final AppStrings strings;
  final List<CustomCategory> customCategories;
  final String? trackingTodoId;
  final AppUser? currentUser;
  final VoidCallback onOpenAuth;
  final ValueChanged<String> onQuickAdd;
  final void Function({TodoItem? existing, DateTime? initialDueDate})
      onOpenEditor;
  final ValueChanged<TodoItem> onToggleTodo;
  final ValueChanged<TodoItem> onTogglePin;
  final ValueChanged<TodoItem> onToggleMyDay;
  final ValueChanged<TodoItem> onToggleTimeTracking;
  final void Function(TodoItem item, TodoStatus status) onMoveStatus;
  final void Function(TodoItem item, String subtaskId) onToggleSubtask;
  final ValueChanged<TodoItem> onSoftDelete;
  final ValueChanged<Set<String>> onBulkComplete;
  final ValueChanged<Set<String>> onBulkToggleMyDay;
  final ValueChanged<Set<String>> onBulkDelete;
  final void Function(int oldIndex, int newIndex) onReorder;
  final VoidCallback onClearCompleted;
  final VoidCallback onOpenTemplates;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _quickAddController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  TodoFilter _filter = TodoFilter.all;
  TodoCategory? _selectedCategory;
  TodoSort _sort = TodoSort.manual;
  TodoViewMode _viewMode = TodoViewMode.list;
  String _searchQuery = '';
  bool _showSearch = false;
  bool _showControls = false;
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = <String>{};

  @override
  void dispose() {
    _quickAddController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _submitQuickAdd() {
    final text = _quickAddController.text.trim();
    if (text.isEmpty) {
      return;
    }
    widget.onQuickAdd(text);
    _quickAddController.clear();
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
    });
  }

  bool get _canReorder =>
      _sort == TodoSort.manual &&
      _filter == TodoFilter.all &&
      _selectedCategory == null &&
      _searchQuery.trim().isEmpty &&
      !_isSelectionMode;

  List<TodoItem> get _filteredAndSortedTodos {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = widget.todos.where((item) {
      final matchesFilter = switch (_filter) {
        TodoFilter.all => true,
        TodoFilter.myDay => item.isMyDay,
        TodoFilter.active => !item.isCompleted,
        TodoFilter.completed => item.isCompleted,
        TodoFilter.today => item.isDueToday,
        TodoFilter.overdue => item.isOverdue,
      };
      if (!matchesFilter) {
        return false;
      }
      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) {
        return true;
      }
      return item.title.toLowerCase().contains(query) ||
          item.notes.toLowerCase().contains(query) ||
          item.category.label.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return switch (_sort) {
        TodoSort.manual => a.order.compareTo(b.order),
        TodoSort.dueDate => _compareDueDates(a.dueDate, b.dueDate),
        TodoSort.priority =>
          a.priority.sortWeight.compareTo(b.priority.sortWeight),
        TodoSort.newest => b.createdAt.compareTo(a.createdAt),
      };
    });

    return filtered;
  }

  int _compareDueDates(DateTime? a, DateTime? b) {
    if (a == null && b == null) {
      return 0;
    }
    if (a == null) {
      return 1;
    }
    if (b == null) {
      return -1;
    }
    return a.compareTo(b);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final scheme = Theme.of(context).colorScheme;
    final items = _filteredAndSortedTodos;
    final total = widget.todos.length;
    final done = widget.todos.where((t) => t.isCompleted).length;
    final overdue = widget.todos.where((t) => t.isOverdue).length;
    final progress = total == 0 ? 0.0 : done / total;
    final hasActiveFilters = _selectedCategory != null ||
        _sort != TodoSort.manual ||
        _viewMode != TodoViewMode.list;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 88),
      children: <Widget>[
        _QuickAddBar(
          controller: _quickAddController,
          hint: s.quickAddHint,
          onSubmit: _submitQuickAdd,
        ),
        const SizedBox(height: 8),
        _CompactProgressStrip(
          strings: s,
          total: total,
          done: done,
          overdue: overdue,
          progress: progress,
          isGuest: widget.currentUser == null,
          onOpenAuth: widget.onOpenAuth,
          onClearCompleted: done > 0 ? widget.onClearCompleted : null,
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: TodoFilter.values.map((filter) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(filter.label(s)),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Search',
              visualDensity: VisualDensity.compact,
              isSelected: _showSearch || _searchQuery.isNotEmpty,
              onPressed: () => setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch && _searchQuery.isNotEmpty) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              }),
              icon: Icon(
                _showSearch ? Icons.search_off : Icons.search,
                size: 20,
              ),
            ),
            IconButton(
              tooltip: 'View & filters',
              visualDensity: VisualDensity.compact,
              isSelected: _showControls || hasActiveFilters,
              onPressed: () => setState(() => _showControls = !_showControls),
              icon: Badge(
                isLabelVisible: hasActiveFilters && !_showControls,
                child: const Icon(Icons.tune, size: 20),
              ),
            ),
          ],
        ),
        if (_showSearch || _searchQuery.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: s.searchHint,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close, size: 18),
                    ),
              filled: true,
              fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
        if (_showControls) ...<Widget>[
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        SegmentedButton<TodoViewMode>(
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                          ),
                          segments: <ButtonSegment<TodoViewMode>>[
                            ButtonSegment<TodoViewMode>(
                              value: TodoViewMode.list,
                              icon: const Icon(
                                Icons.view_list_outlined,
                                size: 16,
                              ),
                              label: Text(s.viewList),
                            ),
                            ButtonSegment<TodoViewMode>(
                              value: TodoViewMode.kanban,
                              icon: const Icon(
                                Icons.view_kanban_outlined,
                                size: 16,
                              ),
                              label: Text(s.viewKanban),
                            ),
                            ButtonSegment<TodoViewMode>(
                              value: TodoViewMode.matrix,
                              icon: const Icon(
                                Icons.grid_view_outlined,
                                size: 16,
                              ),
                              label: Text(s.viewMatrix),
                            ),
                          ],
                          selected: <TodoViewMode>{_viewMode},
                          onSelectionChanged: (selection) =>
                              setState(() => _viewMode = selection.first),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            _isSelectionMode
                                ? Icons.close
                                : Icons.checklist_outlined,
                            size: 16,
                          ),
                          label: Text(_isSelectionMode ? s.cancel : s.select),
                          onPressed: () => setState(() {
                            if (_isSelectionMode) {
                              _selectedIds.clear();
                            }
                            _isSelectionMode = !_isSelectionMode;
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: <Widget>[
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: FilterChip(
                                  visualDensity: VisualDensity.compact,
                                  label: const Text('All'),
                                  selected: _selectedCategory == null,
                                  onSelected: (_) =>
                                      setState(() => _selectedCategory = null),
                                ),
                              ),
                              ...TodoCategory.values.map(
                                (category) => Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: FilterChip(
                                    visualDensity: VisualDensity.compact,
                                    avatar: Icon(
                                      categoryIcon(category),
                                      size: 14,
                                    ),
                                    label: Text(category.label),
                                    selected: _selectedCategory == category,
                                    onSelected: (selected) => setState(
                                      () => _selectedCategory =
                                          selected ? category : null,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      PopupMenuButton<TodoSort>(
                        tooltip: 'Sort tasks',
                        initialValue: _sort,
                        onSelected: (value) => setState(() => _sort = value),
                        itemBuilder: (context) => TodoSort.values
                            .map(
                              (sort) => PopupMenuItem<TodoSort>(
                                value: sort,
                                child: Text('Sort: ${sort.label}'),
                              ),
                            )
                            .toList(),
                        child: Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(Icons.sort, size: 15),
                          label: Text(_sort.label),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_isSelectionMode) ...<Widget>[
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            color: scheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    '${_selectedIds.length} selected',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _selectedIds.addAll(items.map((e) => e.id));
                    }),
                    child: const Text('All'),
                  ),
                  FilledButton.tonal(
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () {
                            widget.onBulkComplete(
                              Set<String>.from(_selectedIds),
                            );
                            _exitSelectionMode();
                          },
                    child: const Text('Done'),
                  ),
                  FilledButton.tonal(
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () {
                            widget.onBulkToggleMyDay(
                              Set<String>.from(_selectedIds),
                            );
                            _exitSelectionMode();
                          },
                    child: const Text('My Day'),
                  ),
                  FilledButton.tonal(
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () {
                            widget.onBulkDelete(
                              Set<String>.from(_selectedIds),
                            );
                            _exitSelectionMode();
                          },
                    child: const Text('Trash'),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        if (_viewMode == TodoViewMode.kanban)
          KanbanView(
            todos: items,
            onMoveStatus: widget.onMoveStatus,
            onTapTodo: (item) => widget.onOpenEditor(existing: item),
          )
        else if (_viewMode == TodoViewMode.matrix)
          MatrixView(
            todos: items,
            onTapTodo: (item) => widget.onOpenEditor(existing: item),
            onToggleTodo: widget.onToggleTodo,
          )
        else if (items.isEmpty)
          _EmptyState(
            hasTasks: widget.todos.isNotEmpty,
            filterLabel: _filter.label(s),
          )
        else if (_canReorder)
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: items.length,
            onReorderItem: widget.onReorder,
            itemBuilder: (context, index) {
              final item = items[index];
              return Padding(
                key: ValueKey<String>('reorder_${item.id}'),
                padding: const EdgeInsets.only(bottom: 10),
                child: TodoCard(
                  item: item,
                  reorderIndex: index,
                  customCategories: widget.customCategories,
                  isTrackingTime: widget.trackingTodoId == item.id,
                  onToggleTimeTracking: () => widget.onToggleTimeTracking(item),
                  onToggleMyDay: () => widget.onToggleMyDay(item),
                  onTap: () => widget.onOpenEditor(existing: item),
                  onToggle: () => widget.onToggleTodo(item),
                  onTogglePin: () => widget.onTogglePin(item),
                  onToggleSubtask: (subtaskId) =>
                      widget.onToggleSubtask(item, subtaskId),
                  onDelete: () => widget.onSoftDelete(item),
                ),
              );
            },
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TodoCard(
                  item: item,
                  customCategories: widget.customCategories,
                  isTrackingTime: widget.trackingTodoId == item.id,
                  onToggleTimeTracking: () => widget.onToggleTimeTracking(item),
                  onToggleMyDay: () => widget.onToggleMyDay(item),
                  isSelectionMode: _isSelectionMode,
                  isSelected: _selectedIds.contains(item.id),
                  onSelectChanged: () => _toggleSelection(item.id),
                  onTap: () => widget.onOpenEditor(existing: item),
                  onToggle: () => widget.onToggleTodo(item),
                  onTogglePin: () => widget.onTogglePin(item),
                  onToggleSubtask: (subtaskId) =>
                      widget.onToggleSubtask(item, subtaskId),
                  onDelete: () => widget.onSoftDelete(item),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _QuickAddBar extends StatelessWidget {
  const _QuickAddBar({
    required this.controller,
    required this.hint,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: controller,
            onSubmitted: (_) => onSubmit(),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: const Icon(Icons.bolt_outlined, size: 20),
              filled: true,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton.filled(
          tooltip: 'Quick add',
          visualDensity: VisualDensity.compact,
          onPressed: onSubmit,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

class _CompactProgressStrip extends StatelessWidget {
  const _CompactProgressStrip({
    required this.strings,
    required this.total,
    required this.done,
    required this.overdue,
    required this.progress,
    required this.isGuest,
    required this.onOpenAuth,
    this.onClearCompleted,
  });

  final AppStrings strings;
  final int total;
  final int done;
  final int overdue;
  final double progress;
  final bool isGuest;
  final VoidCallback onOpenAuth;
  final VoidCallback? onClearCompleted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (progress * 100).round();

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.primaryContainer.withValues(alpha: 0.7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 8, 8),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  '$done/$total ${strings.done.toLowerCase()} · $percent%',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (overdue > 0) ...<Widget>[
                  const SizedBox(width: 8),
                  Text(
                    '$overdue ${strings.overdue.toLowerCase()}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
                const Spacer(),
                if (isGuest)
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onOpenAuth,
                    child: const Text('Guest · Sign In'),
                  )
                else if (onClearCompleted != null)
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onClearCompleted,
                    child: Text(strings.clearDone),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: scheme.surface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.hasTasks,
    required this.filterLabel,
  });

  final bool hasTasks;
  final String filterLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final message = hasTasks
        ? 'No ${filterLabel.toLowerCase()} tasks match your view.'
        : 'No tasks yet. Use quick add above or tap "Add Task"!';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 24),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.task_alt_outlined,
            size: 56,
            color: scheme.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
