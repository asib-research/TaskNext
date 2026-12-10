import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';
import 'package:task_next/features/todo/domain/repositories/todo_repository.dart';
import 'package:task_next/features/todo/domain/usecases/create_todo.dart';
import 'package:task_next/features/todo/domain/usecases/delete_todo.dart';
import 'package:task_next/features/todo/domain/usecases/get_todo_by_id.dart';
import 'package:task_next/features/todo/domain/usecases/get_todos.dart';
import 'package:task_next/features/todo/domain/usecases/update_todo.dart';
import 'package:task_next/features/todo/domain/usecases/watch_todos.dart';

import '../../helpers/in_memory_todo_repository.dart';

class _MockTodoRepository extends Mock implements TodoRepository {}

void main() {
  final t0 = DateTime.utc(2026, 1, 1, 10);
  final t1 = DateTime.utc(2026, 1, 1, 12);

  group('CreateTodo', () {
    test('creates todo with generated id, UTC timestamps, defaults', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      var counter = 0;
      final useCase = CreateTodo(
        repo,
        generateId: () => 'id-${counter++}',
        now: () => t0,
      );

      final todo = await useCase(title: '  Task  ', description: '  ');
      expect(todo.id, 'id-0');
      expect(todo.title, 'Task');
      expect(todo.description, isNull);
      expect(todo.isCompleted, isFalse);
      expect(todo.createdAt, t0);
      expect(repo.createCallCount, 1);
    });

    test('generates unique ids per call', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      var counter = 0;
      final useCase = CreateTodo(
        repo,
        generateId: () => 'id-${counter++}',
        now: () => t0,
      );
      final a = await useCase(title: 'a');
      final b = await useCase(title: 'b');
      expect(a.id, isNot(b.id));
    });

    test('propagates validation failure without writing', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      final useCase = CreateTodo(repo, now: () => t0);
      expect(() => useCase(title: '  '), throwsA(isA<ValidationFailure>()));
      expect(repo.createCallCount, 0);
    });
  });

  group('GetTodos', () {
    test('returns todos sorted deterministically', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      repo.seed(TodoEntity.create(id: 'b', title: 'b', now: t0));
      repo.seed(TodoEntity.create(id: 'a', title: 'a', now: t0));
      repo.seed(TodoEntity.create(id: 'c', title: 'c', now: t1));

      final todos = await GetTodos(repo)();
      expect(todos.map((t) => t.id), ['c', 'a', 'b']);
    });
  });

  group('GetTodoById', () {
    test('returns todo by id', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      repo.seed(TodoEntity.create(id: 'x', title: 'x', now: t0));
      final todo = await GetTodoById(repo)('x');
      expect(todo.id, 'x');
    });

    test('throws NotFoundFailure for missing and blank ids', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      final useCase = GetTodoById(repo);
      await expectLater(useCase('missing'), throwsA(isA<NotFoundFailure>()));
      await expectLater(useCase('  '), throwsA(isA<NotFoundFailure>()));
    });
  });

  group('UpdateTodo', () {
    test(
      'updates fields preserving createdAt and refreshing updatedAt',
      () async {
        final repo = InMemoryTodoRepository();
        addTearDown(repo.dispose);
        final existing = TodoEntity.create(
          id: 'x',
          title: 'old',
          description: 'd',
          now: t0,
        );
        repo.seed(existing);

        final useCase = UpdateTodo(repo, now: () => t1);
        final updated = await useCase(
          id: 'x',
          title: 'new',
          description: null,
          isCompleted: true,
        );
        expect(updated.title, 'new');
        expect(updated.description, isNull);
        expect(updated.isCompleted, isTrue);
        expect(updated.createdAt, t0);
        expect(updated.updatedAt, t1);
        expect(repo.updateCallCount, 1);
      },
    );

    test('skips persistence on no-op update', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      repo.seed(TodoEntity.create(id: 'x', title: 'same', now: t0));
      final useCase = UpdateTodo(repo, now: () => t1);
      final result = await useCase(id: 'x', title: 'same');
      expect(result.title, 'same');
      expect(repo.updateCallCount, 0);
    });

    test('throws NotFoundFailure for missing id', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      final useCase = UpdateTodo(repo, now: () => t1);
      await expectLater(
        useCase(id: 'nope', title: 't'),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('propagates repository failure', () async {
      final mock = _MockTodoRepository();
      when(() => mock.getById('x')).thenThrow(const StorageFailure('db'));
      final useCase = UpdateTodo(mock, now: () => t1);
      await expectLater(
        useCase(id: 'x', title: 't'),
        throwsA(isA<StorageFailure>()),
      );
    });
  });

  group('WatchTodos', () {
    test('emits the current sorted list and subsequent changes', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      final emissions = <List<String>>[];
      final sub = WatchTodos(
        repo,
      )().listen((todos) => emissions.add(todos.map((t) => t.id).toList()));
      addTearDown(sub.cancel);
      await pumpEventQueue();

      repo.seed(TodoEntity.create(id: 'a', title: 'a', now: t0));
      await pumpEventQueue();
      repo.seed(TodoEntity.create(id: 'b', title: 'b', now: t1));
      await pumpEventQueue();

      // Broadcast streams emit only on mutation; 'a' is seeded after
      // subscribing so both writes are observed.
      expect(emissions, [
        ['a'],
        ['b', 'a'], // t1 is later -> createdAt descending
      ]);
    });

    test('propagates stream errors to subscribers', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      final errors = <Object>[];
      final sub = WatchTodos(repo)().listen((_) {}, onError: errors.add);
      addTearDown(sub.cancel);

      repo.streamError = const StorageFailure('watch broke');
      repo.seed(TodoEntity.create(id: 'x', title: 'x', now: t0));
      await pumpEventQueue();

      expect(errors.single, isA<StorageFailure>());
    });

    test('stops emitting after subscription cancellation', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      var count = 0;
      final sub = WatchTodos(repo)().listen((_) => count++);
      await pumpEventQueue();
      await sub.cancel();

      repo.seed(TodoEntity.create(id: 'x', title: 'x', now: t0));
      await pumpEventQueue();

      expect(count, 0);
    });
  });

  group('DeleteTodo', () {
    test('deletes existing todo', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      repo.seed(TodoEntity.create(id: 'x', title: 'x', now: t0));
      await DeleteTodo(repo)('x');
      expect(repo.deleteCallCount, 1);
      await expectLater(repo.getById('x'), throwsA(isA<NotFoundFailure>()));
    });

    test('throws NotFoundFailure for missing and blank ids', () async {
      final repo = InMemoryTodoRepository();
      addTearDown(repo.dispose);
      final useCase = DeleteTodo(repo);
      await expectLater(useCase('missing'), throwsA(isA<NotFoundFailure>()));
      await expectLater(useCase(''), throwsA(isA<NotFoundFailure>()));
      expect(repo.deleteCallCount, 1); // only the 'missing' call reached repo
    });
  });
}
