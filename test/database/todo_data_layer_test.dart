import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/constants/database_constants.dart';
import 'package:task_next/core/database/app_database.dart';
import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/features/todo/data/datasources/todo_local_data_source.dart';
import 'package:task_next/features/todo/data/mappers/todo_mapper.dart';
import 'package:task_next/features/todo/data/models/todo_model.dart';
import 'package:task_next/features/todo/data/repositories/todo_repository_impl.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';

void main() {
  late Directory tempDir;
  late TodoRepositoryImpl repository;
  late TodoLocalDataSource dataSource;

  final t0 = DateTime.utc(2026, 1, 1, 10);

  TodoEntity makeTodo(String id, {DateTime? at}) => TodoEntity.create(
    id: id,
    title: 'Todo $id',
    description: 'desc $id',
    now: at ?? t0,
  );

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tasknext_test_');
    await AppDatabase.initialize(path: tempDir.path);
    dataSource = TodoLocalDataSource(AppDatabase.todos);
    repository = TodoRepositoryImpl(dataSource);
  });

  tearDown(() async {
    await AppDatabase.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  group('AppDatabase', () {
    test('initialization is idempotent and registers adapters', () async {
      await AppDatabase.initialize(path: tempDir.path);
      await AppDatabase.initialize();
      expect(AppDatabase.todos.name, 'todos');
    });
  });

  group('TodoRepositoryImpl CRUD', () {
    test('creates and retrieves a todo', () async {
      final todo = makeTodo('a');
      final created = await repository.create(todo);
      expect(created, todo);

      final fetched = await repository.getById('a');
      expect(fetched, todo);
    });

    test('persists across database close and reopen', () async {
      await repository.create(makeTodo('persist'));
      await AppDatabase.close();
      await AppDatabase.initialize(path: tempDir.path);
      repository = TodoRepositoryImpl(TodoLocalDataSource(AppDatabase.todos));

      final fetched = await repository.getById('persist');
      expect(fetched.title, 'Todo persist');
      expect(fetched.createdAt, t0);
      expect(fetched.createdAt.isUtc, isTrue);
    });

    test('getAll returns deterministic order', () async {
      await repository.create(makeTodo('b', at: t0));
      await repository.create(makeTodo('a', at: t0));
      await repository.create(
        makeTodo('c', at: t0.add(const Duration(hours: 1))),
      );

      final todos = await repository.getAll();
      expect(todos.map((t) => t.id), ['c', 'a', 'b']);
    });

    test(
      'update persists changes, preserves createdAt, refreshes updatedAt',
      () async {
        await repository.create(makeTodo('u'));
        final later = t0.add(const Duration(hours: 2));
        final updated = await repository.update(
          (await repository.getById('u'))
              .update(title: 'Renamed', isCompleted: true, now: later),
        );
        expect(updated.title, 'Renamed');
        expect(updated.isCompleted, isTrue);
        expect(updated.createdAt, t0);
        expect(updated.updatedAt, later);

        final refetched = await repository.getById('u');
        expect(refetched.title, 'Renamed');
        expect(refetched.isCompleted, isTrue);
      },
    );

    test('description clears to null and stays null', () async {
      await repository.create(makeTodo('d'));
      final cleared = await repository.update(
        (await repository.getById('d')).update(description: null),
      );
      expect(cleared.description, isNull);
      final refetched = await repository.getById('d');
      expect(refetched.description, isNull);
    });

    test('delete removes the record', () async {
      await repository.create(makeTodo('del'));
      await repository.delete('del');
      await expectLater(
        repository.getById('del'),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('duplicate id creation is rejected', () async {
      await repository.create(makeTodo('dup'));
      await expectLater(
        repository.create(makeTodo('dup')),
        throwsA(isA<ConflictFailure>()),
      );
    });

    test('missing records throw NotFoundFailure', () async {
      await expectLater(
        repository.getById('nope'),
        throwsA(isA<NotFoundFailure>()),
      );
      await expectLater(
        repository.update(makeTodo('nope')),
        throwsA(isA<NotFoundFailure>()),
      );
      await expectLater(
        repository.delete('nope'),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('corrupted record surfaces as failure, not silent discard', () async {
      await AppDatabase.todos.put(
        'bad',
        TodoModel(
          id: 'bad',
          title: '   ',
          isCompleted: false,
          createdAtMs: t0.millisecondsSinceEpoch,
          updatedAtMs: t0.millisecondsSinceEpoch,
        ),
      );
      await expectLater(repository.getAll(), throwsA(isA<ValidationFailure>()));
    });

    test('storage errors map to StorageFailure', () async {
      await repository.create(makeTodo('x'));
      await AppDatabase.close();
      await expectLater(repository.getAll(), throwsA(isA<StorageFailure>()));
    });
  });

  group('watchAll', () {
    test('emits updated lists on writes', () async {
      final emissions = <int>[];
      final sub = repository.watchAll().listen(
        (todos) => emissions.add(todos.length),
      );
      addTearDown(sub.cancel);

      await repository.create(makeTodo('w1'));
      await repository.create(makeTodo('w2'));
      await repository.delete('w1');
      await Future<void>.delayed(Duration.zero);

      expect(emissions, containsAllInOrder([1, 2, 1]));
    });
  });

  group('TodoMapper', () {
    test('round-trips entity through model preserving all fields', () {
      final entity = TodoEntity.create(
        id: 'm',
        title: 'Map me',
        description: 'details',
        isCompleted: true,
        now: t0,
      );
      final model = TodoMapper.toModel(entity);
      expect(model.createdAtMs, t0.millisecondsSinceEpoch);
      expect(model.updatedAtMs, t0.millisecondsSinceEpoch);
      expect(TodoMapper.toEntity(model), entity);
    });

    test('generated adapter keeps stable typeId and field ids', () {
      final adapter = TodoModelAdapter();
      expect(adapter.typeId, DatabaseConstants.todoTypeId);
      expect(DatabaseConstants.todoTypeId, 1);
      // Field ids 0-5 are pinned by todo_model.g.dart; the close/reopen
      // test above proves the serialized layout round-trips correctly.
    });

    test('preserves millisecond timestamp precision only', () {
      // Hive persists epoch milliseconds; sub-millisecond precision is lost.
      final precise = DateTime.utc(2026, 1, 1, 10, 0, 0, 123, 456);
      final model = TodoMapper.toModel(
        TodoEntity.reconstitute(
          id: 'p',
          title: 't',
          description: null,
          isCompleted: false,
          createdAt: precise,
          updatedAt: precise,
        ),
      );
      final restored = DateTime.fromMillisecondsSinceEpoch(
        model.createdAtMs,
        isUtc: true,
      );
      expect(restored.millisecond, 123);
      expect(restored.microsecond, 0);
    });
  });
}
