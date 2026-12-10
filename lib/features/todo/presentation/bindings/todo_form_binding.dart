import 'package:get/get.dart';

import '../../domain/usecases/create_todo.dart';
import '../../domain/usecases/get_todo_by_id.dart';
import '../../domain/usecases/update_todo.dart';
import '../viewmodels/todo_form_viewmodel.dart';

class TodoFormBinding extends Bindings {
  TodoFormBinding({this.todoId});

  final String? todoId;

  @override
  void dependencies() {
    Get.put(
      TodoFormViewModel(
        todoId: todoId ?? Get.parameters['id'],
        createTodo: Get.find<CreateTodo>(),
        updateTodo: Get.find<UpdateTodo>(),
        getTodoById: Get.find<GetTodoById>(),
      ),
    );
  }
}
