// Private dependency fields require public named parameters, so
// initializing formals cannot be used here.
// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/usecases/delete_todo.dart';
import '../../domain/usecases/get_todos.dart';
import '../../domain/usecases/update_todo.dart';
import '../../domain/usecases/watch_todos.dart';
import '../states/todo_list_state.dart';

/// Drives the todo list screen. The repository stream is the single
/// authoritative reactive data flow; mutations go through use cases.
class TodoListViewModel extends GetxController {
  TodoListViewModel({
    required GetTodos getTodos,
    required WatchTodos watchTodos,
    required UpdateTodo updateTodo,
    required DeleteTodo deleteTodo,
  }) : _getTodos = getTodos,
       _watchTodos = watchTodos,
       _updateTodo = updateTodo,
       _deleteTodo = deleteTodo;

  final GetTodos _getTodos;
  final WatchTodos _watchTodos;
  final UpdateTodo _updateTodo;
  final DeleteTodo _deleteTodo;

  final Rx<TodoListState> state = TodoListState.initial().obs;

  StreamSubscription<List<TodoEntity>>? _subscription;
  bool _streamDelivered = false;
  bool _disposed = false;

  @override
  void onInit() {
    super.onInit();
    state.value = TodoListState.loading();
    _subscription = _watchTodos().listen(
      _onTodos,
      onError: _onStreamError,
      cancelOnError: false,
    );
    unawaited(_refresh());
  }

  @override
  void onClose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    _subscription = null;
    super.onClose();
  }

  void _onTodos(List<TodoEntity> todos) {
    if (_disposed) return;
    _streamDelivered = true;
    state.value = state.value.copyWith(
      status: TodoListStatus.ready,
      todos: List<TodoEntity>.unmodifiable(todos),
      clearError: true,
    );
  }

  void _onStreamError(Object error) {
    logDiagnostic('TodoListStream', error: error);
    if (_disposed) return;
    state.value = state.value.copyWith(
      status: TodoListStatus.error,
      errorMessage: 'Failed to load todos',
    );
  }

  Future<void> _refresh() async {
    try {
      final todos = await _getTodos();
      if (_disposed || _streamDelivered) return;
      state.value = state.value.copyWith(
        status: TodoListStatus.ready,
        todos: List<TodoEntity>.unmodifiable(todos),
        clearError: true,
      );
    } on Failure catch (failure) {
      if (_disposed || _streamDelivered) return;
      state.value = state.value.copyWith(
        status: TodoListStatus.error,
        errorMessage: failure.message,
      );
    } catch (error) {
      logDiagnostic('TodoListRefresh', error: error);
      if (_disposed || _streamDelivered) return;
      state.value = state.value.copyWith(
        status: TodoListStatus.error,
        errorMessage: 'Failed to load todos',
      );
    }
  }

  /// Reloads after a failure. The stream subscription stays alive
  /// (`cancelOnError: false`), so retry only needs a fresh read.
  Future<void> retry() async {
    if (_disposed) return;
    _subscription ??= _watchTodos().listen(
      _onTodos,
      onError: _onStreamError,
      cancelOnError: false,
    );
    _streamDelivered = false;
    state.value = TodoListState.loading();
    await _refresh();
  }

  /// Toggles completion. Returns `true` when the mutation succeeded.
  /// Concurrent calls for the same todo are ignored.
  Future<bool> toggleCompletion(TodoEntity todo) {
    if (state.value.isPending(todo.id)) return Future.value(false);
    return _mutate(
      todo.id,
      () => _updateTodo(id: todo.id, isCompleted: !todo.isCompleted),
    );
  }

  /// Deletes a todo. Returns `true` when the mutation succeeded.
  Future<bool> deleteTodo(String id) {
    if (state.value.isPending(id)) return Future.value(false);
    return _mutate(id, () => _deleteTodo(id));
  }

  Future<bool> _mutate(String id, Future<Object?> Function() action) async {
    _setPending(id, true);
    try {
      await action();
      if (!_disposed) {
        state.value = state.value.copyWith(clearOperationError: true);
      }
      return true;
    } on Failure catch (failure) {
      if (!_disposed) {
        state.value = state.value.copyWith(
          operationErrorMessage: failure.message,
        );
      }
      return false;
    } catch (error) {
      logDiagnostic('TodoMutation', error: error);
      if (!_disposed) {
        state.value = state.value.copyWith(
          operationErrorMessage: 'Operation failed',
        );
      }
      return false;
    } finally {
      _setPending(id, false);
    }
  }

  void _setPending(String id, bool pending) {
    if (_disposed) return;
    final ids = Set<String>.of(state.value.pendingIds);
    pending ? ids.add(id) : ids.remove(id);
    state.value = state.value.copyWith(pendingIds: ids);
  }
}
