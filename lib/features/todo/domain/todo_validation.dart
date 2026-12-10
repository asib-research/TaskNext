import 'package:characters/characters.dart';

import '../../../../core/errors/failures.dart';

abstract final class TodoLimits {
  static const int titleMaxLength = 100;
  static const int descriptionMaxLength = 500;
}

void validateTodoInput({required String title, String? description}) {
  final normalizedTitle = title.trim();
  if (normalizedTitle.isEmpty) {
    throw const ValidationFailure('Title is required');
  }
  if (normalizedTitle.characters.length > TodoLimits.titleMaxLength) {
    throw ValidationFailure(
      'Title must be at most ${TodoLimits.titleMaxLength} characters',
    );
  }

  final normalizedDescription = description?.trim();
  if (normalizedDescription != null &&
      normalizedDescription.characters.length >
          TodoLimits.descriptionMaxLength) {
    throw ValidationFailure(
      'Description must be at most ${TodoLimits.descriptionMaxLength} characters',
    );
  }
}

String normalizeTodoTitle(String title) => title.trim();

String? normalizeTodoDescription(String? description) {
  final trimmed = description?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
