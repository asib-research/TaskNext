import 'package:flutter/foundation.dart';

void logDiagnostic(String message, {Object? error}) {
  if (!kDebugMode) return;
  final suffix = error == null ? '' : ' | $error';
  debugPrint('TaskNext [$message]$suffix');
}
