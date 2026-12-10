import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/database/app_database.dart';
import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/features/todo/data/datasources/todo_local_data_source.dart';
import 'package:task_next/features/todo/data/models/todo_model.dart';

void main() {
  late Directory tempDir;
  late TodoLocalDataSource dataSource;

  final t0 = DateTime.utc(2026, 1, 1, 10);

  TodoModel makeModel(String id) => TodoModel(
    id: id,
    title: 'Todo $id',
    description: 'desc $id',
    isCompleted: false,
    createdAtMs: t0.millisecondsSinceEpoch,
    updatedAtMs: t0.millisecondsSinceEpoch,
  );

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tasknext_ds_test_');
    await AppDatabase.initialize(path: tempDir.path);
    dataSource = TodoLocalDataSource(AppDatabase.todos);
  });

  tearDown(() async {
    await AppDatabase.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  group('TodoLocalDataSource', () {
    test('getById returns null for missing keys', () async {
      expect(await dataSource.getById('nope'), isNull);
    });

    test('create + getById round-trips the stored model', () async {
      final model = makeModel('a');
      await dataSource.create(model);
      expect(await dataSource.getById('a'), model);
    });

    test('getAll returns every stored record', () async {
      await dataSource.create(makeModel('a'));
      await dataSource.create(makeModel('b'));
      final all = await dataSource.getAll();
      expect(all.map((m) => m.id), containsAll(['a', 'b']));
      expect(all, hasLength(2));
    });

    test('create rejects duplicate keys without overwriting', () async {
      await dataSource.create(makeModel('dup'));
      final replacement = TodoModel(
        id: 'dup',
        title: 'Overwritten',
        isCompleted: true,
        createdAtMs: t0.millisecondsSinceEpoch,
        updatedAtMs: t0.millisecondsSinceEpoch,
      );
      await expectLater(
        dataSource.create(replacement),
        throwsA(isA<ConflictFailure>()),
      );
      expect((await dataSource.getById('dup'))!.title, 'Todo dup');
    });

    test('update rejects missing keys', () async {
      await expectLater(
        dataSource.update(makeModel('missing')),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('update overwrites an existing key', () async {
      await dataSource.create(makeModel('u'));
      final updated = TodoModel(
        id: 'u',
        title: 'Updated',
        isCompleted: true,
        createdAtMs: t0.millisecondsSinceEpoch,
        updatedAtMs: t0.add(const Duration(hours: 1)).millisecondsSinceEpoch,
      );
      await dataSource.update(updated);
      expect(await dataSource.getById('u'), updated);
    });

    test('delete rejects missing keys and removes existing ones', () async {
      await expectLater(
        dataSource.delete('missing'),
        throwsA(isA<NotFoundFailure>()),
      );
      await dataSource.create(makeModel('d'));
      await dataSource.delete('d');
      expect(await dataSource.getById('d'), isNull);
    });

    test('watchAll emits a snapshot per box mutation in order', () async {
      final snapshots = <int>[];
      final sub = dataSource.watchAll().listen(
        (models) => snapshots.add(models.length),
      );
      addTearDown(sub.cancel);

      await dataSource.create(makeModel('w1'));
      await dataSource.create(makeModel('w2'));
      await dataSource.delete('w1');
      await Future<void>.delayed(Duration.zero);

      expect(snapshots, containsAllInOrder([1, 2, 1]));
    });
  });
}
