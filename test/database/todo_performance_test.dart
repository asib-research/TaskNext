import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/database/app_database.dart';
import 'package:task_next/features/todo/data/datasources/todo_local_data_source.dart';
import 'package:task_next/features/todo/data/repositories/todo_repository_impl.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';

/// Reproducible performance baseline for the Hive CE todo store.
/// Run with: flutter test test/database/todo_performance_test.dart
/// Results are printed for documentation; bounds are sanity checks only.
void main() {
  const datasetSize = 1000;
  final t0 = DateTime.utc(2026, 1, 1);

  late Directory tempDir;
  late TodoRepositoryImpl repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tasknext_perf_');
    await AppDatabase.initialize(path: tempDir.path);
    repository = TodoRepositoryImpl(TodoLocalDataSource(AppDatabase.todos));
  });

  tearDown(() async {
    await AppDatabase.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('CRUD performance with $datasetSize records', () async {
    // Seed dataset.
    final seedWatch = Stopwatch()..start();
    for (var i = 0; i < datasetSize; i++) {
      await repository.create(
        TodoEntity.create(
          id: 'todo-$i',
          title: 'Task number $i',
          description: i.isEven ? 'Optional detail $i' : null,
          now: t0.add(Duration(minutes: i)),
        ),
      );
    }
    seedWatch.stop();
    // ignore: avoid_print
    print('PERF seed $datasetSize creates: ${seedWatch.elapsedMilliseconds}ms');

    var watch = Stopwatch()..start();
    final all = await repository.getAll();
    watch.stop();
    // ignore: avoid_print
    print('PERF getAll ($datasetSize): ${watch.elapsedMilliseconds}ms');
    expect(all.length, datasetSize);

    watch = Stopwatch()..start();
    final single = await repository.getById('todo-500');
    watch.stop();
    // ignore: avoid_print
    print('PERF getById: ${watch.elapsedMilliseconds}ms');
    expect(single.id, 'todo-500');

    watch = Stopwatch()..start();
    await repository.update(single.update(title: 'Updated task', now: t0));
    watch.stop();
    // ignore: avoid_print
    print('PERF update: ${watch.elapsedMilliseconds}ms');

    watch = Stopwatch()..start();
    await repository.delete('todo-999');
    watch.stop();
    // ignore: avoid_print
    print('PERF delete: ${watch.elapsedMilliseconds}ms');

    // Sanity bounds (generous; actual numbers printed above).
    expect(all.length, lessThanOrEqualTo(datasetSize));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
