import 'dart:async';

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
import 'package:task_next/features/todo/presentation/widgets/todo_card.dart';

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

    testWidgets('stream failure surfaces error state and retry recovers', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.text('No tasks yet'), findsOneWidget);

      // Emit through the repository stream while a record is written so
      // the live subscription (not the initial read) reports the error.
      repository.streamError = StateError('stream broke');
      repository.seed(makeTodo('x', title: 'Streamed'));
      await tester.pumpAndSettle();

      expect(find.text('Failed to load todos'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      repository.streamError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Streamed x'), findsOneWidget);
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

    testWidgets('empty-state action navigates to add screen', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Add task').first);
      await tester.pumpAndSettle();

      expect(find.text('New task'), findsOneWidget);
    });

    testWidgets('renders multiple records in deterministic order', (
      tester,
    ) async {
      repository.seed(makeTodo('b', title: 'Second'));
      repository.seed(makeTodo('a', title: 'First'));
      await pumpApp(tester);

      final titles = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .where((s) => s.startsWith('First') || s.startsWith('Second'))
          .toList();
      expect(titles, ['First a', 'Second b']);
    });

    testWidgets('delete cancellation keeps the record', (tester) async {
      repository.seed(makeTodo('d', title: 'Keep me'));
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Keep me d'), findsOneWidget);
      expect((await repository.getById('d')), isNotNull);
    });

    testWidgets('failed deletion shows error snackbar and keeps record', (
      tester,
    ) async {
      repository.seed(makeTodo('d', title: 'Fragile'));
      await pumpApp(tester);

      repository.deleteError = const StorageFailure('disk full');
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('disk full'), findsOneWidget);
      expect(find.text('Fragile d'), findsOneWidget);
      expect((await repository.getById('d')), isNotNull);
    });

    testWidgets('failed completion toggle shows error snackbar', (
      tester,
    ) async {
      repository.seed(makeTodo('t', title: 'Toggle fail'));
      await pumpApp(tester);

      repository.updateError = const StorageFailure('write failed');
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      expect(find.text('write failed'), findsOneWidget);
      expect((await repository.getById('t')).isCompleted, isFalse);
    });

    testWidgets('edit action navigates to the update screen', (tester) async {
      repository.seed(makeTodo('e', title: 'Edit target'));
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsOneWidget);
    });

    testWidgets('tapping card body navigates to update screen', (tester) async {
      repository.seed(makeTodo('e2', title: 'Body tap'));
      await pumpApp(tester);

      await tester.tap(find.text('Body tap e2'));
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsOneWidget);
    });

    testWidgets('deleting the last record restores the empty state', (
      tester,
    ) async {
      repository.seed(makeTodo('only', title: 'Last one'));
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('No tasks yet'), findsOneWidget);
      expect(find.byType(TodoCard), findsNothing);
    });

    testWidgets('pending mutation disables that card only', (tester) async {
      repository.seed(makeTodo('p1', title: 'Pending'));
      repository.seed(makeTodo('p2', title: 'Free'));
      final gated = _GatedUpdateRepository(repository);
      Get.reset();
      Get.put(GetTodos(gated));
      Get.put(WatchTodos(gated));
      Get.put(GetTodoById(gated));
      Get.put(CreateTodo(gated));
      Get.put(UpdateTodo(gated));
      Get.put(DeleteTodo(gated));
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.todos,
          getPages: AppPages.pages,
        ),
      );
      await tester.pumpAndSettle();

      // Tap the first card's checkbox to start a gated update.
      await tester.tap(find.byType(Checkbox).first);
      await tester.pump();

      final checkboxes = tester.widgetList<Checkbox>(find.byType(Checkbox));
      final pendingStates = checkboxes.map((c) => c.onChanged == null).toList();
      expect(pendingStates, contains(true));
      expect(pendingStates, contains(false));

      gated.release();
      await tester.pumpAndSettle();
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

    testWidgets('shows live character counters', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text('0/100'), findsOneWidget);
      expect(find.text('0/500'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'abc');
      await tester.pump();
      expect(find.text('3/100'), findsOneWidget);
    });

    testWidgets('counts emoji as single grapheme clusters', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '🎉🎉');
      await tester.pump();
      expect(find.text('2/100'), findsOneWidget);
    });

    testWidgets('warns on over-limit title without persisting', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'x' * 101);
      await tester.tap(find.text('Create task'));
      await tester.pumpAndSettle();

      expect(find.textContaining('100'), findsWidgets);
      expect((await repository.getAll()), isEmpty);
    });

    testWidgets('failed submission preserves input and allows retry', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Retry task');
      repository.createError = const StorageFailure('write failed');
      await tester.tap(find.text('Create task'));
      await tester.pumpAndSettle();

      expect(find.text('write failed'), findsOneWidget);
      expect(find.text('New task'), findsOneWidget); // still on form
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        'Retry task',
      );

      repository.createError = null;
      await tester.tap(find.text('Create task'));
      await tester.pumpAndSettle();
      expect((await repository.getAll()).single.title, 'Retry task');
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

    testWidgets('cancelling the discard dialog keeps the draft', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Keep draft');
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Still on the form with the draft intact.
      expect(find.text('New task'), findsOneWidget);
      expect(find.text('Keep draft'), findsOneWidget);
      expect((await repository.getAll()), isEmpty);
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

    testWidgets('toggles completion and clears description', (tester) async {
      repository.seed(
        makeTodo('u3', title: 'Editable').copyWith(description: 'old notes'),
      );
      await pumpApp(tester, initialRoute: AppRoutes.updateTodoPath('u3'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(CheckboxListTile));
      await tester.enterText(find.byType(TextFormField).last, '   ');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      final saved = await repository.getById('u3');
      expect(saved.isCompleted, isTrue);
      expect(saved.description, isNull);
      expect(saved.title, 'Editable u3');
    });

    testWidgets('failed update preserves input and allows retry', (
      tester,
    ) async {
      repository.seed(makeTodo('u4', title: 'Before'));
      await pumpApp(tester, initialRoute: AppRoutes.updateTodoPath('u4'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'After');
      repository.updateError = const StorageFailure('update failed');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(find.text('update failed'), findsOneWidget);
      expect(find.text('Edit task'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        'After',
      );

      repository.updateError = null;
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect((await repository.getById('u4')).title, 'After');
    });

    testWidgets('warns before discarding unsaved update changes', (
      tester,
    ) async {
      repository.seed(makeTodo('u5', title: 'Dirty'));
      await pumpApp(tester);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Edit task'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Changed');
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Edit task'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Dirty u5'), findsOneWidget);
    });
  });

  group('Responsive and theme coverage', () {
    const sizes = [
      Size(320, 568),
      Size(360, 640),
      Size(390, 844),
      Size(412, 915),
      Size(599, 800), // last compact logical width
      Size(600, 960), // first medium logical width
      Size(768, 1024),
      Size(839, 1024), // last medium logical width
      Size(840, 1024), // first expanded logical width
      Size(1024, 768),
      Size(1280, 800),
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

    testWidgets('list renders without overflow in phone landscape', (
      tester,
    ) async {
      repository.seed(makeTodo('l', title: 'Landscape task'));
      await pumpApp(tester, surfaceSize: const Size(568, 320));
      expect(tester.takeException(), isNull);
      expect(find.text('Landscape task l'), findsOneWidget);
    });

    testWidgets('form renders at maximum text scale without overflow', (
      tester,
    ) async {
      repository.seed(makeTodo('ts', title: 'Scaled task'));
      await pumpApp(
        tester,
        initialRoute: AppRoutes.updateTodoPath('ts'),
        surfaceSize: const Size(360, 640),
        textScale: 2.0,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Save changes'), findsOneWidget);
    });

    testWidgets('system theme follows platform brightness', (tester) async {
      repository.seed(makeTodo('sys', title: 'System theme task'));
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpApp(tester, themeMode: ThemeMode.system);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('System theme task sys'), findsOneWidget);
      final context = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(context).brightness, Brightness.dark);
    });

    testWidgets('form bottom padding grows with keyboard insets', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      final scroll = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      final closedPadding = (scroll.padding! as EdgeInsets).bottom;

      // viewInsets are physical pixels; MediaQuery reports logical pixels.
      final dpr = tester.view.devicePixelRatio;
      tester.view.viewInsets = FakeViewPadding(bottom: 300 * dpr);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      final openScroll = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      final openPadding = (openScroll.padding! as EdgeInsets).bottom;
      expect(openPadding, greaterThan(closedPadding));
      expect(openPadding, closeTo(closedPadding + 300, 0.01));
      expect(tester.takeException(), isNull);
    });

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

/// Delegates to [InMemoryTodoRepository] but holds update calls until
/// [release] is invoked, enabling pending-state widget assertions.
class _GatedUpdateRepository extends InMemoryTodoRepository {
  _GatedUpdateRepository(this._inner);

  final InMemoryTodoRepository _inner;
  final Completer<void> _gate = Completer<void>();

  void release() => _gate.complete();

  @override
  Future<TodoEntity> update(TodoEntity todo) async {
    await _gate.future;
    return _inner.update(todo);
  }

  @override
  Future<List<TodoEntity>> getAll() => _inner.getAll();

  @override
  Stream<List<TodoEntity>> watchAll() => _inner.watchAll();

  @override
  Future<TodoEntity> getById(String id) => _inner.getById(id);

  @override
  Future<TodoEntity> create(TodoEntity todo) => _inner.create(todo);

  @override
  Future<void> delete(String id) => _inner.delete(id);
}
