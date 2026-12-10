import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';
import 'package:task_next/features/todo/domain/todo_validation.dart';

void main() {
  final t0 = DateTime.utc(2026, 1, 1, 10);
  final t1 = DateTime.utc(2026, 1, 1, 11);

  group('TodoEntity.create', () {
    test('normalizes title and description', () {
      final todo = TodoEntity.create(
        id: 'a',
        title: '  Buy milk  ',
        description: '   ',
        now: t0,
      );
      expect(todo.title, 'Buy milk');
      expect(todo.description, isNull);
      expect(todo.isCompleted, isFalse);
      expect(todo.createdAt, t0);
      expect(todo.updatedAt, t0);
    });

    test('rejects empty and whitespace titles', () {
      expect(
        () => TodoEntity.create(id: 'a', title: '', now: t0),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => TodoEntity.create(id: 'a', title: '   ', now: t0),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('enforces exact length boundaries', () {
      final atLimit = 'x' * TodoLimits.titleMaxLength;
      expect(
        () => TodoEntity.create(id: 'a', title: atLimit, now: t0),
        returnsNormally,
      );
      expect(
        () => TodoEntity.create(id: 'a', title: '${atLimit}x', now: t0),
        throwsA(isA<ValidationFailure>()),
      );
      final descAtLimit = 'y' * TodoLimits.descriptionMaxLength;
      expect(
        () => TodoEntity.create(
          id: 'a',
          title: 't',
          description: descAtLimit,
          now: t0,
        ),
        returnsNormally,
      );
      expect(
        () => TodoEntity.create(
          id: 'a',
          title: 't',
          description: '${descAtLimit}y',
          now: t0,
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('counts unicode characters not UTF-16 units', () {
      // 100 emoji = 200 UTF-16 code units but 100 characters.
      final emojiTitle = '😀' * TodoLimits.titleMaxLength;
      expect(
        () => TodoEntity.create(id: 'a', title: emojiTitle, now: t0),
        returnsNormally,
      );
      expect(
        () => TodoEntity.create(id: 'a', title: '$emojiTitle😀', now: t0),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('stores timestamps in UTC', () {
      final local = DateTime(2026, 6, 1, 12, 30);
      final todo = TodoEntity.create(id: 'a', title: 't', now: local);
      expect(todo.createdAt.isUtc, isTrue);
      expect(todo.updatedAt.isUtc, isTrue);
      expect(todo.createdAt, local.toUtc());
    });
  });

  group('TodoEntity equality and copyWith', () {
    test('equal entities have equal hashCodes', () {
      final a = TodoEntity.create(id: 'a', title: 't', now: t0);
      final b = TodoEntity.create(id: 'a', title: 't', now: t0);
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('copyWith clears description with explicit null', () {
      final todo = TodoEntity.create(
        id: 'a',
        title: 't',
        description: 'note',
        now: t0,
      );
      final cleared = todo.copyWith(description: null);
      expect(cleared.description, isNull);
      final kept = todo.copyWith(title: 't2');
      expect(kept.description, 'note');
    });
  });

  group('TodoEntity.update', () {
    test('mutates fields, preserves id and createdAt, refreshes updatedAt', () {
      final todo = TodoEntity.create(
        id: 'a',
        title: 'old',
        description: 'd',
        now: t0,
      );
      final updated = todo.update(title: 'new', now: t1);
      expect(updated.id, 'a');
      expect(updated.title, 'new');
      expect(updated.createdAt, t0);
      expect(updated.updatedAt, t1);
    });

    test('returns identical instance on no-op update', () {
      final todo = TodoEntity.create(id: 'a', title: 't', now: t0);
      expect(identical(todo.update(title: 't', now: t1), todo), isTrue);
      expect(identical(todo.update(now: t1), todo), isTrue);
    });

    test('can clear description explicitly', () {
      final todo = TodoEntity.create(
        id: 'a',
        title: 't',
        description: 'note',
        now: t0,
      );
      final cleared = todo.update(description: null, now: t1);
      expect(cleared.description, isNull);
      expect(cleared.updatedAt, t1);
      // Omitting description keeps it.
      final kept = todo.update(title: 't2', now: t1);
      expect(kept.description, 'note');
    });

    test('toggles completion status', () {
      final todo = TodoEntity.create(id: 'a', title: 't', now: t0);
      final done = todo.update(isCompleted: true, now: t1);
      expect(done.isCompleted, isTrue);
      expect(done.createdAt, t0);
    });

    test('rejects invalid updates', () {
      final todo = TodoEntity.create(id: 'a', title: 't', now: t0);
      expect(
        () => todo.update(title: '   ', now: t1),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('compareTodoEntities', () {
    test('sorts createdAt descending then id ascending', () {
      TodoEntity make(String id, DateTime created) =>
          TodoEntity.create(id: id, title: id, now: created);
      final a = make('b', t0);
      final b = make('a', t0);
      final c = make('c', t1);

      final sorted = [a, c, b]..sort(compareTodoEntities);
      // c is newest; a and b tie on createdAt → id ascending.
      expect(sorted.map((e) => e.id), ['c', 'a', 'b']);
    });
  });
}
