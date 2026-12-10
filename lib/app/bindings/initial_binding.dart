import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import '../../features/todo/data/datasources/todo_local_data_source.dart';
import '../../features/todo/data/repositories/todo_repository_impl.dart';
import '../../features/todo/domain/repositories/todo_repository.dart';
import '../../features/todo/domain/usecases/create_todo.dart';
import '../../features/todo/domain/usecases/delete_todo.dart';
import '../../features/todo/domain/usecases/get_todo_by_id.dart';
import '../../features/todo/domain/usecases/get_todos.dart';
import '../../features/todo/domain/usecases/update_todo.dart';
import '../../features/todo/domain/usecases/watch_todos.dart';

/// Application-scoped dependency graph:
/// AppDatabase → TodoLocalDataSource → TodoRepository → use cases.
/// ViewModels are registered by route bindings, not here.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => TodoLocalDataSource(AppDatabase.todos));
    Get.lazyPut<TodoRepository>(
      () => TodoRepositoryImpl(Get.find<TodoLocalDataSource>()),
    );
    Get.lazyPut(() => GetTodos(Get.find<TodoRepository>()));
    Get.lazyPut(() => WatchTodos(Get.find<TodoRepository>()));
    Get.lazyPut(() => GetTodoById(Get.find<TodoRepository>()));
    Get.lazyPut(() => CreateTodo(Get.find<TodoRepository>()));
    Get.lazyPut(() => UpdateTodo(Get.find<TodoRepository>()));
    Get.lazyPut(() => DeleteTodo(Get.find<TodoRepository>()));
  }
}
