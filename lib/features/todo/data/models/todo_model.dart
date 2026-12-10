import 'package:hive_ce/hive_ce.dart';

import '../../../../core/constants/database_constants.dart';

part 'todo_model.g.dart';

@HiveType(typeId: DatabaseConstants.todoTypeId)
class TodoModel {
  TodoModel({
    required this.id,
    required this.title,
    this.description,
    required this.isCompleted,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String? description;

  @HiveField(3)
  final bool isCompleted;

  @HiveField(4)
  final int createdAtMs;

  @HiveField(5)
  final int updatedAtMs;
}
