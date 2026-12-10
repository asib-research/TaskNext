import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('light and dark themes have correct brightness', () {
      expect(AppTheme.lightTheme.brightness, Brightness.light);
      expect(AppTheme.darkTheme.brightness, Brightness.dark);
    });

    test('themes use Material 3 color schemes', () {
      expect(AppTheme.lightTheme.useMaterial3, isTrue);
      expect(AppTheme.darkTheme.useMaterial3, isTrue);
      expect(
        AppTheme.lightTheme.colorScheme.primary,
        isNot(AppTheme.darkTheme.colorScheme.primary),
      );
    });

    test('component themes are configured', () {
      final theme = AppTheme.lightTheme;
      expect(theme.appBarTheme.backgroundColor, isNotNull);
      expect(theme.cardTheme.shape, isNotNull);
      expect(theme.filledButtonTheme.style, isNotNull);
      expect(theme.inputDecorationTheme.border, isNotNull);
      expect(theme.dialogTheme.shape, isNotNull);
      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
    });

    test('light and dark scaffold backgrounds differ', () {
      expect(
        AppTheme.lightTheme.scaffoldBackgroundColor,
        isNot(AppTheme.darkTheme.scaffoldBackgroundColor),
      );
    });
  });
}
