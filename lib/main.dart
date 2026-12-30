import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'models/app_settings.dart';
import 'models/habit.dart';
import 'models/task_template.dart';
import 'models/todo_item.dart';
import 'screens/app_shell.dart';
import 'screens/auth_screen.dart';
import 'services/auth_service.dart';
import 'services/cloud_sync_service.dart';
import 'services/natural_language_parser.dart';
import 'services/todo_storage.dart';
import 'widgets/pin_lock_screen.dart';
import 'widgets/todo_editor_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (DefaultFirebaseOptions.isConfigured) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  runApp(const TodoApp());
}

class TodoApp extends StatefulWidget {
  const TodoApp({
    super.key,
    this.storage,
    this.authService,
    this.cloudSyncService,
  });

  final TodoStorage? storage;
  final AuthService? authService;
  final CloudSyncService? cloudSyncService;

  @override
  State<TodoApp> createState() => _TodoAppState();
}

class _TodoAppState extends State<TodoApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final TodoStorage _storage = widget.storage ?? TodoStorage();
  late final AuthService _authService = widget.authService ??
      FirebaseAuthService(isConfigured: DefaultFirebaseOptions.isConfigured);
  late final CloudSyncService _cloudSync =
      widget.cloudSyncService ?? FirestoreCloudSyncService();

  List<TodoItem> _todos = <TodoItem>[];
  List<Habit> _habits = <Habit>[];
  List<TaskTemplate> _templates = <TaskTemplate>[];
  AppSettings _settings = const AppSettings();
  AppUser? _currentUser;
  bool _isSyncing = false;
  DateTime? _lastSyncedAt;
  bool _isLoading = true;
  bool _isLocked = false;
  String? _trackingTodoId;
  Timer? _reminderTimer;
  Timer? _stopwatchTimer;
  StreamSubscription<AppUser?>? _authSub;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _authSub = _authService.authStateChanges.listen((user) {
      if (user != null && user.uid != _currentUser?.uid) {
        _handleUserSignedIn(user);
      } else if (user == null && _currentUser != null) {
        if (mounted) {
          setState(() => _currentUser = null);
        }
      }
    });
    _reminderTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkReminders(),
    );
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _reminderTimer?.cancel();
    _stopwatchTimer?.cancel();
    super.dispose();
  }

  CloudUserData _currentCloudData() => CloudUserData(
        todos: _todos,
        habits: _habits,
        templates: _templates,
        settings: _settings,
      );

  Future<void> _syncToCloudIfSignedIn() async {
    final user = _currentUser;
    if (user == null) {
      return;
    }
    if (mounted) {
      setState(() => _isSyncing = true);
    }
    try {
      await _cloudSync.syncAll(user.uid, _currentCloudData());
      if (mounted) {
        setState(() {
          _isSyncing = false;
          _lastSyncedAt = DateTime.now();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _saveTodosAndSync() async {
    await _storage.saveTodos(_todos);
    await _syncToCloudIfSignedIn();
  }

  Future<void> _saveHabitsAndSync() async {
    await _storage.saveHabits(_habits);
    await _syncToCloudIfSignedIn();
  }

  Future<void> _saveTemplatesAndSync() async {
    await _storage.saveTemplates(_templates);
    await _syncToCloudIfSignedIn();
  }

  Future<void> _saveSettingsAndSync() async {
    await _storage.saveSettings(_settings);
    await _syncToCloudIfSignedIn();
  }

  Future<void> _handleUserSignedIn(AppUser user) async {
    setState(() {
      _currentUser = user;
      _isSyncing = true;
    });
    try {
      final guestData = _currentCloudData();
      final cloudData = await _cloudSync.fetchUserData(user.uid);
      CloudUserData resolved = cloudData;

      if (!cloudData.hasData && guestData.hasData) {
        resolved = guestData;
        await _cloudSync.syncAll(user.uid, resolved);
        _showMessage('Local data synced to your account!');
      } else if (cloudData.hasData && guestData.hasData) {
        final navContext = _navigatorKey.currentContext;
        bool merge = true;
        if (navContext != null && navContext.mounted) {
          final choice = await showDialog<bool>(
            context: navContext,
            builder: (context) => AlertDialog(
              title: const Text('Sync Guest Data?'),
              content: const Text(
                'You have tasks saved locally in Guest Mode and tasks in your cloud account. What would you like to do?',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Use Cloud Only'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Merge Both'),
                ),
              ],
            ),
          );
          merge = choice ?? true;
        }
        resolved = merge ? mergeCloudAndGuest(cloudData, guestData) : cloudData;
        await _cloudSync.syncAll(user.uid, resolved);
        _showMessage(
          merge ? 'Guest and cloud data merged!' : 'Loaded cloud account data.',
        );
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _todos = resolved.todos;
        _habits = resolved.habits;
        _templates = resolved.templates;
        _settings = resolved.settings;
        _isSyncing = false;
        _lastSyncedAt = DateTime.now();
      });
      await _storage.saveTodos(_todos);
      await _storage.saveHabits(_habits);
      await _storage.saveTemplates(_templates);
      await _storage.saveSettings(_settings);
    } catch (_) {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
      _showMessage('Signed in, but cloud sync failed.');
    }
  }

  Future<void> _openAuth() async {
    final nav = _navigatorKey.currentState;
    if (nav == null) {
      return;
    }
    await nav.push(
      MaterialPageRoute<bool>(
        builder: (context) => AuthScreen(authService: _authService),
      ),
    );
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (!mounted) {
      return;
    }
    setState(() {
      _currentUser = null;
      _lastSyncedAt = null;
      _todos = <TodoItem>[];
      _habits = <Habit>[];
      _templates = defaultTaskTemplates();
      _settings = const AppSettings();
    });
    await _storage.saveTodos(_todos);
    await _storage.saveHabits(_habits);
    await _storage.saveTemplates(_templates);
    await _storage.saveSettings(_settings);
    _showMessage('Signed out · Switched to Guest Mode');
  }

  Future<void> _loadInitialData() async {
    final results = await Future.wait<Object>(<Future<Object>>[
      _storage.loadTodos(),
      _storage.loadSettings(),
      _storage.loadHabits(),
      _storage.loadTemplates(),
    ]);
    if (!mounted) {
      return;
    }
    final settings = results[1] as AppSettings;
    setState(() {
      _todos = results[0] as List<TodoItem>;
      _settings = settings;
      _habits = results[2] as List<Habit>;
      _templates = results[3] as List<TaskTemplate>;
      _currentUser = _authService.currentUser;
      _isLocked = settings.pinCode != null && settings.pinCode!.length == 4;
      _isLoading = false;
    });
    _checkReminders();
  }

  void _checkReminders() {
    final now = DateTime.now();
    var changed = false;
    final dueTitles = <String>[];

    for (var i = 0; i < _todos.length; i++) {
      final item = _todos[i];
      if (!item.isDeleted &&
          !item.isCompleted &&
          !item.reminderFired &&
          item.reminderAt != null &&
          !item.reminderAt!.isAfter(now)) {
        _todos[i] = item.copyWith(reminderFired: true);
        dueTitles.add(item.title);
        changed = true;
      }
    }

    if (changed) {
      if (mounted) {
        setState(() {});
      }
      _storage.saveTodos(_todos);
      _showMessage('Reminder: ${dueTitles.join(', ')}');
    }
  }

  void _showMessage(String message, {SnackBarAction? action}) {
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  int _nextOrder() {
    if (_todos.isEmpty) {
      return 0;
    }
    final minOrder =
        _todos.map((t) => t.order).reduce((a, b) => a < b ? a : b);
    return minOrder - 1;
  }

  Future<void> _quickAdd(String rawInput) async {
    final parsed = NaturalLanguageParser.parse(
      rawInput,
      customCategories: _settings.customCategories,
    );
    final item = TodoItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: parsed.title,
      priority: parsed.priority,
      category: parsed.category,
      customCategoryId: parsed.customCategoryId,
      dueDate: parsed.dueDate,
      reminderAt: parsed.reminderAt,
      recurrence: parsed.recurrence,
      isMyDay: parsed.isMyDay,
      createdAt: DateTime.now(),
      order: _nextOrder(),
    );
    setState(() => _todos.insert(0, item));
    await _saveTodosAndSync();
  }

  Future<void> _openEditor({
    TodoItem? existing,
    DateTime? initialDueDate,
  }) async {
    final navContext = _navigatorKey.currentContext;
    if (navContext == null) {
      return;
    }
    final result = await showTodoEditorSheet(
      navContext,
      existing: existing,
      initialDueDate: initialDueDate,
      customCategories: _settings.customCategories,
    );
    if (result == null) {
      return;
    }
    setState(() {
      if (existing == null) {
        _todos.insert(0, result.copyWith(order: _nextOrder()));
      } else {
        final index = _todos.indexWhere((item) => item.id == existing.id);
        if (index != -1) {
          _todos[index] = result;
        }
      }
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _toggleTodo(TodoItem item) async {
    final index = _todos.indexWhere((element) => element.id == item.id);
    if (index == -1) {
      return;
    }
    final willComplete = !item.isCompleted;
    setState(() {
      _todos[index] = item.copyWith(
        isCompleted: willComplete,
        status: willComplete ? TodoStatus.done : TodoStatus.todo,
        completedAt: willComplete ? DateTime.now() : null,
        clearCompletedAt: !willComplete,
      );

      if (willComplete && item.recurrence != RecurrenceRule.none) {
        final baseDate = item.dueDate ?? DateTime.now();
        final nextItem = item.copyWith(
          id: '${DateTime.now().microsecondsSinceEpoch}_next',
          isCompleted: false,
          status: TodoStatus.todo,
          clearCompletedAt: true,
          dueDate: item.recurrence.nextDate(baseDate),
          clearReminderAt: true,
          reminderFired: false,
          createdAt: DateTime.now(),
          order: _nextOrder(),
          subtasks: item.subtasks
              .map((s) => s.copyWith(isCompleted: false))
              .toList(),
        );
        _todos.insert(0, nextItem);
        _showMessage('Next ${item.recurrence.label.toLowerCase()} task scheduled');
      }
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _moveStatus(TodoItem item, TodoStatus status) async {
    final index = _todos.indexWhere((element) => element.id == item.id);
    if (index == -1) {
      return;
    }
    final isDone = status == TodoStatus.done;
    setState(() {
      _todos[index] = item.copyWith(
        status: status,
        isCompleted: isDone,
        completedAt: isDone ? (item.completedAt ?? DateTime.now()) : null,
        clearCompletedAt: !isDone,
      );
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _togglePin(TodoItem item) async {
    final index = _todos.indexWhere((element) => element.id == item.id);
    if (index == -1) {
      return;
    }
    setState(() {
      _todos[index] = item.copyWith(isPinned: !item.isPinned);
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _toggleMyDay(TodoItem item) async {
    final index = _todos.indexWhere((element) => element.id == item.id);
    if (index == -1) {
      return;
    }
    setState(() {
      _todos[index] = item.copyWith(isMyDay: !item.isMyDay);
    });
    await _storage.saveTodos(_todos);
  }

  void _toggleTimeTracking(TodoItem item) {
    if (_trackingTodoId == item.id) {
      _stopwatchTimer?.cancel();
      _stopwatchTimer = null;
      setState(() => _trackingTodoId = null);
      _storage.saveTodos(_todos);
      return;
    }

    _stopwatchTimer?.cancel();
    setState(() => _trackingTodoId = item.id);
    _stopwatchTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final index = _todos.indexWhere((t) => t.id == _trackingTodoId);
      if (index == -1 || !mounted) {
        _stopwatchTimer?.cancel();
        _stopwatchTimer = null;
        return;
      }
      setState(() {
        _todos[index] = _todos[index].copyWith(
          trackedSeconds: _todos[index].trackedSeconds + 1,
        );
      });
    });
  }

  Future<void> _toggleSubtask(TodoItem item, String subtaskId) async {
    final index = _todos.indexWhere((element) => element.id == item.id);
    if (index == -1) {
      return;
    }
    final updatedSubtasks = item.subtasks.map((subtask) {
      if (subtask.id == subtaskId) {
        return subtask.copyWith(isCompleted: !subtask.isCompleted);
      }
      return subtask;
    }).toList();
    setState(() {
      _todos[index] = item.copyWith(subtasks: updatedSubtasks);
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _softDelete(TodoItem item) async {
    final index = _todos.indexWhere((element) => element.id == item.id);
    if (index == -1) {
      return;
    }
    setState(() {
      _todos[index] = item.copyWith(deletedAt: DateTime.now());
    });
    await _storage.saveTodos(_todos);
    _showMessage(
      'Moved "${item.title}" to Trash',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => _restore(item),
      ),
    );
  }

  Future<void> _bulkComplete(Set<String> ids) async {
    final now = DateTime.now();
    setState(() {
      for (var i = 0; i < _todos.length; i++) {
        if (ids.contains(_todos[i].id)) {
          _todos[i] = _todos[i].copyWith(
            isCompleted: true,
            status: TodoStatus.done,
            completedAt: _todos[i].completedAt ?? now,
          );
        }
      }
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _bulkToggleMyDay(Set<String> ids) async {
    setState(() {
      for (var i = 0; i < _todos.length; i++) {
        if (ids.contains(_todos[i].id)) {
          _todos[i] = _todos[i].copyWith(isMyDay: !_todos[i].isMyDay);
        }
      }
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _bulkDelete(Set<String> ids) async {
    final now = DateTime.now();
    setState(() {
      for (var i = 0; i < _todos.length; i++) {
        if (ids.contains(_todos[i].id)) {
          _todos[i] = _todos[i].copyWith(deletedAt: now);
        }
      }
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _restore(TodoItem item) async {
    final index = _todos.indexWhere((element) => element.id == item.id);
    if (index == -1) {
      return;
    }
    setState(() {
      _todos[index] = _todos[index].copyWith(clearDeletedAt: true);
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _deleteForever(TodoItem item) async {
    setState(() {
      _todos.removeWhere((element) => element.id == item.id);
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _emptyTrash() async {
    setState(() {
      _todos.removeWhere((element) => element.isDeleted);
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _clearCompleted() async {
    final now = DateTime.now();
    setState(() {
      for (var i = 0; i < _todos.length; i++) {
        if (!_todos[i].isDeleted && _todos[i].isCompleted) {
          _todos[i] = _todos[i].copyWith(deletedAt: now);
        }
      }
    });
    await _storage.saveTodos(_todos);
    _showMessage('Moved completed tasks to Trash');
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    final visible = _todos.where((t) => !t.isDeleted).toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) {
          return a.isPinned ? -1 : 1;
        }
        return a.order.compareTo(b.order);
      });

    if (oldIndex < 0 || oldIndex >= visible.length) {
      return;
    }
    final moved = visible.removeAt(oldIndex);
    visible.insert(newIndex, moved);

    final orderMap = <String, int>{};
    for (var i = 0; i < visible.length; i++) {
      orderMap[visible[i].id] = i;
    }

    setState(() {
      for (var i = 0; i < _todos.length; i++) {
        final newOrder = orderMap[_todos[i].id];
        if (newOrder != null) {
          _todos[i] = _todos[i].copyWith(order: newOrder);
        }
      }
    });
    await _storage.saveTodos(_todos);
  }

  Future<void> _addHabit(String title, int colorArgb) async {
    final habit = Habit(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      colorArgb: colorArgb,
      createdAt: DateTime.now(),
    );
    setState(() => _habits.insert(0, habit));
    await _saveHabitsAndSync();
  }

  Future<void> _toggleHabitToday(Habit habit) async {
    final index = _habits.indexWhere((h) => h.id == habit.id);
    if (index == -1) {
      return;
    }
    setState(() {
      _habits[index] = habit.toggleDate(DateTime.now());
    });
    await _storage.saveHabits(_habits);
  }

  Future<void> _deleteHabit(Habit habit) async {
    setState(() => _habits.removeWhere((h) => h.id == habit.id));
    await _storage.saveHabits(_habits);
  }

  Future<void> _useTemplate(TaskTemplate template) async {
    final item = template.toTodoItem(order: _nextOrder());
    setState(() => _todos.insert(0, item));
    await _saveTodosAndSync();
    _showMessage('Created task from "${template.name}"');
  }

  Future<void> _addTemplate(TaskTemplate template) async {
    setState(() => _templates.insert(0, template));
    await _saveTemplatesAndSync();
  }

  Future<void> _deleteTemplate(TaskTemplate template) async {
    setState(() => _templates.removeWhere((t) => t.id == template.id));
    await _storage.saveTemplates(_templates);
  }

  Future<void> _onPomodoroCompleted() async {
    setState(() {
      _settings = _settings.copyWith(
        completedPomodoros: _settings.completedPomodoros + 1,
      );
    });
    await _storage.saveSettings(_settings);
  }

  Future<void> _onToggleDarkMode(bool value) async {
    setState(() => _settings = _settings.copyWith(isDarkMode: value));
    await _saveSettingsAndSync();
  }

  Future<void> _onSelectAccent(String key) async {
    setState(() => _settings = _settings.copyWith(accentKey: key));
    await _storage.saveSettings(_settings);
  }

  Future<void> _onChangeLanguage(String code) async {
    setState(() => _settings = _settings.copyWith(languageCode: code));
    await _storage.saveSettings(_settings);
  }

  Future<void> _onSetPin(String? pin) async {
    setState(() {
      _settings = pin == null
          ? _settings.copyWith(clearPinCode: true)
          : _settings.copyWith(pinCode: pin);
    });
    await _storage.saveSettings(_settings);
  }

  Future<void> _onAddCustomCategory(String name, int colorArgb) async {
    final cat = CustomCategory(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      colorArgb: colorArgb,
    );
    setState(() {
      _settings = _settings.copyWith(
        customCategories: <CustomCategory>[..._settings.customCategories, cat],
      );
    });
    await _storage.saveSettings(_settings);
  }

  Future<void> _onDeleteCustomCategory(String id) async {
    setState(() {
      _settings = _settings.copyWith(
        customCategories:
            _settings.customCategories.where((c) => c.id != id).toList(),
      );
    });
    await _storage.saveSettings(_settings);
  }

  String _exportJson() => _storage.exportTodosJson(_todos);
  String _exportCsv() => _storage.exportTodosCsv(_todos);
  String _exportIcs() => _storage.exportTodosIcs(_todos);

  String? _importJson(String raw, {required bool replaceAll}) {
    try {
      final parsed = _storage.parseTodosJson(raw);
      setState(() {
        if (replaceAll) {
          _todos = parsed;
        } else {
          final existingIds = _todos.map((t) => t.id).toSet();
          for (final item in parsed) {
            if (!existingIds.contains(item.id)) {
              _todos.add(item);
            }
          }
        }
      });
      _storage.saveTodos(_todos);
      return null;
    } on FormatException catch (e) {
      return 'Invalid JSON: ${e.message}';
    } catch (_) {
      return 'Failed to parse backup JSON.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final seed = _settings.seedColor;
    return MaterialApp(
      title: 'My Tasks',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      navigatorKey: _navigatorKey,
      themeMode: _settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
      home: _isLoading
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : _isLocked && _settings.pinCode != null
              ? PinLockScreen(
                  expectedPin: _settings.pinCode!,
                  onUnlocked: () => setState(() => _isLocked = false),
                )
              : AppShell(
                  todos: _todos,
                  habits: _habits,
                  templates: _templates,
                  settings: _settings,
                  trackingTodoId: _trackingTodoId,
                  currentUser: _currentUser,
                  isSyncing: _isSyncing,
                  lastSyncedAt: _lastSyncedAt,
                  onOpenAuth: _openAuth,
                  onSyncNow: _syncToCloudIfSignedIn,
                  onSignOut: _signOut,
                  onQuickAdd: _quickAdd,
                  onOpenEditor: _openEditor,
                  onToggleTodo: _toggleTodo,
                  onTogglePin: _togglePin,
                  onToggleMyDay: _toggleMyDay,
                  onToggleTimeTracking: _toggleTimeTracking,
                  onMoveStatus: _moveStatus,
                  onToggleSubtask: _toggleSubtask,
                  onSoftDelete: _softDelete,
                  onBulkComplete: _bulkComplete,
                  onBulkToggleMyDay: _bulkToggleMyDay,
                  onBulkDelete: _bulkDelete,
                  onRestore: _restore,
                  onDeleteForever: _deleteForever,
                  onEmptyTrash: _emptyTrash,
                  onReorder: _reorder,
                  onClearCompleted: _clearCompleted,
                  onAddHabit: _addHabit,
                  onToggleHabitToday: _toggleHabitToday,
                  onDeleteHabit: _deleteHabit,
                  onUseTemplate: _useTemplate,
                  onAddTemplate: _addTemplate,
                  onDeleteTemplate: _deleteTemplate,
                  onPomodoroCompleted: _onPomodoroCompleted,
                  onToggleDarkMode: _onToggleDarkMode,
                  onSelectAccent: _onSelectAccent,
                  onChangeLanguage: _onChangeLanguage,
                  onSetPin: _onSetPin,
                  onLockNow: () => setState(() => _isLocked = true),
                  onAddCustomCategory: _onAddCustomCategory,
                  onDeleteCustomCategory: _onDeleteCustomCategory,
                  onExportJson: _exportJson,
                  onExportCsv: _exportCsv,
                  onExportIcs: _exportIcs,
                  onImportJson: _importJson,
                ),
    );
  }
}
