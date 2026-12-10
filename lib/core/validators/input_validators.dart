abstract final class InputValidators {
  static String? required(String? value, {required String fieldName}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? maxLength(
    String? value,
    int maxLength, {
    required String fieldName,
  }) {
    if (value != null && value.trim().length > maxLength) {
      return '$fieldName must be at most $maxLength characters';
    }
    return null;
  }
}

abstract final class InputSanitizer {
  static String trim(String value) => value.trim();

  static String? blankToNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
