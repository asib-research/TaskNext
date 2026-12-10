import 'package:get/get.dart';

import '../../domain/usecases/create_todo.dart';
import '../../domain/usecases/get_todo_by_id.dart';
import '../../domain/usecases/update_todo.dart';
import '../viewmodels/todo_form_viewmodel.dart';

/// Route-scoped binding for the add/update todo form. A non-null `id` route
/// parameter selects update mode; its absence selects add mode. Each route
/// instance gets an isolated [TodoFormViewModel]. [todoId] may be passed
/// explicitly for tests; production routes rely on `Get.parameters`.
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
