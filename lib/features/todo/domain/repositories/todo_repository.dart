import '../../../../core/errors/failures.dart';
import '../entities/todo_entity.dart';

/// Contract for todo persistence. Implementations must throw typed
/// [Failure] subtypes ([ValidationFailure], [NotFoundFailure],
/// [StorageFailure]) rather than leaking storage exceptions.
abstract interface class TodoRepository {
  /// Returns all todos sorted by [compareTodoEntities] ordering.
  Future<List<TodoEntity>> getAll();

  /// Emits the full todo list whenever persisted data changes.
  Stream<List<TodoEntity>> watchAll();

  /// Returns the todo with [id]. Throws [NotFoundFailure] if absent.
  Future<TodoEntity> getById(String id);

  /// Persists a new todo. Throws [StorageFailure] on write errors.
  Future<TodoEntity> create(TodoEntity todo);

  /// Replaces an existing todo. Throws [NotFoundFailure] if absent and
  /// [StorageFailure] on write errors.
  Future<TodoEntity> update(TodoEntity todo);

  /// Deletes the todo with [id]. Throws [NotFoundFailure] if absent and
  /// [StorageFailure] on write errors.
  Future<void> delete(String id);
}
