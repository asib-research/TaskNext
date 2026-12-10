import 'package:hive_ce/hive_ce.dart';

import '../../../../core/errors/failures.dart';
import '../models/todo_model.dart';

/// Hive-backed persistence for [TodoModel] records keyed by todo id.
class TodoLocalDataSource {
  TodoLocalDataSource(this._box);

  final Box<TodoModel> _box;

  Future<TodoModel?> getById(String id) async => _box.get(id);

  Future<List<TodoModel>> getAll() async => _box.values.toList();

  Future<void> create(TodoModel model) async {
    if (_box.containsKey(model.id)) {
      throw const ConflictFailure('A todo with this id already exists');
    }
    await _box.put(model.id, model);
  }

  Future<void> update(TodoModel model) async {
    if (!_box.containsKey(model.id)) {
      throw const NotFoundFailure('Todo not found');
    }
    await _box.put(model.id, model);
  }

  Future<void> delete(String id) async {
    if (!_box.containsKey(id)) {
      throw const NotFoundFailure('Todo not found');
    }
    await _box.delete(id);
  }

  Stream<List<TodoModel>> watchAll() {
    return _box.watch().map((_) => _box.values.toList());
  }
}
