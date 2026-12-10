import 'package:uuid/uuid.dart';

import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

class CreateTodo {
  CreateTodo(
    this._repository, {
    String Function()? generateId,
    DateTime Function()? now,
  }) : _generateId = generateId ?? (() => const Uuid().v4()),
       _now = now ?? DateTime.now;

  final TodoRepository _repository;
  final String Function() _generateId;
  final DateTime Function() _now;

  Future<TodoEntity> call({required String title, String? description}) async {
    final todo = TodoEntity.create(
      id: _generateId(),
      title: title,
      description: description,
      now: _now(),
    );
    return _repository.create(todo);
  }
}
