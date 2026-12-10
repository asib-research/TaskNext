import '../../../../core/errors/failures.dart';
import '../repositories/todo_repository.dart';

class DeleteTodo {
  const DeleteTodo(this._repository);

  final TodoRepository _repository;

  Future<void> call(String id) async {
    if (id.trim().isEmpty) {
      throw const NotFoundFailure('Todo not found');
    }
    return _repository.delete(id);
  }
}
