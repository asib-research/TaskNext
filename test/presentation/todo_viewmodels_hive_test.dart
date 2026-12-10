import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/database/app_database.dart';
import 'package:task_next/features/todo/data/datasources/todo_local_data_source.dart';
import 'package:task_next/features/todo/data/repositories/todo_repository_impl.dart';
import 'package:task_next/features/todo/domain/usecases/create_todo.dart';
import 'package:task_next/features/todo/domain/usecases/delete_todo.dart';
import 'package:task_next/features/todo/domain/usecases/get_todo_by_id.dart';
import 'package:task_next/features/todo/domain/usecases/get_todos.dart';
import 'package:task_next/features/todo/domain/usecases/update_todo.dart';
import 'package:task_next/features/todo/domain/usecases/watch_todos.dart';
import 'package:task_next/features/todo/presentation/viewmodels/todo_form_viewmodel.dart';
import 'package:task_next/features/todo/presentation/viewmodels/todo_list_viewmodel.dart';

/// End-to-end verification: ViewModels wired to the real Hive CE stack.
void main() {
  late Directory tempDir;
  late TodoListViewModel listVm;
  late TodoFormViewModel formVm;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tasknext_e2e_test_');
    await AppDatabase.initialize(path: tempDir.path);

    final repository = TodoRepositoryImpl(
      TodoLocalDataSource(AppDatabase.todos),
    );
    listVm = TodoListViewModel(
      getTodos: GetTodos(repository),
      watchTodos: WatchTodos(repository),
      updateTodo: UpdateTodo(repository),
      deleteTodo: DeleteTodo(repository),
    )..onInit();
    formVm = TodoFormViewModel(
      createTodo: CreateTodo(repository),
      updateTodo: UpdateTodo(repository),
      getTodoById: GetTodoById(repository),
    )..onInit();
  });

  tearDown(() async {
    listVm.onClose();
    formVm.onClose();
    await AppDatabase.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('form submission persists and the list observes it', () async {
    await pumpEventQueue();

    formVm.updateTitle('Write report');
    formVm.updateDescription('Q3 summary');
    expect(await formVm.submit(), isTrue);
    await pumpEventQueue();

    expect(listVm.state.value.todos, hasLength(1));
    expect(listVm.state.value.todos.single.title, 'Write report');

    // Verify actual persistence, not just reactive state.
    final box = AppDatabase.todos;
    expect(box.length, 1);
    expect(box.values.single.title, 'Write report');
  });

  test('list toggle and delete round-trip through Hive', () async {
    await pumpEventQueue();
    formVm.updateTitle('Toggle me');
    await formVm.submit();
    await pumpEventQueue();

    final todo = listVm.state.value.todos.single;
    expect(await listVm.toggleCompletion(todo), isTrue);
    await pumpEventQueue();
    expect(listVm.state.value.todos.single.isCompleted, isTrue);

    expect(await listVm.deleteTodo(todo.id), isTrue);
    await pumpEventQueue();
    expect(listVm.state.value.isEmpty, isTrue);
    expect(AppDatabase.todos.isEmpty, isTrue);
  });

  test('update form edits an existing persisted todo', () async {
    await pumpEventQueue();
    formVm.updateTitle('Draft');
    await formVm.submit();
    await pumpEventQueue();

    final id = listVm.state.value.todos.single.id;
    final updateVm = TodoFormViewModel(
      createTodo: CreateTodo(
        TodoRepositoryImpl(TodoLocalDataSource(AppDatabase.todos)),
      ),
      updateTodo: UpdateTodo(
        TodoRepositoryImpl(TodoLocalDataSource(AppDatabase.todos)),
      ),
      getTodoById: GetTodoById(
        TodoRepositoryImpl(TodoLocalDataSource(AppDatabase.todos)),
      ),
      todoId: id,
    )..onInit();
    addTearDown(updateVm.onClose);
    await pumpEventQueue();

    expect(updateVm.state.value.title, 'Draft');
    updateVm.updateTitle('Final');
    updateVm.setCompleted(true);
    expect(await updateVm.submit(), isTrue);
    await pumpEventQueue();

    final saved = AppDatabase.todos.get(id)!;
    expect(saved.title, 'Final');
    expect(saved.isCompleted, isTrue);
    expect(listVm.state.value.todos.single.title, 'Final');
  });
}
