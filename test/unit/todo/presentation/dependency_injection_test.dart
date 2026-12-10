import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:task_next/app/bindings/initial_binding.dart';
import 'package:task_next/core/database/app_database.dart';
import 'package:task_next/features/todo/data/repositories/todo_repository_impl.dart';
import 'package:task_next/features/todo/domain/repositories/todo_repository.dart';
import 'package:task_next/features/todo/domain/usecases/create_todo.dart';
import 'package:task_next/features/todo/domain/usecases/get_todos.dart';
import 'package:task_next/features/todo/presentation/bindings/todo_form_binding.dart';
import 'package:task_next/features/todo/presentation/bindings/todo_list_binding.dart';
import 'package:task_next/features/todo/presentation/viewmodels/todo_form_viewmodel.dart';
import 'package:task_next/features/todo/presentation/viewmodels/todo_list_viewmodel.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    Get.reset();
    tempDir = await Directory.systemTemp.createTemp('tasknext_di_test_');
    await AppDatabase.initialize(path: tempDir.path);
  });

  tearDown(() async {
    Get.reset();
    await AppDatabase.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  group('InitialBinding dependency graph', () {
    test('registers the full graph with lazy singletons', () {
      InitialBinding().dependencies();

      expect(Get.isRegistered<TodoRepository>(), isTrue);
      // lazyPut: nothing instantiated until first find.
      expect(
        identical(Get.find<TodoRepository>(), Get.find<TodoRepository>()),
        isTrue,
        reason: 'repository must be a single shared instance',
      );
      expect(Get.find<TodoRepository>(), isA<TodoRepositoryImpl>());
      expect(Get.isRegistered<GetTodos>(), isTrue);
      expect(Get.isRegistered<CreateTodo>(), isTrue);
    });
  });

  group('Route bindings', () {
    test('TodoListBinding resolves a working view model', () async {
      InitialBinding().dependencies();
      TodoListBinding().dependencies();

      final vm = Get.find<TodoListViewModel>();
      expect(vm, isA<TodoListViewModel>());
      await pumpEventQueue();
      expect(vm.state.value.status.name, isNotEmpty);
    });

    test('TodoFormBinding creates isolated add/update instances', () {
      InitialBinding().dependencies();

      TodoFormBinding().dependencies();
      final addVm = Get.find<TodoFormViewModel>();
      expect(addVm.isUpdate, isFalse);

      Get.delete<TodoFormViewModel>();
      TodoFormBinding(todoId: 'todo-1').dependencies();
      final updateVm = Get.find<TodoFormViewModel>();
      expect(updateVm.isUpdate, isTrue);

      expect(identical(addVm, updateVm), isFalse);
    });

    test('deleting a route binding disposes its view model', () {
      InitialBinding().dependencies();
      TodoFormBinding().dependencies();
      final vm = Get.find<TodoFormViewModel>();

      Get.delete<TodoFormViewModel>();

      expect(Get.isRegistered<TodoFormViewModel>(), isFalse);
      expect(vm.isClosed, isTrue);
    });
  });
}
