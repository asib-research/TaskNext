import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/errors/failures.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';
import 'package:task_next/features/todo/domain/usecases/create_todo.dart';
import 'package:task_next/features/todo/domain/usecases/delete_todo.dart';
import 'package:task_next/features/todo/domain/usecases/get_todo_by_id.dart';
import 'package:task_next/features/todo/domain/usecases/get_todos.dart';
import 'package:task_next/features/todo/domain/usecases/update_todo.dart';
import 'package:task_next/features/todo/domain/usecases/watch_todos.dart';
import 'package:task_next/features/todo/presentation/states/todo_form_state.dart';
import 'package:task_next/features/todo/presentation/states/todo_list_state.dart';
import 'package:task_next/features/todo/presentation/viewmodels/todo_form_viewmodel.dart';
import 'package:task_next/features/todo/presentation/viewmodels/todo_list_viewmodel.dart';

import '../../../helpers/in_memory_todo_repository.dart';

void main() {
  late InMemoryTodoRepository repository;
  late GetTodos getTodos;
  late WatchTodos watchTodos;
  late GetTodoById getTodoById;
  late CreateTodo createTodo;
  late UpdateTodo updateTodo;
  late DeleteTodo deleteTodo;

  final t0 = DateTime.utc(2026, 1, 1, 10);

  TodoEntity makeTodo(String id, {String title = 'Todo'}) =>
      TodoEntity.create(id: id, title: '$title $id', now: t0);

  TodoListViewModel buildListVm() {
    final vm = TodoListViewModel(
      getTodos: getTodos,
      watchTodos: watchTodos,
      updateTodo: updateTodo,
      deleteTodo: deleteTodo,
    );
    vm.onInit();
    return vm;
  }

  TodoFormViewModel buildFormVm({String? todoId}) {
    final vm = TodoFormViewModel(
      createTodo: createTodo,
      updateTodo: updateTodo,
      getTodoById: getTodoById,
      todoId: todoId,
    );
    vm.onInit();
    return vm;
  }

  setUp(() {
    repository = InMemoryTodoRepository();
    getTodos = GetTodos(repository);
    watchTodos = WatchTodos(repository);
    getTodoById = GetTodoById(repository);
    createTodo = CreateTodo(repository);
    updateTodo = UpdateTodo(repository);
    deleteTodo = DeleteTodo(repository);
  });

  tearDown(() async {
    await repository.dispose();
  });

  group('TodoListViewModel', () {
    test('transitions loading -> ready with empty state', () async {
      final vm = buildListVm();
      addTearDown(vm.onClose);

      expect(vm.state.value.status, TodoListStatus.loading);
      await pumpEventQueue();

      expect(vm.state.value.status, TodoListStatus.ready);
      expect(vm.state.value.isEmpty, isTrue);
    });

    test('loads persisted todos in deterministic order', () async {
      repository.seed(makeTodo('a', title: 'First'));
      repository.seed(makeTodo('b', title: 'Second'));
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      // Same createdAt -> id ascending tiebreak.
      expect(vm.state.value.todos.map((t) => t.id), ['a', 'b']);
    });

    test('reacts to repository stream emissions', () async {
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();
      expect(vm.state.value.isEmpty, isTrue);

      final created = await createTodo(title: 'New', description: 'd');
      await pumpEventQueue();

      expect(vm.state.value.todos.single.id, created.id);
    });

    test('toggleCompletion persists the inverted status', () async {
      final todo = makeTodo('t1');
      repository.seed(todo);
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      final ok = await vm.toggleCompletion(todo);
      await pumpEventQueue();

      expect(ok, isTrue);
      expect((await repository.getById('t1')).isCompleted, isTrue);
      expect(vm.state.value.todos.single.isCompleted, isTrue);
    });

    test('deleteTodo removes the record and updates state', () async {
      repository.seed(makeTodo('t1'));
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      final ok = await vm.deleteTodo('t1');
      await pumpEventQueue();

      expect(ok, isTrue);
      expect(vm.state.value.isEmpty, isTrue);
      expect(repository.deleteCallCount, 1);
    });

    test('ignores duplicate mutations while one is in flight', () async {
      final todo = makeTodo('t1');
      repository.seed(todo);
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      final first = vm.toggleCompletion(todo);
      final second = vm.toggleCompletion(todo);

      expect(await second, isFalse);
      expect(await first, isTrue);
      expect(repository.updateCallCount, 1);
    });

    test('surfaces mutation failures without corrupting state', () async {
      final todo = makeTodo('t1');
      repository.seed(todo);
      repository.updateError = const StorageFailure('disk full');
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      final ok = await vm.toggleCompletion(todo);
      await pumpEventQueue();

      expect(ok, isFalse);
      expect(vm.state.value.operationErrorMessage, 'disk full');
      expect(vm.state.value.todos.single.isCompleted, isFalse);
      expect(vm.state.value.isPending('t1'), isFalse);
    });

    test('delete of a missing record reports failure', () async {
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      final ok = await vm.deleteTodo('missing');

      expect(ok, isFalse);
      expect(vm.state.value.operationErrorMessage, 'Todo not found');
    });

    test('load failure produces error state and retry recovers', () async {
      repository.getAllError = const StorageFailure('read failed');
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      expect(vm.state.value.status, TodoListStatus.error);
      expect(vm.state.value.errorMessage, 'read failed');

      repository.getAllError = null;
      repository.seed(makeTodo('t1'));
      await vm.retry();
      await pumpEventQueue();

      expect(vm.state.value.status, TodoListStatus.ready);
      expect(vm.state.value.todos.single.id, 't1');
    });

    test('stream error moves to error state; retry resubscribes', () async {
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();
      expect(vm.state.value.status, TodoListStatus.ready);

      repository.streamError = const StorageFailure('stream broke');
      repository.seed(makeTodo('t1'));
      await pumpEventQueue();

      expect(vm.state.value.status, TodoListStatus.error);

      repository.streamError = null;
      await vm.retry();
      await pumpEventQueue();

      expect(vm.state.value.status, TodoListStatus.ready);
      expect(vm.state.value.todos.single.id, 't1');
    });

    test('non-Failure load errors surface a sanitized message', () async {
      repository.getAllError = StateError('unexpected');
      final vm = buildListVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      expect(vm.state.value.status, TodoListStatus.error);
      expect(vm.state.value.errorMessage, 'Failed to load todos');
      expect(vm.state.value.errorMessage, isNot(contains('unexpected')));
    });

    test(
      'non-Failure mutation errors surface a generic operation error',
      () async {
        final todo = makeTodo('t1');
        repository.seed(todo);
        repository.updateError = StateError('disk exploded');
        final vm = buildListVm();
        addTearDown(vm.onClose);
        await pumpEventQueue();

        final ok = await vm.toggleCompletion(todo);
        await pumpEventQueue();

        expect(ok, isFalse);
        expect(vm.state.value.operationErrorMessage, 'Operation failed');
        expect(
          vm.state.value.operationErrorMessage,
          isNot(contains('exploded')),
        );
      },
    );

    test('cancels its subscription on close', () async {
      final vm = buildListVm();
      await pumpEventQueue();
      vm.onClose();

      repository.seed(makeTodo('t1'));
      await pumpEventQueue();

      // State must not be touched after disposal.
      expect(vm.state.value.todos, isEmpty);
    });
  });

  group('TodoFormViewModel', () {
    test('add mode starts ready with an empty form', () async {
      final vm = buildFormVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      expect(vm.isUpdate, isFalse);
      expect(vm.state.value.status, TodoFormStatus.ready);
      expect(vm.state.value.isDirty, isFalse);
    });

    test('submit creates a real todo and reaches success', () async {
      final vm = buildFormVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      vm.updateTitle('  Buy milk  ');
      vm.updateDescription('  2 liters ');
      final ok = await vm.submit();

      expect(ok, isTrue);
      expect(vm.state.value.status, TodoFormStatus.success);
      final todos = await repository.getAll();
      expect(todos.single.title, 'Buy milk');
      expect(todos.single.description, '2 liters');
    });

    test(
      'validation failure sets field errors and skips persistence',
      () async {
        final vm = buildFormVm();
        addTearDown(vm.onClose);
        await pumpEventQueue();

        vm.updateTitle('   ');
        final ok = await vm.submit();

        expect(ok, isFalse);
        expect(vm.state.value.titleError, 'Title is required');
        expect(repository.createCallCount, 0);
      },
    );

    test('rejects over-limit input via domain rules', () async {
      final vm = buildFormVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();

      vm.updateTitle('x' * 101);
      final ok = await vm.submit();

      expect(ok, isFalse);
      expect(vm.state.value.titleError, contains('100'));
      expect(repository.createCallCount, 0);
    });

    test('duplicate submit while in flight is ignored', () async {
      final vm = buildFormVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();
      vm.updateTitle('Task');

      final first = vm.submit();
      final second = vm.submit();

      expect(await second, isFalse);
      expect(await first, isTrue);
      expect(repository.createCallCount, 1);
    });

    test('failed submit exposes error and allows retry', () async {
      final vm = buildFormVm();
      addTearDown(vm.onClose);
      await pumpEventQueue();
      vm.updateTitle('Retry me');

      repository.createError = const StorageFailure('write failed');
      expect(await vm.submit(), isFalse);
      expect(vm.state.value.status, TodoFormStatus.failure);
      expect(vm.state.value.submitErrorMessage, 'write failed');

      repository.createError = null;
      expect(await vm.submit(), isTrue);
      expect(vm.state.value.status, TodoFormStatus.success);
      expect(repository.createCallCount, 2);
    });

    group('update mode', () {
      test('loads the existing todo into editable fields', () async {
        final todo = makeTodo('u1', title: 'Existing');
        repository.seed(todo.copyWith(description: 'notes'));
        final vm = buildFormVm(todoId: 'u1');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        expect(vm.isUpdate, isTrue);
        expect(vm.state.value.status, TodoFormStatus.ready);
        expect(vm.state.value.title, 'Existing u1');
        expect(vm.state.value.description, 'notes');
        expect(vm.state.value.isDirty, isFalse);
      });

      test('non-Failure load errors surface a sanitized message', () async {
        repository.getByIdError = StateError('corrupt');
        final vm = buildFormVm(todoId: 'u1');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        expect(vm.state.value.status, TodoFormStatus.failure);
        expect(vm.state.value.submitErrorMessage, 'Failed to load todo');
      });

      test('non-Failure submit errors surface a sanitized message', () async {
        final vm = buildFormVm();
        addTearDown(vm.onClose);
        await pumpEventQueue();
        vm.updateTitle('Task');
        repository.createError = StateError('io');

        final ok = await vm.submit();

        expect(ok, isFalse);
        expect(vm.state.value.status, TodoFormStatus.failure);
        expect(vm.state.value.submitErrorMessage, 'Failed to save todo');
      });

      test('missing record surfaces a failure state', () async {
        final vm = buildFormVm(todoId: 'nope');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        expect(vm.state.value.status, TodoFormStatus.failure);
        expect(vm.state.value.submitErrorMessage, 'Todo not found');
      });

      test('unchanged submit is a successful no-op', () async {
        repository.seed(makeTodo('u1'));
        final vm = buildFormVm(todoId: 'u1');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        final ok = await vm.submit();

        expect(ok, isTrue);
        expect(vm.state.value.status, TodoFormStatus.success);
        expect(repository.updateCallCount, 0);
      });

      test('edits persist through UpdateTodo preserving identity', () async {
        final original = makeTodo('u1');
        repository.seed(original);
        final vm = buildFormVm(todoId: 'u1');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        vm.updateTitle('Renamed');
        vm.setCompleted(true);
        final ok = await vm.submit();

        expect(ok, isTrue);
        final saved = await repository.getById('u1');
        expect(saved.id, 'u1');
        expect(saved.createdAt, original.createdAt);
        expect(saved.title, 'Renamed');
        expect(saved.isCompleted, isTrue);
        expect(repository.updateCallCount, 1);
      });

      test('clearing the description persists null', () async {
        repository.seed(makeTodo('u1').copyWith(description: 'old'));
        final vm = buildFormVm(todoId: 'u1');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        vm.updateDescription('   ');
        expect(vm.state.value.isDirty, isTrue);
        await vm.submit();

        expect((await repository.getById('u1')).description, isNull);
      });
    });

    group('stale-form concurrency', () {
      test('external completion toggle survives a stale form submit', () async {
        repository.seed(makeTodo('s1', title: 'Stale'));
        final vm = buildFormVm(todoId: 's1');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        // Simulates the list completion toggle while the form is open.
        await updateTodo(id: 's1', isCompleted: true);

        vm.updateTitle('Renamed');
        expect(await vm.submit(), isTrue);

        final saved = await repository.getById('s1');
        expect(saved.title, 'Renamed');
        expect(saved.isCompleted, isTrue);
      });

      test('external description edit survives a title-only submit', () async {
        repository.seed(makeTodo('s2').copyWith(description: 'orig'));
        final vm = buildFormVm(todoId: 's2');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        await updateTodo(id: 's2', description: 'external');
        vm.updateTitle('Mine');
        expect(await vm.submit(), isTrue);

        final saved = await repository.getById('s2');
        expect(saved.title, 'Mine');
        expect(saved.description, 'external');
      });

      test('same-field conflict resolves last-write-wins', () async {
        repository.seed(makeTodo('s3', title: 'Original'));
        final vm = buildFormVm(todoId: 's3');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        await updateTodo(id: 's3', title: 'External title');
        vm.updateTitle('Form title');
        expect(await vm.submit(), isTrue);

        expect((await repository.getById('s3')).title, 'Form title');
      });

      test(
        'explicit description clearing preserves external title edit',
        () async {
          repository.seed(makeTodo('s4').copyWith(description: 'old'));
          final vm = buildFormVm(todoId: 's4');
          addTearDown(vm.onClose);
          await pumpEventQueue();

          await updateTodo(id: 's4', title: 'External rename');
          vm.updateDescription('   ');
          expect(await vm.submit(), isTrue);

          final saved = await repository.getById('s4');
          expect(saved.description, isNull);
          expect(saved.title, 'External rename');
        },
      );

      test('concurrent deletion surfaces a not-found failure', () async {
        repository.seed(makeTodo('s5'));
        final vm = buildFormVm(todoId: 's5');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        vm.updateTitle('Too late');
        await deleteTodo('s5');

        expect(await vm.submit(), isFalse);
        expect(vm.state.value.status, TodoFormStatus.failure);
        expect(vm.state.value.submitErrorMessage, 'Todo not found');
      });

      test('queue recovers after a failed update and retry succeeds', () async {
        repository.seed(makeTodo('s6'));
        final vm = buildFormVm(todoId: 's6');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        vm.updateTitle('First attempt');
        repository.updateError = const StorageFailure('disk full');
        expect(await vm.submit(), isFalse);
        expect(vm.state.value.status, TodoFormStatus.failure);

        repository.updateError = null;
        expect(await vm.submit(), isTrue);
        expect(vm.state.value.status, TodoFormStatus.success);
        expect((await repository.getById('s6')).title, 'First attempt');
      });

      test(
        'unchanged stale submit is a no-op that preserves external edits',
        () async {
          repository.seed(makeTodo('s7'));
          final vm = buildFormVm(todoId: 's7');
          addTearDown(vm.onClose);
          await pumpEventQueue();

          await updateTodo(id: 's7', isCompleted: true);
          final before = repository.updateCallCount;

          expect(await vm.submit(), isTrue);
          expect(repository.updateCallCount, before);
          expect((await repository.getById('s7')).isCompleted, isTrue);
        },
      );

      test('onClose during a pending update submit resolves safely', () async {
        repository.seed(makeTodo('s8'));
        final gate = Completer<void>();
        final slowRepo = _GatedUpdateRepository(repository, gate.future);
        final vm = TodoFormViewModel(
          createTodo: createTodo,
          updateTodo: UpdateTodo(slowRepo),
          getTodoById: getTodoById,
          todoId: 's8',
        )..onInit();
        await pumpEventQueue();
        vm.updateTitle('Gated update');

        final submitFuture = vm.submit();
        vm.onClose();
        gate.complete();
        expect(await submitFuture, isTrue);
        expect((await repository.getById('s8')).title, 'Gated update');
      });
    });

    test('form instances do not share mutable state', () async {
      final a = buildFormVm();
      final b = buildFormVm();
      addTearDown(a.onClose);
      addTearDown(b.onClose);
      await pumpEventQueue();

      a.updateTitle('Only A');
      expect(b.state.value.title, '');
      expect(a.state.value.title, 'Only A');
    });

    test('onClose during a pending submit does not corrupt state', () async {
      final gate = Completer<void>();
      final slowRepo = _GatedCreateRepository(repository, gate.future);
      final vm = TodoFormViewModel(
        createTodo: CreateTodo(slowRepo),
        updateTodo: updateTodo,
        getTodoById: getTodoById,
      )..onInit();
      await pumpEventQueue();
      vm.updateTitle('Gated');

      final submitFuture = vm.submit();
      vm.onClose();
      gate.complete();
      expect(await submitFuture, isTrue);
    });

    group('lifecycle and resources', () {
      test('update-mode load populates the owned text controllers', () async {
        repository.seed(
          makeTodo('u1', title: 'Existing').copyWith(description: 'notes'),
        );
        final vm = buildFormVm(todoId: 'u1');
        addTearDown(vm.onClose);
        await pumpEventQueue();

        expect(vm.titleController.text, 'Existing u1');
        expect(vm.descriptionController.text, 'notes');
      });

      test('onClose disposes text controllers', () {
        final vm = buildFormVm();
        vm.onInit();
        vm.onClose();

        expect(() => vm.titleController.text = 'x', throwsA(anything));
        expect(() => vm.descriptionController.text = 'x', throwsA(anything));
      });

      test('mutations are no-ops after onClose', () async {
        final vm = buildFormVm();
        vm.onInit();
        await pumpEventQueue();
        vm.onClose();

        final before = vm.state.value;
        vm.updateTitle('late');
        vm.updateDescription('late');
        vm.setCompleted(true);
        expect(await vm.submit(), isFalse);
        expect(vm.state.value.title, before.title);
        expect(vm.state.value.status, before.status);
      });

      test(
        'state updates never rewrite controller text (no sync loops)',
        () async {
          repository.seed(makeTodo('u1'));
          final vm = buildFormVm(todoId: 'u1');
          addTearDown(vm.onClose);
          await pumpEventQueue();
          final loaded = vm.titleController.text;

          // Simulates the widget writing user input into the controller,
          // which is the only path that mutates controller text.
          vm.titleController.text = 'User typed';
          vm.updateTitle('User typed');
          vm.setCompleted(true);
          vm.updateDescription('d');

          expect(vm.titleController.text, 'User typed');
          expect(vm.titleController.text, isNot(loaded));
        },
      );
    });
  });
}

/// Wraps [InMemoryTodoRepository] and holds create calls until [gate] completes.
class _GatedCreateRepository extends InMemoryTodoRepository {
  _GatedCreateRepository(this._inner, this._gate);

  final InMemoryTodoRepository _inner;
  final Future<void> _gate;

  @override
  Future<TodoEntity> create(TodoEntity todo) async {
    await _gate;
    return _inner.create(todo);
  }

  @override
  Future<List<TodoEntity>> getAll() => _inner.getAll();

  @override
  Stream<List<TodoEntity>> watchAll() => _inner.watchAll();

  @override
  Future<TodoEntity> getById(String id) => _inner.getById(id);

  @override
  Future<TodoEntity> update(TodoEntity todo) => _inner.update(todo);

  @override
  Future<void> delete(String id) => _inner.delete(id);
}

/// Wraps [InMemoryTodoRepository] and holds update calls until [gate] completes.
class _GatedUpdateRepository extends InMemoryTodoRepository {
  _GatedUpdateRepository(this._inner, this._gate);

  final InMemoryTodoRepository _inner;
  final Future<void> _gate;

  @override
  Future<TodoEntity> update(TodoEntity todo) async {
    await _gate;
    return _inner.update(todo);
  }

  @override
  Future<List<TodoEntity>> getAll() => _inner.getAll();

  @override
  Stream<List<TodoEntity>> watchAll() => _inner.watchAll();

  @override
  Future<TodoEntity> getById(String id) => _inner.getById(id);

  @override
  Future<TodoEntity> create(TodoEntity todo) => _inner.create(todo);

  @override
  Future<void> delete(String id) => _inner.delete(id);
}
