import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:task_next/core/theme/app_theme.dart';
import 'package:task_next/core/widgets/app_button.dart';
import 'package:task_next/core/widgets/app_confirmation_dialog.dart';
import 'package:task_next/core/widgets/app_empty_state.dart';
import 'package:task_next/core/widgets/app_error_state.dart';
import 'package:task_next/core/widgets/app_loading_indicator.dart';
import 'package:task_next/core/widgets/app_snack_bar.dart';
import 'package:task_next/core/widgets/app_text_field.dart';

Widget wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: child),
  );
}

void main() {
  group('AppButton', () {
    testWidgets('renders label and invokes callback', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(AppButton(label: 'Save', onPressed: () => tapped++)),
      );
      await tester.tap(find.text('Save'));
      expect(tapped, 1);
    });

    testWidgets('loading state disables interaction', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(
          AppButton(label: 'Save', isLoading: true, onPressed: () => tapped++),
        ),
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('null onPressed renders disabled', (tester) async {
      await tester.pumpWidget(
        wrap(const AppButton(label: 'Save', onPressed: null)),
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });
  });

  group('AppTextField', () {
    testWidgets('shows validation error', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(
          SingleChildScrollView(
            child: Form(
              child: AppTextField(
                controller: controller,
                label: 'Title',
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
            ),
          ),
        ),
      );
      final form = tester.state<FormState>(find.byType(Form));
      form.validate();
      await tester.pump();
      expect(find.text('Required'), findsOneWidget);
    });

    testWidgets('accepts text input', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(AppTextField(controller: controller, label: 'Title')),
      );
      await tester.enterText(find.byType(TextFormField), 'Buy milk');
      expect(controller.text, 'Buy milk');
    });
  });

  group('AppLoadingIndicator', () {
    testWidgets('renders progress indicator with semantics', (tester) async {
      await tester.pumpWidget(wrap(const AppLoadingIndicator()));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    });
  });

  group('AppEmptyState', () {
    testWidgets('renders title, message, and action', (tester) async {
      var action = 0;
      await tester.pumpWidget(
        wrap(
          AppEmptyState(
            icon: Icons.inbox_outlined,
            title: 'No todos yet',
            message: 'Add your first task',
            actionLabel: 'Add todo',
            onAction: () => action++,
          ),
        ),
      );
      expect(find.text('No todos yet'), findsOneWidget);
      expect(find.text('Add your first task'), findsOneWidget);
      await tester.tap(find.text('Add todo'));
      expect(action, 1);
    });
  });

  group('AppErrorState', () {
    testWidgets('renders message and retry', (tester) async {
      var retries = 0;
      await tester.pumpWidget(
        wrap(
          AppErrorState(message: 'Failed to load', onRetry: () => retries++),
        ),
      );
      expect(find.text('Failed to load'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retries, 1);
    });
  });

  group('showAppConfirmationDialog', () {
    testWidgets('confirm returns true, cancel returns false', (tester) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showAppConfirmationDialog(
                  context,
                  title: 'Delete todo?',
                  message: 'This cannot be undone.',
                  confirmLabel: 'Delete',
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Delete todo?'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(result, isTrue);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets('renders Cancel left of Delete in one horizontal Row', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppConfirmationDialog(
                context,
                title: 'Delete task?',
                message: 'This task will be permanently deleted.',
                confirmLabel: 'Delete',
                isDestructive: true,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final row = tester.widget<Row>(find.byType(Row).last);
      expect(row.mainAxisAlignment, MainAxisAlignment.end);

      final cancel = tester.getTopLeft(find.text('Cancel'));
      final delete = tester.getTopLeft(find.text('Delete'));
      // Same row: vertical centers align within button height tolerance.
      expect((cancel.dy - delete.dy).abs(), lessThan(48));
      expect(cancel.dx, lessThan(delete.dx));
      expect(tester.takeException(), isNull);
    });

    testWidgets('does not overflow at 320px with large text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppConfirmationDialog(
                context,
                title: 'Discard changes?',
                message: 'You have unsaved changes that will be lost.',
                confirmLabel: 'Discard',
                isDestructive: true,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Discard'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('showAppSnackBar', () {
    testWidgets('shows message and replaces a visible snackbar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  showAppSnackBar(context, 'Saved');
                  showAppSnackBar(context, 'Failed', isError: true);
                },
                child: const Text('trigger'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('trigger'));
      await tester.pump();

      expect(find.text('Failed'), findsOneWidget);
      expect(find.text('Saved'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
