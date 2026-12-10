import 'dart:async';

import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';
import 'package:task_next/features/todo/domain/repositories/todo_repository.dart';

class InMemoryTodoRepository implements TodoRepository {
  final Map<String, TodoEntity> _todos = {};
  final _controller = StreamController<List<TodoEntity>>.broadcast();
  int updateCallCount = 0;
  int createCallCount = 0;
  int deleteCallCount = 0;

  void seed(TodoEntity todo) {
    _todos[todo.id] = todo;
    _emit();
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_todos.values.toList()..sort(compareTodoEntities));
    }
  }

  @override
  Future<List<TodoEntity>> getAll() async {
    return _todos.values.toList()..sort(compareTodoEntities);
  }

  @override
  Stream<List<TodoEntity>> watchAll() => _controller.stream;

  @override
  Future<TodoEntity> getById(String id) async {
    final todo = _todos[id];
    if (todo == null) throw const NotFoundFailure('Todo not found');
    return todo;
  }

  @override
  Future<TodoEntity> create(TodoEntity todo) async {
    createCallCount++;
    _todos[todo.id] = todo;
    _emit();
    return todo;
  }

  @override
  Future<TodoEntity> update(TodoEntity todo) async {
    updateCallCount++;
    if (!_todos.containsKey(todo.id)) {
      throw const NotFoundFailure('Todo not found');
    }
    _todos[todo.id] = todo;
    _emit();
    return todo;
  }

  @override
  Future<void> delete(String id) async {
    deleteCallCount++;
    if (_todos.remove(id) == null) {
      throw const NotFoundFailure('Todo not found');
    }
    _emit();
  }

  Future<void> dispose() => _controller.close();
}
