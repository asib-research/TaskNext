import '../../../../core/errors/failures.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/repositories/todo_repository.dart';
import '../datasources/todo_local_data_source.dart';
import '../mappers/todo_mapper.dart';

class TodoRepositoryImpl implements TodoRepository {
  TodoRepositoryImpl(this._dataSource);

  final TodoLocalDataSource _dataSource;

  @override
  Future<List<TodoEntity>> getAll() async {
    try {
      final models = await _dataSource.getAll();
      final entities = models.map(TodoMapper.toEntity).toList()
        ..sort(compareTodoEntities);
      return entities;
    } on Failure {
      rethrow;
    } catch (_) {
      throw const StorageFailure('Failed to load todos');
    }
  }

  @override
  Stream<List<TodoEntity>> watchAll() {
    return _dataSource.watchAll().map((models) {
      return models.map(TodoMapper.toEntity).toList()
        ..sort(compareTodoEntities);
    });
  }

  @override
  Future<TodoEntity> getById(String id) async {
    try {
      final model = await _dataSource.getById(id);
      if (model == null) throw const NotFoundFailure('Todo not found');
      return TodoMapper.toEntity(model);
    } on Failure {
      rethrow;
    } catch (_) {
      throw const StorageFailure('Failed to load todo');
    }
  }

  @override
  Future<TodoEntity> create(TodoEntity todo) async {
    try {
      await _dataSource.create(TodoMapper.toModel(todo));
      return todo;
    } on Failure {
      rethrow;
    } catch (_) {
      throw const StorageFailure('Failed to create todo');
    }
  }

  @override
  Future<TodoEntity> update(TodoEntity todo) async {
    try {
      await _dataSource.update(TodoMapper.toModel(todo));
      return todo;
    } on Failure {
      rethrow;
    } catch (_) {
      throw const StorageFailure('Failed to update todo');
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _dataSource.delete(id);
    } on Failure {
      rethrow;
    } catch (_) {
      throw const StorageFailure('Failed to delete todo');
    }
  }
}
