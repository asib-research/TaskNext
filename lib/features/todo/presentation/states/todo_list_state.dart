import '../../domain/entities/todo_entity.dart';

enum TodoListStatus { initial, loading, ready, error }

/// Immutable snapshot of the todo list screen state.
class TodoListState {
  const TodoListState._({
    required this.status,
    this.todos = const [],
    this.errorMessage,
    this.pendingIds = const {},
    this.operationErrorMessage,
  });

  factory TodoListState.initial() =>
      const TodoListState._(status: TodoListStatus.initial);

  factory TodoListState.loading() =>
      const TodoListState._(status: TodoListStatus.loading);

  final TodoListStatus status;
  final List<TodoEntity> todos;
  final String? errorMessage;
  final Set<String> pendingIds;
  final String? operationErrorMessage;

  bool get isEmpty => todos.isEmpty;
  bool isPending(String id) => pendingIds.contains(id);

  TodoListState copyWith({
    TodoListStatus? status,
    List<TodoEntity>? todos,
    String? errorMessage,
    bool clearError = false,
    Set<String>? pendingIds,
    String? operationErrorMessage,
    bool clearOperationError = false,
  }) {
    return TodoListState._(
      status: status ?? this.status,
      todos: todos ?? this.todos,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      pendingIds: pendingIds ?? this.pendingIds,
      operationErrorMessage: clearOperationError
          ? null
          : (operationErrorMessage ?? this.operationErrorMessage),
    );
  }
}
