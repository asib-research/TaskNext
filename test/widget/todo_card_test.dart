import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/theme/app_theme.dart';
import 'package:task_next/features/todo/domain/entities/todo_entity.dart';
import 'package:task_next/features/todo/presentation/widgets/todo_card.dart';

void main() {
  final t0 = DateTime.utc(2026, 1, 1, 10);

  TodoEntity makeTodo({
    String id = 't1',
    String title = 'Buy milk',
    String? description = '2 liters',
    bool completed = false,
  }) => TodoEntity.reconstitute(
    id: id,
    title: title,
    description: description,
    isCompleted: completed,
    createdAt: t0,
    updatedAt: t0,
  );

  Widget wrap(TodoEntity todo, {bool isPending = false}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: TodoCard(
          todo: todo,
          isPending: isPending,
          onToggle: (_) {},
          onEdit: () {},
          onDelete: () {},
        ),
      ),
    );
  }

  group('TodoCard', () {
    testWidgets('renders title and description', (tester) async {
      await tester.pumpWidget(wrap(makeTodo()));
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('2 liters'), findsOneWidget);
    });

    testWidgets('omits description block when null', (tester) async {
      await tester.pumpWidget(wrap(makeTodo(description: null)));
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('2 liters'), findsNothing);
      expect(find.byType(Column), findsWidgets);
    });

    testWidgets('completed task shows strikethrough and muted color', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(makeTodo(completed: true)));
      final title = tester.widget<Text>(find.text('Buy milk'));
      expect(title.style?.decoration, TextDecoration.lineThrough);
      expect(
        title.style?.color,
        AppTheme.lightTheme.colorScheme.onSurfaceVariant,
      );
    });

    testWidgets('incomplete task has no strikethrough', (tester) async {
      await tester.pumpWidget(wrap(makeTodo()));
      final title = tester.widget<Text>(find.text('Buy milk'));
      expect(
        title.style?.decoration ?? TextDecoration.none,
        TextDecoration.none,
      );
    });

    testWidgets('exposes accessible completion semantics', (tester) async {
      await tester.pumpWidget(wrap(makeTodo()));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Mark "Buy milk" as completed',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(wrap(makeTodo(completed: true)));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Mark "Buy milk" as not completed',
        ),
        findsOneWidget,
      );
    });

    testWidgets('checkbox reports the inverted completion value', (
      tester,
    ) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: TodoCard(
              todo: makeTodo(),
              isPending: false,
              onToggle: (v) => result = v,
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      );
      await tester.tap(find.byType(Checkbox));
      expect(result, isTrue);
    });

    testWidgets('edit and delete actions fire their callbacks', (tester) async {
      var edits = 0;
      var deletes = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: TodoCard(
              todo: makeTodo(),
              isPending: false,
              onToggle: (_) {},
              onEdit: () => edits++,
              onDelete: () => deletes++,
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.edit_outlined));
      expect(edits, 1);
      await tester.tap(find.byIcon(Icons.delete_outline));
      expect(deletes, 1);
      // Tapping the text body also triggers edit.
      await tester.tap(find.text('Buy milk'));
      expect(edits, 2);
    });

    testWidgets('pending state disables all interactions', (tester) async {
      var edits = 0;
      var deletes = 0;
      var toggles = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: TodoCard(
              todo: makeTodo(),
              isPending: true,
              onToggle: (_) => toggles++,
              onEdit: () => edits++,
              onDelete: () => deletes++,
            ),
          ),
        ),
      );

      final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
      expect(checkbox.onChanged, isNull);
      for (final icon in [Icons.edit_outlined, Icons.delete_outline]) {
        final button = tester.widget<IconButton>(
          find.ancestor(
            of: find.byIcon(icon),
            matching: find.byType(IconButton),
          ),
        );
        expect(button.onPressed, isNull, reason: '$icon should be disabled');
      }
    });

    testWidgets('long title and description render without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        wrap(
          makeTodo(
            title: 'A very long task title that keeps going and going',
            description:
                'Line one of a long description.\n'
                'Line two adds more text.\n'
                'Line three continues the story.',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('A very long task title'), findsOneWidget);
    });

    testWidgets('renders in dark theme', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: TodoCard(
              todo: makeTodo(completed: true),
              isPending: false,
              onToggle: (_) {},
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      );
      final title = tester.widget<Text>(find.text('Buy milk'));
      expect(
        title.style?.color,
        AppTheme.darkTheme.colorScheme.onSurfaceVariant,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
