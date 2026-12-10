import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

/// Streams the authoritative todo list whenever persisted data changes.
class WatchTodos {
  const WatchTodos(this._repository);

  final TodoRepository _repository;

  Stream<List<TodoEntity>> call() => _repository.watchAll();
}
