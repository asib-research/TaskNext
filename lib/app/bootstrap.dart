import 'package:flutter/material.dart';

import '../core/database/app_database.dart';
import '../core/utils/app_logger.dart';
import 'app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.initialize();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    logDiagnostic('FlutterError', error: details.exception);
  };
  WidgetsBinding.instance.platformDispatcher.onError = (error, stackTrace) {
    logDiagnostic('PlatformError', error: error);
    return true;
  };

  runApp(const TaskNextApp());
}
