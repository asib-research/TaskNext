import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:task_next/app/routes/app_pages.dart';
import 'package:task_next/app/routes/app_routes.dart';
import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/core/theme/app_theme.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';
import 'package:task_next/features/todo/domain/usecases/create_todo.dart';
import 'package:task_next/features/todo/domain/usecases/delete_todo.dart';
import 'package:task_next/features/todo/domain/usecases/get_todo_by_id.dart';
import 'package:task_next/features/todo/domain/usecases/get_todos.dart';
import 'package:task_next/features/todo/domain/usecases/update_todo.dart';
import 'package:task_next/features/todo/domain/usecases/watch_todos.dart';

import '../helpers/in_memory_todo_repository.dart';

void main() {
  late InMemoryTodoRepository repository;

  final t0 = DateTime.utc(2026, 1, 1, 10);

  TodoEntity makeTodo(String id, {String title = 'Todo'}) =>
      TodoEntity.create(id: id, title: '$title $id', now: t0);

  Future<void> pumpApp(
    WidgetTester tester, {
    String initialRoute = AppRoutes.todos,
    ThemeMode themeMode = ThemeMode.light,
    Size? surfaceSize,
    double textScale = 1.0,
  }) async {
    Get.reset();
    Get.put(GetTodos(repository));
    Get.put(WatchTodos(repository));
    Get.put(GetTodoById(repository));
    Get.put(CreateTodo(repository));
    Get.put(UpdateTodo(repository));
    Get.put(DeleteTodo(repository));

    if (surfaceSize != null) {
      tester.view.physicalSize = surfaceSize;
      tester.view.devicePixelRatio = 1.0;
    }
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        initialRoute: initialRoute,
        getPages: AppPages.pages,
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    repository = InMemoryTodoRepository();
  });

  tearDown(() async {
    Get.reset();
    await repository.dispose();
  });

  group('TodoListView', () {
    testWidgets('shows empty state with create action', (tester) async {
      await pumpApp(tester);

      expect(find.text('No tasks yet'), findsOneWidget);
      expect(find.text('Add task'), findsWidgets);
    });

    testWidgets('renders persisted todos and toggles completion', (
      tester,
    ) async {
      repository.seed(makeTodo('a', title: 'Write tests'));
      await pumpApp(tester);

      expect(find.text('Write tests a'), findsOneWidget);

      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();

      expect((await repository.getById('a')).isCompleted, isTrue);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    });

    testWidgets('shows error state and retries successfully', (tester) async {
      repository.getAllError = const StorageFailure('read failed');
      await pumpApp(tester);

      expect(find.text('read failed'), findsOneWidget);

      repository.getAllError = null;
      repository.seed(makeTodo('r'));
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Todo r'), findsOneWidget);
    });

    testWidgets('delete requires confirmation then removes the todo', (
      tester,
    ) async {
      repository.seed(makeTodo('d', title: 'Delete me'));
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(find.text('Delete task'), findsOneWidget);

      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('Delete me d'), findsNothing);
      expect((await repository.getAll()), isEmpty);
    });

    testWidgets('navigates to add screen via FAB', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text('New task'), findsOneWidget);
      expect(find.text('Create task'), findsOneWidget);
    });
  });

  group('AddTodoView', () {
    testWidgets('creates a todo end-to-end', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).first,
        '  Buy groceries  ',
      );
      await tester.enterText(find.byType(TextFormField).last, 'Milk and eggs');
      await tester.tap(find.text('Create task'));
      await tester.pumpAndSettle();

      final todos = await repository.getAll();
      expect(todos.single.title, 'Buy groceries');
      expect(todos.single.description, 'Milk and eggs');
      // Successful submit navigates back to the list.
      expect(find.text('No tasks yet'), findsNothing);
      expect(find.text('Buy groceries'), findsOneWidget);
    });

    testWidgets('shows validation error for empty title', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create task'));
      await tester.pumpAndSettle();

      expect(find.text('Title is required'), findsOneWidget);
      expect((await repository.getAll()), isEmpty);
    });

    testWidgets('warns before discarding unsaved changes', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Draft');
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text('Discard changes?'), findsOneWidget);

      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsNothing);
    });

    testWidgets('allows back navigation when form is clean', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text('New task'), findsNothing);
      expect(find.text('No tasks yet'), findsOneWidget);
    });
  });

  group('UpdateTodoView', () {
    testWidgets('loads and saves changes to an existing todo', (tester) async {
      repository.seed(
        makeTodo('u1', title: 'Old title').copyWith(description: 'notes'),
      );
      await pumpApp(tester, initialRoute: AppRoutes.updateTodoPath('u1'));
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        'Old title u1',
      );

      await tester.enterText(find.byType(TextFormField).first, 'New title');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      final saved = await repository.getById('u1');
      expect(saved.title, 'New title');
      expect(saved.description, 'notes');
      expect(find.text('New title'), findsWidgets);
    });

    testWidgets('shows unavailable state for missing record', (tester) async {
      await pumpApp(tester, initialRoute: AppRoutes.updateTodoPath('missing'));
      await tester.pumpAndSettle();

      expect(find.text('Task unavailable'), findsOneWidget);
      expect(find.text('Todo not found'), findsOneWidget);
    });

    testWidgets('unchanged submit navigates back without writing', (
      tester,
    ) async {
      repository.seed(makeTodo('u2', title: 'Static'));
      await pumpApp(tester, initialRoute: AppRoutes.updateTodoPath('u2'));
      await tester.pumpAndSettle();

      final before = repository.updateCallCount;
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(repository.updateCallCount, before);
      expect(find.text('No tasks yet'), findsNothing);
      expect(find.text('Static u2'), findsOneWidget);
    });
  });

  group('Responsive and theme coverage', () {
    const sizes = [
      Size(320, 568),
      Size(390, 844),
      Size(600, 960),
      Size(768, 1024),
      Size(1024, 768),
    ];

    for (final size in sizes) {
      testWidgets('list renders without overflow at ${size.width}x'
          '${size.height}', (tester) async {
        repository.seed(
          makeTodo(
            'w',
            title:
                'A reasonably long task title '
                'that should wrap nicely',
          ),
        );
        await pumpApp(tester, surfaceSize: size);
        expect(tester.takeException(), isNull);
        expect(
          find.textContaining('A reasonably long task title'),
          findsOneWidget,
        );
      });
    }

    testWidgets('form renders without overflow on tablet landscape', (
      tester,
    ) async {
      repository.seed(makeTodo('t', title: 'Tablet task'));
      await pumpApp(
        tester,
        initialRoute: AppRoutes.updateTodoPath('t'),
        surfaceSize: const Size(1024, 768),
        textScale: 1.3,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Save changes'), findsOneWidget);
    });

    testWidgets('dark theme renders list and form', (tester) async {
      repository.seed(makeTodo('d', title: 'Dark mode task'));
      await pumpApp(tester, themeMode: ThemeMode.dark);
      expect(tester.takeException(), isNull);
      expect(find.text('Dark mode task d'), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
