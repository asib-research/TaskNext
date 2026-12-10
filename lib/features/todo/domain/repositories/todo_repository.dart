import '../entities/todo_entity.dart';

abstract interface class TodoRepository {
  Future<List<TodoEntity>> getAll();

  Stream<List<TodoEntity>> watchAll();

  Future<TodoEntity> getById(String id);

  Future<TodoEntity> create(TodoEntity todo);

  Future<TodoEntity> update(TodoEntity todo);

  Future<void> delete(String id);
}
