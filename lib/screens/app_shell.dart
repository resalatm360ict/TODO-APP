import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/app_settings.dart';
import '../models/habit.dart';
import '../models/task_template.dart';
import '../models/todo_item.dart';
import '../services/auth_service.dart';
import 'calendar_screen.dart';
import 'focus_screen.dart';
import 'habits_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'templates_screen.dart';
import 'trash_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.todos,
    required this.habits,
    required this.templates,
    required this.settings,
    required this.trackingTodoId,
    required this.currentUser,
    required this.isSyncing,
    required this.lastSyncedAt,
    required this.onOpenAuth,
    required this.onSyncNow,
    required this.onSignOut,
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
    required this.onRestore,
    required this.onDeleteForever,
    required this.onEmptyTrash,
    required this.onReorder,
    required this.onClearCompleted,
    required this.onAddHabit,
    required this.onToggleHabitToday,
    required this.onDeleteHabit,
    required this.onUseTemplate,
    required this.onAddTemplate,
    required this.onDeleteTemplate,
    required this.onPomodoroCompleted,
    required this.onToggleDarkMode,
    required this.onSelectAccent,
    required this.onChangeLanguage,
    required this.onSetPin,
    required this.onLockNow,
    required this.onAddCustomCategory,
    required this.onDeleteCustomCategory,
    required this.onExportJson,
    required this.onExportCsv,
    required this.onExportIcs,
    required this.onImportJson,
  });

  final List<TodoItem> todos;
  final List<Habit> habits;
  final List<TaskTemplate> templates;
  final AppSettings settings;
  final String? trackingTodoId;
  final AppUser? currentUser;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final VoidCallback onOpenAuth;
  final VoidCallback onSyncNow;
  final VoidCallback onSignOut;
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
  final ValueChanged<TodoItem> onRestore;
  final ValueChanged<TodoItem> onDeleteForever;
  final VoidCallback onEmptyTrash;
  final void Function(int oldIndex, int newIndex) onReorder;
  final VoidCallback onClearCompleted;
  final void Function(String title, int colorArgb) onAddHabit;
  final ValueChanged<Habit> onToggleHabitToday;
  final ValueChanged<Habit> onDeleteHabit;
  final ValueChanged<TaskTemplate> onUseTemplate;
  final ValueChanged<TaskTemplate> onAddTemplate;
  final ValueChanged<TaskTemplate> onDeleteTemplate;
  final VoidCallback onPomodoroCompleted;
  final ValueChanged<bool> onToggleDarkMode;
  final ValueChanged<String> onSelectAccent;
  final ValueChanged<String> onChangeLanguage;
  final ValueChanged<String?> onSetPin;
  final VoidCallback onLockNow;
  final void Function(String name, int colorArgb) onAddCustomCategory;
  final ValueChanged<String> onDeleteCustomCategory;
  final String Function() onExportJson;
  final String Function() onExportCsv;
  final String Function() onExportIcs;
  final String? Function(String raw, {required bool replaceAll}) onImportJson;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  void _openTrash() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => TrashScreen(
          deletedTodos: widget.todos.where((t) => t.isDeleted).toList(),
          onRestore: widget.onRestore,
          onDeleteForever: widget.onDeleteForever,
          onEmptyTrash: widget.onEmptyTrash,
        ),
      ),
    );
  }

  void _openTemplates() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => TemplatesScreen(
          templates: widget.templates,
          onUseTemplate: widget.onUseTemplate,
          onAddTemplate: widget.onAddTemplate,
          onDeleteTemplate: widget.onDeleteTemplate,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SettingsScreen(
          settings: widget.settings,
          deletedCount: widget.todos.where((t) => t.isDeleted).length,
          currentUser: widget.currentUser,
          isSyncing: widget.isSyncing,
          lastSyncedAt: widget.lastSyncedAt,
          onOpenAuth: widget.onOpenAuth,
          onSyncNow: widget.onSyncNow,
          onSignOut: widget.onSignOut,
          onToggleDarkMode: widget.onToggleDarkMode,
          onSelectAccent: widget.onSelectAccent,
          onChangeLanguage: widget.onChangeLanguage,
          onSetPin: widget.onSetPin,
          onLockNow: widget.onLockNow,
          onAddCustomCategory: widget.onAddCustomCategory,
          onDeleteCustomCategory: widget.onDeleteCustomCategory,
          onExportJson: widget.onExportJson,
          onExportCsv: widget.onExportCsv,
          onExportIcs: widget.onExportIcs,
          onImportJson: widget.onImportJson,
          onOpenTrash: _openTrash,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(widget.settings.languageCode);
    final titles = <String>[
      s.titleTasks,
      s.titleCalendar,
      s.titleHabits,
      s.titleFocus,
      s.titleStats,
    ];
    final activeAndCompleted =
        widget.todos.where((item) => !item.isDeleted).toList();
    final activeOnly =
        activeAndCompleted.where((item) => !item.isCompleted).toList();
    final deletedCount = widget.todos.where((item) => item.isDeleted).length;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
            widget.onOpenEditor(),
        const SingleActivator(LogicalKeyboardKey.digit1, alt: true): () =>
            setState(() => _selectedIndex = 0),
        const SingleActivator(LogicalKeyboardKey.digit2, alt: true): () =>
            setState(() => _selectedIndex = 1),
        const SingleActivator(LogicalKeyboardKey.digit3, alt: true): () =>
            setState(() => _selectedIndex = 2),
        const SingleActivator(LogicalKeyboardKey.digit4, alt: true): () =>
            setState(() => _selectedIndex = 3),
        const SingleActivator(LogicalKeyboardKey.digit5, alt: true): () =>
            setState(() => _selectedIndex = 4),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(titles[_selectedIndex]),
            actions: <Widget>[
              IconButton(
                tooltip: widget.currentUser == null ? 'Sign In' : 'Account',
                onPressed: widget.currentUser == null
                    ? widget.onOpenAuth
                    : _openSettings,
                icon: Icon(
                  widget.currentUser == null
                      ? Icons.login
                      : Icons.account_circle,
                ),
              ),
              if (widget.settings.pinCode != null)
                IconButton(
                  tooltip: 'Lock App',
                  onPressed: widget.onLockNow,
                  icon: const Icon(Icons.lock_outline),
                ),
              IconButton(
                tooltip: s.titleTemplates,
                onPressed: _openTemplates,
                icon: const Icon(Icons.library_books_outlined),
              ),
              IconButton(
                tooltip: s.titleTrash,
                onPressed: _openTrash,
                icon: deletedCount > 0
                    ? Badge(
                        label: Text('$deletedCount'),
                        child: const Icon(Icons.delete_outline),
                      )
                    : const Icon(Icons.delete_outline),
              ),
              IconButton(
                tooltip: s.titleSettings,
                onPressed: _openSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          floatingActionButton: _selectedIndex == 0
              ? FloatingActionButton.extended(
                  onPressed: () => widget.onOpenEditor(),
                  icon: const Icon(Icons.add),
                  label: Text(s.addTask),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
            destinations: <NavigationDestination>[
              NavigationDestination(
                icon: const Icon(Icons.check_circle_outline),
                selectedIcon: const Icon(Icons.check_circle),
                label: s.navTasks,
              ),
              NavigationDestination(
                icon: const Icon(Icons.calendar_month_outlined),
                selectedIcon: const Icon(Icons.calendar_month),
                label: s.navCalendar,
              ),
              NavigationDestination(
                icon: const Icon(Icons.loop_outlined),
                selectedIcon: const Icon(Icons.loop),
                label: s.navHabits,
              ),
              NavigationDestination(
                icon: const Icon(Icons.timer_outlined),
                selectedIcon: const Icon(Icons.timer),
                label: s.navFocus,
              ),
              NavigationDestination(
                icon: const Icon(Icons.bar_chart_outlined),
                selectedIcon: const Icon(Icons.bar_chart),
                label: s.navStats,
              ),
            ],
          ),
          body: SafeArea(
            child: switch (_selectedIndex) {
              0 => HomeScreen(
                  todos: activeAndCompleted,
                  strings: s,
                  customCategories: widget.settings.customCategories,
                  trackingTodoId: widget.trackingTodoId,
                  currentUser: widget.currentUser,
                  onOpenAuth: widget.onOpenAuth,
                  onQuickAdd: widget.onQuickAdd,
                  onOpenEditor: widget.onOpenEditor,
                  onToggleTodo: widget.onToggleTodo,
                  onTogglePin: widget.onTogglePin,
                  onToggleMyDay: widget.onToggleMyDay,
                  onToggleTimeTracking: widget.onToggleTimeTracking,
                  onMoveStatus: widget.onMoveStatus,
                  onToggleSubtask: widget.onToggleSubtask,
                  onSoftDelete: widget.onSoftDelete,
                  onBulkComplete: widget.onBulkComplete,
                  onBulkToggleMyDay: widget.onBulkToggleMyDay,
                  onBulkDelete: widget.onBulkDelete,
                  onReorder: widget.onReorder,
                  onClearCompleted: widget.onClearCompleted,
                  onOpenTemplates: _openTemplates,
                ),
              1 => CalendarScreen(
                  todos: activeAndCompleted,
                  onOpenEditor: widget.onOpenEditor,
                  onToggleTodo: widget.onToggleTodo,
                  onTogglePin: widget.onTogglePin,
                  onToggleSubtask: widget.onToggleSubtask,
                  onSoftDelete: widget.onSoftDelete,
                ),
              2 => HabitsScreen(
                  habits: widget.habits,
                  onAddHabit: widget.onAddHabit,
                  onToggleHabitToday: widget.onToggleHabitToday,
                  onDeleteHabit: widget.onDeleteHabit,
                ),
              3 => FocusScreen(
                  activeTodos: activeOnly,
                  completedPomodoros: widget.settings.completedPomodoros,
                  onPomodoroCompleted: widget.onPomodoroCompleted,
                ),
              _ => StatsScreen(
                  todos: activeAndCompleted,
                  habits: widget.habits,
                  completedPomodoros: widget.settings.completedPomodoros,
                ),
            },
          ),
        ),
      ),
    );
  }
}
