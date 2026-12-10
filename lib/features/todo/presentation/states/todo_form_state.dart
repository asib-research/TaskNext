import '../../domain/entities/todo_entity.dart';
import '../../domain/todo_validation.dart';

enum TodoFormStatus { initial, loading, ready, submitting, success, failure }

/// Immutable snapshot of the add/edit todo form state.
class TodoFormState {
  const TodoFormState._({
    required this.status,
    this.title = '',
    this.description = '',
    this.isCompleted = false,
    this.original,
    this.titleError,
    this.descriptionError,
    this.submitErrorMessage,
  });

  factory TodoFormState.initial() =>
      const TodoFormState._(status: TodoFormStatus.initial);

  final TodoFormStatus status;
  final String title;
  final String description;
  final bool isCompleted;

  /// The persisted todo being edited; `null` in add mode.
  final TodoEntity? original;

  final String? titleError;
  final String? descriptionError;
  final String? submitErrorMessage;

  bool get isUpdate => original != null;
  bool get isSubmitting => status == TodoFormStatus.submitting;

  String get normalizedTitle => normalizeTodoTitle(title);
  String? get normalizedDescription => normalizeTodoDescription(description);

  bool get isDirty {
    final original = this.original;
    if (original == null) {
      return title.trim().isNotEmpty ||
          description.trim().isNotEmpty ||
          isCompleted;
    }
    return normalizedTitle != original.title ||
        normalizedDescription != original.description ||
        isCompleted != original.isCompleted;
  }

  TodoFormState copyWith({
    TodoFormStatus? status,
    String? title,
    String? description,
    bool? isCompleted,
    TodoEntity? original,
    bool clearOriginal = false,
    String? titleError,
    bool clearTitleError = false,
    String? descriptionError,
    bool clearDescriptionError = false,
    String? submitErrorMessage,
    bool clearSubmitError = false,
  }) {
    return TodoFormState._(
      status: status ?? this.status,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      original: clearOriginal ? null : (original ?? this.original),
      titleError: clearTitleError ? null : (titleError ?? this.titleError),
      descriptionError: clearDescriptionError
          ? null
          : (descriptionError ?? this.descriptionError),
      submitErrorMessage: clearSubmitError
          ? null
          : (submitErrorMessage ?? this.submitErrorMessage),
    );
  }

  /// Field-level validation delegated to the domain rules. Returns
  /// per-field messages without throwing.
  ({String? title, String? description}) validate() {
    return validateTodoFields(title: title, description: description);
  }
}
