import '../../../../core/errors/failures.dart';
import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

class GetTodoById {
  const GetTodoById(this._repository);

  final TodoRepository _repository;

  Future<TodoEntity> call(String id) async {
    if (id.trim().isEmpty) {
      throw const NotFoundFailure('Todo not found');
    }
    return _repository.getById(id);
  }
}
