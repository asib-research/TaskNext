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

    testWidgets('secondary variant renders an OutlinedButton', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.secondary,
            onPressed: () => tapped++,
          ),
        ),
      );
      expect(find.byType(OutlinedButton), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      await tester.tap(find.text('Cancel'));
      expect(tapped, 1);
    });

    testWidgets(
      'destructive variant renders a FilledButton with error colors',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            AppButton(
              label: 'Delete',
              variant: AppButtonVariant.destructive,
              onPressed: () {},
            ),
          ),
        );
        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        final style = button.style!;
        expect(style.backgroundColor, isNotNull);
      },
    );

    testWidgets('optional icon renders alongside the label', (tester) async {
      await tester.pumpWidget(
        wrap(AppButton(label: 'Add', icon: Icons.add, onPressed: () {})),
      );
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
    });

    testWidgets('expand=false still renders an interactive button', (
      tester,
    ) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(
          Center(
            child: AppButton(
              label: 'Fit',
              expand: false,
              onPressed: () => tapped++,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Fit'));
      expect(tapped, 1);
    });

    testWidgets('meets 48dp minimum touch target', (tester) async {
      await tester.pumpWidget(wrap(AppButton(label: 'Big', onPressed: () {})));
      final size = tester.getSize(find.byType(FilledButton));
      expect(size.height, greaterThanOrEqualTo(48));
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

    testWidgets('multiline field accepts newline input', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(
          AppTextField(
            controller: controller,
            label: 'Description',
            maxLines: 4,
            hint: 'Add details',
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'line1\nline2');
      expect(controller.text, 'line1\nline2');
      expect(find.text('Add details'), findsOneWidget);
    });

    testWidgets('disabled field rejects input changes', (tester) async {
      final controller = TextEditingController(text: 'locked');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(
          AppTextField(controller: controller, label: 'Title', enabled: false),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'changed');
      expect(controller.text, 'locked');
    });

    testWidgets('shows label and configured icons', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(
          AppTextField(
            controller: controller,
            label: 'Title',
            prefixIcon: Icons.title,
          ),
        ),
      );
      expect(find.text('Title'), findsWidgets);
      expect(find.byIcon(Icons.title), findsOneWidget);
    });

    testWidgets('obscureText hides entered content', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(
          AppTextField(
            controller: controller,
            label: 'Secret',
            obscureText: true,
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'hunter2');
      expect(controller.text, 'hunter2');
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.obscureText, isTrue);
      // The obscured glyphs are what is painted, not the raw value.
      expect(editable.controller.text, 'hunter2');
    });

    testWidgets('keyboard type, action, and submission callback', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? submitted;
      await tester.pumpWidget(
        wrap(
          AppTextField(
            controller: controller,
            label: 'Title',
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onSubmitted: (v) => submitted = v,
          ),
        ),
      );
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.keyboardType, TextInputType.number);
      expect(editable.textInputAction, TextInputAction.done);

      await tester.enterText(find.byType(TextFormField), '42');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(submitted, '42');
    });

    testWidgets('maxLength is enforced without a visible counter', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(
          AppTextField(controller: controller, label: 'Title', maxLength: 5),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'abcdef');
      expect(controller.text.length, lessThanOrEqualTo(5));
      // counterText is suppressed; the raw "0/5" counter must not appear.
      expect(find.text('0/5'), findsNothing);
      expect(find.text('5/5'), findsNothing);
    });

    testWidgets('readOnly field displays but rejects edits', (tester) async {
      final controller = TextEditingController(text: 'fixed');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(
          AppTextField(controller: controller, label: 'Title', readOnly: true),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'changed');
      expect(controller.text, 'fixed');
    });

    testWidgets('suffixIcon widget renders', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(
          AppTextField(
            controller: controller,
            label: 'Title',
            suffixIcon: const Icon(Icons.clear),
          ),
        ),
      );
      expect(find.byIcon(Icons.clear), findsOneWidget);
    });

    testWidgets('external controller updates are reflected', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(AppTextField(controller: controller, label: 'Title')),
      );
      controller.text = 'programmatic';
      await tester.pump();
      expect(find.text('programmatic'), findsOneWidget);
    });
  });

  group('AppLoadingIndicator', () {
    testWidgets('renders progress indicator with semantics', (tester) async {
      await tester.pumpWidget(wrap(const AppLoadingIndicator()));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    });

    testWidgets('honours a custom semantics label', (tester) async {
      await tester.pumpWidget(
        wrap(const AppLoadingIndicator(semanticsLabel: 'Syncing')),
      );
      expect(find.bySemanticsLabel('Syncing'), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsNothing);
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

    testWidgets('renders without optional message or action', (tester) async {
      await tester.pumpWidget(
        wrap(const AppEmptyState(icon: Icons.inbox, title: 'Nothing here')),
      );
      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(tester.takeException(), isNull);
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

    testWidgets('renders without retry and supports a custom title', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const AppErrorState(
            title: 'Task unavailable',
            message: 'Todo not found',
          ),
        ),
      );
      expect(find.text('Task unavailable'), findsOneWidget);
      expect(find.text('Todo not found'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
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

    testWidgets('barrier dismissal resolves false without mutating', (
      tester,
    ) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showAppConfirmationDialog(
                  context,
                  title: 'Delete task',
                  message: 'Permanent.',
                  confirmLabel: 'Delete',
                  isDestructive: true,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // Tap the modal barrier outside the dialog.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(result, isFalse);
      expect(find.text('Delete task'), findsNothing);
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
