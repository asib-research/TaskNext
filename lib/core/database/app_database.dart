import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:task_next/hive_registrar.g.dart';

import '../../features/todo/data/models/todo_model.dart';
import '../constants/database_constants.dart';
import '../utils/app_logger.dart';

/// Application-scoped Hive CE database. Initialized once during bootstrap;
/// consumers obtain the typed box via [todos].
abstract final class AppDatabase {
  static bool _initialized = false;

  /// Initializes Hive and opens the todo box. Safe to call multiple times.
  ///
  /// Pass [path] to use an isolated storage directory (tests); otherwise the
  /// Flutter application documents directory is used.
  static Future<void> initialize({String? path}) async {
    if (_initialized) return;
    try {
      if (path != null) {
        Hive.init(path);
      } else {
        await Hive.initFlutter();
      }
      if (!Hive.isAdapterRegistered(DatabaseConstants.todoTypeId)) {
        Hive.registerAdapters();
      }
      await Hive.openBox<TodoModel>(DatabaseConstants.todoBoxName);
      _initialized = true;
    } catch (error) {
      logDiagnostic('DatabaseInit', error: error);
      rethrow;
    }
  }

  static Box<TodoModel> get todos =>
      Hive.box<TodoModel>(DatabaseConstants.todoBoxName);

  /// Closes all open boxes. Intended for tests and app shutdown only.
  static Future<void> close() async {
    await Hive.close();
    _initialized = false;
  }
}
