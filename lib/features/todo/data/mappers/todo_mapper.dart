import '../../domain/entities/todo_entity.dart';
import '../models/todo_model.dart';

abstract final class TodoMapper {
  static TodoModel toModel(TodoEntity entity) {
    return TodoModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      isCompleted: entity.isCompleted,
      createdAtMs: entity.createdAt.millisecondsSinceEpoch,
      updatedAtMs: entity.updatedAt.millisecondsSinceEpoch,
    );
  }

  static TodoEntity toEntity(TodoModel model) {
    return TodoEntity.reconstitute(
      id: model.id,
      title: model.title,
      description: model.description,
      isCompleted: model.isCompleted,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        model.createdAtMs,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        model.updatedAtMs,
        isUtc: true,
      ),
    );
  }
}
