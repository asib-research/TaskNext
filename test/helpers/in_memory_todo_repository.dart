import 'dart:async';

import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';
import 'package:task_next/features/todo/domain/repositories/todo_repository.dart';

/// In-memory [TodoRepository] for unit tests. Supports failure injection
/// via the `*Error` fields and call counters for write-skip assertions.
class InMemoryTodoRepository implements TodoRepository {
  final Map<String, TodoEntity> _todos = {};
  final _controller = StreamController<List<TodoEntity>>.broadcast();
  int updateCallCount = 0;
  int createCallCount = 0;
  int deleteCallCount = 0;

  Object? getAllError;
  Object? getByIdError;
  Object? createError;
  Object? updateError;
  Object? deleteError;
  Object? streamError;

  void seed(TodoEntity todo) {
    _todos[todo.id] = todo;
    _emit();
  }

  void _emit() {
    if (_controller.isClosed) return;
    if (streamError != null) {
      _controller.addError(streamError!);
      return;
    }
    _controller.add(_todos.values.toList()..sort(compareTodoEntities));
  }

  @override
  Future<List<TodoEntity>> getAll() async {
    if (getAllError != null) throw getAllError!;
    return _todos.values.toList()..sort(compareTodoEntities);
  }

  @override
  Stream<List<TodoEntity>> watchAll() => _controller.stream;

  @override
  Future<TodoEntity> getById(String id) async {
    if (getByIdError != null) throw getByIdError!;
    final todo = _todos[id];
    if (todo == null) throw const NotFoundFailure('Todo not found');
    return todo;
  }

  @override
  Future<TodoEntity> create(TodoEntity todo) async {
    createCallCount++;
    if (createError != null) throw createError!;
    _todos[todo.id] = todo;
    _emit();
    return todo;
  }

  @override
  Future<TodoEntity> update(TodoEntity todo) async {
    updateCallCount++;
    if (updateError != null) throw updateError!;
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
    if (deleteError != null) throw deleteError!;
    if (_todos.remove(id) == null) {
      throw const NotFoundFailure('Todo not found');
    }
    _emit();
  }

  Future<void> dispose() => _controller.close();
}
