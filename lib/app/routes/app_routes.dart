abstract final class AppRoutes {
  static const String todos = '/todos';
  static const String addTodo = '/todos/add';
  static const String updateTodo = '/todos/update/:id';

  static String updateTodoPath(String id) => '/todos/update/$id';
}
