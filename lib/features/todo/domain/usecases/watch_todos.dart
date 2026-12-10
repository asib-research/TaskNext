import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

class WatchTodos {
  const WatchTodos(this._repository);

  final TodoRepository _repository;

  Stream<List<TodoEntity>> call() => _repository.watchAll();
}
