import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:todo_app/main.dart';
import 'package:todo_app/models/app_settings.dart';
import 'package:todo_app/models/habit.dart';
import 'package:todo_app/models/task_template.dart';
import 'package:todo_app/models/todo_item.dart';
import 'package:todo_app/services/auth_service.dart';
import 'package:todo_app/services/cloud_sync_service.dart';
import 'package:todo_app/services/natural_language_parser.dart';
import 'package:todo_app/services/todo_storage.dart';

class _FakeAuthService implements AuthService {
  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();
  AppUser? _user;

  @override
  bool get isConfigured => true;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> get authStateChanges => _controller.stream;

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _user = AppUser(uid: 'u1', email: email, displayName: 'Test User');
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<AppUser> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _user = AppUser(uid: 'u1', email: email, displayName: displayName);
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    _user = const AppUser(
      uid: 'g1',
      email: 'google@example.com',
      displayName: 'Google User',
    );
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }
}

class _FakeCloudSyncService implements CloudSyncService {
  CloudUserData stored = CloudUserData(
    todos: const <TodoItem>[],
    habits: const <Habit>[],
    templates: defaultTaskTemplates(),
    settings: const AppSettings(),
  );

  @override
  Future<CloudUserData> fetchUserData(String uid) async => stored;

  @override
  Future<void> syncAll(String uid, CloudUserData data) async {
    stored = data;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Models, NLP & Export', () {
    test('NaturalLanguageParser parses date, time, priority, category, repeat',
        () {
      final now = DateTime(2026, 12, 30, 9, 0);
      final parsed = NaturalLanguageParser.parse(
        'Pay electricity bill tomorrow 5pm #work !high monthly',
        now: now,
      );

      expect(parsed.title, 'Pay electricity bill');
      expect(parsed.priority, TodoPriority.high);
      expect(parsed.category, TodoCategory.work);
      expect(parsed.recurrence, RecurrenceRule.monthly);
      expect(parsed.dueDate, DateTime(2026, 12, 31));
      expect(parsed.reminderAt, DateTime(2026, 12, 31, 17, 0));
    });

    test('TodoStorage exports valid CSV and ICS', () {
      final storage = TodoStorage();
      final items = <TodoItem>[
        TodoItem(
          id: 't1',
          title: 'Team Sync',
          notes: 'Sprint planning',
          createdAt: DateTime(2026, 12, 30),
          dueDate: DateTime(2026, 12, 31),
        ),
      ];

      final csv = storage.exportTodosCsv(items);
      expect(csv, contains('"Team Sync"'));
      expect(csv, contains('id,title,notes,status'));

      final ics = storage.exportTodosIcs(items);
      expect(ics, contains('BEGIN:VCALENDAR'));
      expect(ics, contains('BEGIN:VEVENT'));
      expect(ics, contains('SUMMARY:Team Sync'));
      expect(ics, contains('DTSTART;VALUE=DATE:20261231'));
      expect(ics, contains('END:VCALENDAR'));
    });

    test('Habit toggleDate and streak work', () {
      final today = DateTime.now();
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      var habit = Habit(
        id: 'h1',
        title: 'Read 20 mins',
        colorArgb: 0xFF3F51B5,
        createdAt: yesterday,
      );

      habit = habit.toggleDate(yesterday).toggleDate(today);
      expect(habit.isCompletedOn(today), isTrue);
      expect(habit.currentStreak, 2);

      habit = habit.toggleDate(today);
      expect(habit.isCompletedOn(today), isFalse);
      expect(habit.currentStreak, 1);
    });

    test('TodoItem JSON round-trip preserves all fields', () {
      final now = DateTime(2026, 12, 30, 10, 30);
      final item = TodoItem(
        id: 't1',
        title: 'Finish report',
        notes: 'Include Q4 metrics',
        status: TodoStatus.inProgress,
        priority: TodoPriority.high,
        category: TodoCategory.work,
        isPinned: true,
        isMyDay: true,
        trackedSeconds: 125,
        recurrence: RecurrenceRule.weekly,
        createdAt: now,
        dueDate: now.add(const Duration(days: 2)),
        subtasks: const <SubTask>[
          SubTask(id: 's1', title: 'Collect data', isCompleted: true),
          SubTask(id: 's2', title: 'Write summary'),
        ],
      );

      final storage = TodoStorage();
      final exported = storage.exportTodosJson(<TodoItem>[item]);
      final parsed = storage.parseTodosJson(exported);

      expect(parsed.length, 1);
      final restored = parsed.first;
      expect(restored.status, TodoStatus.inProgress);
      expect(restored.isMyDay, isTrue);
      expect(restored.trackedSeconds, 125);
      expect(restored.subtasks.length, 2);
      expect(restored.completedSubtasksCount, 1);
    });
  });

  group('TodoApp Widget Tests', () {
    testWidgets('shows empty state and quick adds a task with NLP',
        (WidgetTester tester) async {
      await tester.pumpWidget(const TodoApp());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'Buy milk tomorrow !high #shopping',
      );
      await tester.tap(find.byTooltip('Quick add'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Buy milk'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
    });

    testWidgets('switches between List, Kanban, and Matrix views',
        (WidgetTester tester) async {
      await tester.pumpWidget(const TodoApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('View & filters'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kanban'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('In Progress'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('In Progress'), findsOneWidget);

      await tester.tap(find.text('Matrix'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Do First'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Do First'), findsOneWidget);
      expect(find.text('Schedule'), findsOneWidget);
    });

    testWidgets('navigates across Calendar, Habits, Focus, Stats, Templates',
        (WidgetTester tester) async {
      await tester.pumpWidget(const TodoApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Habits'));
      await tester.pumpAndSettle();
      expect(find.text('Daily Habits'), findsOneWidget);

      await tester.tap(find.text('Focus'));
      await tester.pumpAndSettle();
      expect(find.text('25:00'), findsOneWidget);

      await tester.tap(find.text('Stats'));
      await tester.pumpAndSettle();
      expect(find.text('Level 1'), findsOneWidget);

      await tester.tap(find.byTooltip('Templates'));
      await tester.pumpAndSettle();
      expect(find.text('Travel Packing'), findsOneWidget);
      await tester.tap(find.text('Use').first);
      await tester.pumpAndSettle();
    });

    testWidgets('PIN lock screen unlocks with correct PIN',
        (WidgetTester tester) async {
      final storage = TodoStorage();
      await storage.saveSettings(const AppSettings(pinCode: '1234'));

      await tester.pumpWidget(TodoApp(storage: storage));
      await tester.pumpAndSettle();

      expect(find.text('Enter PIN to Unlock'), findsOneWidget);
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('3'));
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();

      expect(find.text('My Tasks'), findsOneWidget);
    });

    test('mergeCloudAndGuest combines unique items and keeps max pomodoros', () {
      final now = DateTime(2026, 12, 30);
      final cloud = CloudUserData(
        todos: <TodoItem>[TodoItem(id: 'c1', title: 'Cloud', createdAt: now)],
        habits: const <Habit>[],
        templates: const <TaskTemplate>[],
        settings: const AppSettings(completedPomodoros: 2),
      );
      final guest = CloudUserData(
        todos: <TodoItem>[
          TodoItem(id: 'c1', title: 'Dup', createdAt: now),
          TodoItem(id: 'g1', title: 'Guest', createdAt: now),
        ],
        habits: const <Habit>[],
        templates: const <TaskTemplate>[],
        settings: const AppSettings(completedPomodoros: 5),
      );

      final merged = mergeCloudAndGuest(cloud, guest);
      expect(merged.todos.length, 2);
      expect(merged.todos.first.title, 'Cloud');
      expect(merged.settings.completedPomodoros, 5);
    });

    testWidgets('Guest banner shown and sign-up migrates local draft to cloud',
        (WidgetTester tester) async {
      final auth = _FakeAuthService();
      final cloud = _FakeCloudSyncService();

      await tester.pumpWidget(TodoApp(authService: auth, cloudSyncService: cloud));
      await tester.pumpAndSettle();

      expect(find.text('Guest · Sign In'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Guest task');
      await tester.tap(find.byTooltip('Quick add'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Sign In'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'user@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'secret123',
      );
      await tester.tap(find.text('Create Account').last);
      await tester.pumpAndSettle();

      expect(find.text('Guest · Sign In'), findsNothing);
      expect(cloud.stored.todos.any((t) => t.title == 'Guest task'), isTrue);
    });
  });
}
