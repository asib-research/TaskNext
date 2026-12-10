import '../todo_validation.dart';

const Object todoFieldUnset = Object();

class TodoEntity {
  const TodoEntity._({
    required this.id,
    required this.title,
    required this.description,
    required this.isCompleted,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TodoEntity.create({
    required String id,
    required String title,
    String? description,
    bool isCompleted = false,
    DateTime? now,
  }) {
    validateTodoInput(title: title, description: description);
    final timestamp = (now ?? DateTime.now()).toUtc();
    return TodoEntity._(
      id: id,
      title: normalizeTodoTitle(title),
      description: normalizeTodoDescription(description),
      isCompleted: isCompleted,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
  }

  /// Rebuilds an entity from persisted data. Validates input so corrupted
  /// records surface as failures instead of silently entering the domain.
  factory TodoEntity.reconstitute({
    required String id,
    required String title,
    String? description,
    required bool isCompleted,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) {
    validateTodoInput(title: title, description: description);
    return TodoEntity._(
      id: id,
      title: title,
      description: description,
      isCompleted: isCompleted,
      createdAt: createdAt.toUtc(),
      updatedAt: updatedAt.toUtc(),
    );
  }

  final String id;
  final String title;
  final String? description;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  TodoEntity copyWith({
    String? id,
    String? title,
    Object? description = todoFieldUnset,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TodoEntity._(
      id: id ?? this.id,
      title: title ?? this.title,
      description: identical(description, todoFieldUnset)
          ? this.description
          : description as String?,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  TodoEntity update({
    String? title,
    Object? description = todoFieldUnset,
    bool? isCompleted,
    DateTime? now,
  }) {
    final newTitle = title == null ? this.title : normalizeTodoTitle(title);
    final newDescription = identical(description, todoFieldUnset)
        ? this.description
        : normalizeTodoDescription(description as String?);
    final newIsCompleted = isCompleted ?? this.isCompleted;

    if (newTitle == this.title &&
        newDescription == this.description &&
        newIsCompleted == this.isCompleted) {
      return this;
    }

    validateTodoInput(title: newTitle, description: newDescription);
    return copyWith(
      title: newTitle,
      description: newDescription,
      isCompleted: newIsCompleted,
      updatedAt: (now ?? DateTime.now()).toUtc(),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TodoEntity &&
            other.id == id &&
            other.title == title &&
            other.description == description &&
            other.isCompleted == isCompleted &&
            other.createdAt == createdAt &&
            other.updatedAt == updatedAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, title, description, isCompleted, createdAt, updatedAt);
}

int compareTodoEntities(TodoEntity a, TodoEntity b) {
  final byCreatedAt = b.createdAt.compareTo(a.createdAt);
  if (byCreatedAt != 0) return byCreatedAt;
  return a.id.compareTo(b.id);
}
