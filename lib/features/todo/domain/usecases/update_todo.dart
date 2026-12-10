import '../../../../core/errors/failures.dart';
import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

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
