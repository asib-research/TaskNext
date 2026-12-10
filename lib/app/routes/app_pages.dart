import 'package:get/get.dart';

import '../../../features/todo/presentation/bindings/todo_form_binding.dart';
import '../../../features/todo/presentation/bindings/todo_list_binding.dart';
import '../../../features/todo/presentation/views/add_todo/add_todo_view.dart';
import '../../../features/todo/presentation/views/todo_list/todo_list_view.dart';
import '../../../features/todo/presentation/views/update_todo/update_todo_view.dart';
import 'app_routes.dart';

abstract final class AppPages {
  static final List<GetPage> pages = [
    GetPage(
      name: AppRoutes.todos,
      page: () => const TodoListView(),
      binding: TodoListBinding(),
    ),
    GetPage(
      name: AppRoutes.addTodo,
      page: () => const AddTodoView(),
      binding: TodoFormBinding(),
    ),
    GetPage(
      name: AppRoutes.updateTodo,
      page: () => const UpdateTodoView(),
      binding: TodoFormBinding(),
    ),
  ];
}
