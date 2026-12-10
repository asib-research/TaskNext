import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/validators/input_validators.dart';

void main() {
  group('InputValidators.required', () {
    test('returns error for null, empty, and whitespace', () {
      expect(InputValidators.required(null, fieldName: 'Title'), isNotNull);
      expect(InputValidators.required('', fieldName: 'Title'), isNotNull);
      expect(InputValidators.required('   ', fieldName: 'Title'), isNotNull);
    });

    test('returns null for valid input', () {
      expect(InputValidators.required('Buy milk', fieldName: 'Title'), isNull);
    });
  });

  group('InputValidators.maxLength', () {
    test('returns error when trimmed length exceeds max', () {
      final value = 'x' * 101;
      expect(
        InputValidators.maxLength(value, 100, fieldName: 'Title'),
        isNotNull,
      );
    });

    test('returns null at exactly max length', () {
      final value = 'x' * 100;
      expect(InputValidators.maxLength(value, 100, fieldName: 'Title'), isNull);
    });

    test('null value passes', () {
      expect(InputValidators.maxLength(null, 100, fieldName: 'Title'), isNull);
    });
  });

  group('InputSanitizer', () {
    test('trim removes surrounding whitespace', () {
      expect(InputSanitizer.trim('  hello  '), 'hello');
    });

    test('blankToNull converts blank to null', () {
      expect(InputSanitizer.blankToNull(null), isNull);
      expect(InputSanitizer.blankToNull(''), isNull);
      expect(InputSanitizer.blankToNull('   '), isNull);
      expect(InputSanitizer.blankToNull('  note  '), 'note');
    });
  });
}
