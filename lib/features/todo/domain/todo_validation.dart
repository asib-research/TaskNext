import 'package:characters/characters.dart';

import '../../../../core/errors/failures.dart';

abstract final class TodoLimits {
  static const int titleMaxLength = 100;
  static const int descriptionMaxLength = 500;
}

void validateTodoInput({required String title, String? description}) {
  final errors = validateTodoFields(title: title, description: description);
  final message = errors.title ?? errors.description;
  if (message != null) throw ValidationFailure(message);
}

/// Returns per-field validation messages using the same rules as
/// [validateTodoInput], for presentation feedback without exceptions.
({String? title, String? description}) validateTodoFields({
  required String title,
  String? description,
}) {
  final normalizedTitle = title.trim();
  String? titleError;
  if (normalizedTitle.isEmpty) {
    titleError = 'Title is required';
  } else if (normalizedTitle.characters.length > TodoLimits.titleMaxLength) {
    titleError =
        'Title must be at most ${TodoLimits.titleMaxLength} characters';
  }

  final normalizedDescription = description?.trim();
  String? descriptionError;
  if (normalizedDescription != null &&
      normalizedDescription.characters.length >
          TodoLimits.descriptionMaxLength) {
    descriptionError =
        'Description must be at most ${TodoLimits.descriptionMaxLength} characters';
  }
  return (title: titleError, description: descriptionError);
}

String normalizeTodoTitle(String title) => title.trim();

String? normalizeTodoDescription(String? description) {
  final trimmed = description?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
