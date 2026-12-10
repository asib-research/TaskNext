import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

class GetTodos {
  const GetTodos(this._repository);

  final TodoRepository _repository;

  Future<List<TodoEntity>> call() async {
    final todos = await _repository.getAll();
    return List<TodoEntity>.of(todos)..sort(compareTodoEntities);
  }
}
