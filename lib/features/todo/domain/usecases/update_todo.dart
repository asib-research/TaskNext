import '../../../../core/errors/failures.dart';
import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

/// Applies todo updates. Calls are serialized through an internal queue so
/// concurrent read-modify-write cycles cannot interleave and lose updates.
/// [UpdateTodo] instances are application-scoped, so all update paths
/// (form submissions and completion toggles) share the same queue.
class UpdateTodo {
  UpdateTodo(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final TodoRepository _repository;
  final DateTime Function() _now;
  Future<void> _tail = Future<void>.value();

  Future<TodoEntity> call({
    required String id,
    String? title,
    Object? description = todoFieldUnset,
    bool? isCompleted,
  }) {
    final result = _tail.then(
      (_) => _perform(
        id: id,
        title: title,
        description: description,
        isCompleted: isCompleted,
      ),
    );
    _tail = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<TodoEntity> _perform({
    required String id,
    String? title,
    required Object? description,
    bool? isCompleted,
  }) async {
    if (id.trim().isEmpty) {
      throw const NotFoundFailure('Todo not found');
    }
    final existing = await _repository.getById(id);
    final updated = existing.update(
      title: title,
      description: description,
      isCompleted: isCompleted,
      now: _now(),
    );
    if (identical(updated, existing)) return existing;
    return _repository.update(updated);
  }
}
