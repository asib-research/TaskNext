import 'package:get/get.dart';

import '../../domain/usecases/delete_todo.dart';
import '../../domain/usecases/get_todos.dart';
import '../../domain/usecases/update_todo.dart';
import '../../domain/usecases/watch_todos.dart';
import '../viewmodels/todo_list_viewmodel.dart';

class TodoListBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(
      TodoListViewModel(
        getTodos: Get.find<GetTodos>(),
        watchTodos: Get.find<WatchTodos>(),
        updateTodo: Get.find<UpdateTodo>(),
        deleteTodo: Get.find<DeleteTodo>(),
      ),
    );
  }
}
