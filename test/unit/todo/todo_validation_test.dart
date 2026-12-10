import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';
import 'package:task_next/features/todo/domain/todo_validation.dart';

void main() {
  group('validateTodoFields', () {
    test('accepts a minimal valid title with null description', () {
      final errors = validateTodoFields(title: 'a');
      expect(errors.title, isNull);
      expect(errors.description, isNull);
    });

    test('rejects empty and whitespace-only titles', () {
      for (final title in ['', '   ', '\t\n ']) {
        expect(
          validateTodoFields(title: title).title,
          'Title is required',
          reason: 'title=$title',
        );
      }
    });

    test('title boundaries: 99, 100 pass; 101 fails', () {
      expect(validateTodoFields(title: 'x' * 99).title, isNull);
      expect(validateTodoFields(title: 'x' * 100).title, isNull);
      expect(
        validateTodoFields(title: 'x' * 101).title,
        'Title must be at most 100 characters',
      );
    });

    test('description boundaries: 499, 500 pass; 501 fails', () {
      expect(
        validateTodoFields(title: 't', description: 'd' * 499).description,
        isNull,
      );
      expect(
        validateTodoFields(title: 't', description: 'd' * 500).description,
        isNull,
      );
      expect(
        validateTodoFields(title: 't', description: 'd' * 501).description,
        'Description must be at most 500 characters',
      );
    });

    test('trims before measuring length', () {
      expect(validateTodoFields(title: '  ${'x' * 100}  ').title, isNull);
    });

    test('whitespace-only and null descriptions are valid', () {
      for (final description in [null, '', '   ']) {
        final errors = validateTodoFields(title: 't', description: description);
        expect(errors.description, isNull, reason: 'description=$description');
      }
    });

    test('counts grapheme clusters for emoji titles', () {
      // Each emoji is one grapheme cluster despite multiple UTF-16 units.
      final emojiTitle = '🎉' * 100;
      expect(validateTodoFields(title: emojiTitle).title, isNull);
      expect(validateTodoFields(title: '🎉' * 101).title, contains('100'));
    });

    test('counts grapheme clusters for combining sequences', () {
      // 'e' + combining acute = single grapheme cluster.
      final combined = 'é' * 100;
      expect(validateTodoFields(title: combined).title, isNull);
    });

    test('accepts multilingual input', () {
      expect(validateTodoFields(title: 'কাজের তালিকা').title, isNull);
      expect(validateTodoFields(title: 'مهمة جديدة').title, isNull);
    });

    test('validates title and description independently', () {
      final errors = validateTodoFields(title: '', description: 'd' * 501);
      expect(errors.title, 'Title is required');
      expect(errors.description, contains('500'));
    });
  });

  group('validateTodoInput', () {
    test('does not throw for valid input', () {
      expect(() => validateTodoInput(title: 'ok'), returnsNormally);
    });

    test('throws ValidationFailure with the field message', () {
      expect(
        () => validateTodoInput(title: '   '),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'Title is required',
          ),
        ),
      );
    });
  });

  group('normalizers', () {
    test('normalizeTodoTitle trims whitespace', () {
      expect(normalizeTodoTitle('  hi  '), 'hi');
    });

    test('normalizeTodoDescription maps blank to null', () {
      expect(normalizeTodoDescription(null), isNull);
      expect(normalizeTodoDescription(''), isNull);
      expect(normalizeTodoDescription('   '), isNull);
      expect(normalizeTodoDescription('  text  '), 'text');
    });
  });

  group('entity consistency', () {
    test('entity creation rejects exactly what field validation rejects', () {
      expect(
        () => TodoEntity.create(id: 'x', title: 'x' * 101),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => TodoEntity.create(id: 'x', title: 'ok', description: 'd' * 501),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('entity creation accepts boundary-valid input', () {
      final todo = TodoEntity.create(
        id: 'x',
        title: 'x' * 100,
        description: 'd' * 500,
        now: DateTime.utc(2026),
      );
      expect(todo.title.length, 100);
    });
  });
}
