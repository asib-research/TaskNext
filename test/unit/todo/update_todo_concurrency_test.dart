import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';
import 'package:task_next/features/todo/domain/usecases/update_todo.dart';

import '../../helpers/in_memory_todo_repository.dart';

void main() {
  late InMemoryTodoRepository repository;
  late UpdateTodo updateTodo;

  final t0 = DateTime.utc(2026, 1, 1, 10);

  TodoEntity makeTodo(String id) =>
      TodoEntity.create(id: id, title: 'Todo $id', now: t0);

  setUp(() {
    repository = InMemoryTodoRepository();
    updateTodo = UpdateTodo(repository);
  });

  tearDown(() => repository.dispose());

  test(
    'serializes concurrent updates to different fields of one record',
    () async {
      repository.seed(makeTodo('a'));

      // Fired without awaiting: both enter the serialized queue.
      final titleUpdate = updateTodo(id: 'a', title: 'Renamed');
      final completionUpdate = updateTodo(id: 'a', isCompleted: true);
      await Future.wait([titleUpdate, completionUpdate]);

      final saved = await repository.getById('a');
      // The second call re-reads the record written by the first, so both
      // mutations survive — no lost update.
      expect(saved.title, 'Renamed');
      expect(saved.isCompleted, isTrue);
      expect(repository.updateCallCount, 2);
    },
  );

  test('serializes concurrent updates across different records', () async {
    repository.seed(makeTodo('a'));
    repository.seed(makeTodo('b'));

    await Future.wait([
      updateTodo(id: 'a', title: 'A2'),
      updateTodo(id: 'b', title: 'B2'),
    ]);

    expect((await repository.getById('a')).title, 'A2');
    expect((await repository.getById('b')).title, 'B2');
  });

  test('rapid completion toggles resolve deterministically', () async {
    repository.seed(makeTodo('a'));

    await Future.wait([
      updateTodo(id: 'a', isCompleted: true),
      updateTodo(id: 'a', isCompleted: false),
    ]);

    // Serialized order is preserved: last write wins, both applied.
    expect((await repository.getById('a')).isCompleted, isFalse);
    expect(repository.updateCallCount, 2);
  });

  test('queue recovers after a failed update', () async {
    repository.seed(makeTodo('a'));
    repository.updateError = const StorageFailure('transient');

    await expectLater(
      updateTodo(id: 'a', title: 'Fail'),
      throwsA(isA<StorageFailure>()),
    );

    repository.updateError = null;
    final result = await updateTodo(id: 'a', title: 'Recovered');
    expect(result.title, 'Recovered');
    expect((await repository.getById('a')).title, 'Recovered');
  });

  test('update after concurrent delete fails with NotFound', () async {
    repository.seed(makeTodo('a'));

    final update = updateTodo(id: 'a', title: 'Too late');
    await repository.delete('a');

    await expectLater(update, throwsA(isA<NotFoundFailure>()));
    expect((await repository.getAll()), isEmpty);
  });

  test('concurrent no-op updates skip persistence entirely', () async {
    repository.seed(makeTodo('a'));

    await Future.wait([
      updateTodo(id: 'a', title: 'Todo a'), // identical -> no-op
      updateTodo(id: 'a', isCompleted: false), // identical -> no-op
    ]);

    expect(repository.updateCallCount, 0);
  });
}
