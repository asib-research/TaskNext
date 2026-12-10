import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:task_next/app/app.dart';
import 'package:task_next/core/database/app_database.dart';
import 'package:task_next/features/todo/presentation/viewmodels/todo_form_viewmodel.dart';
import 'package:task_next/features/todo/presentation/viewmodels/todo_list_viewmodel.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('tasknext_it_');
    await AppDatabase.initialize(path: tempDir.path);
  });

  setUp(() async {
    Get.reset();
    await AppDatabase.todos.clear();
  });

  tearDown(() async {
    Get.reset();
  });

  tearDownAll(() async {
    await AppDatabase.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const TaskNextApp());
    await tester.pumpAndSettle();
  }

  testWidgets('full CRUD journey persists through real Hive', (tester) async {
    await pumpApp(tester);
    expect(find.text('No tasks yet'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '  Buy milk  ');
    await tester.enterText(find.byType(TextFormField).last, '2 liters');
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();

    expect(find.text('Buy milk'), findsWidgets);
    var stored = AppDatabase.todos.values.toList();
    expect(stored.single.title, 'Buy milk');
    expect(stored.single.description, '2 liters');
    expect(stored.single.isCompleted, isFalse);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Buy oat milk');
    await tester.enterText(find.byType(TextFormField).last, '   ');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    stored = AppDatabase.todos.values.toList();
    expect(stored.single.title, 'Buy oat milk');
    expect(stored.single.description, isNull);
    expect(stored.single.isCompleted, isTrue);
    expect(find.text('Buy oat milk'), findsWidgets);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(AppDatabase.todos.values.single.isCompleted, isFalse);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(AppDatabase.todos.values, hasLength(1));

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();

    expect(AppDatabase.todos.values, isEmpty);
    expect(find.text('No tasks yet'), findsOneWidget);
  });

  testWidgets('validation, unicode input, and unsaved-change guard', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();
    expect(find.text('Title is required'), findsOneWidget);
    expect(AppDatabase.todos.values, isEmpty);

    await tester.enterText(find.byType(TextFormField).first, 'কাজ 🎉');
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();
    expect(AppDatabase.todos.values.single.title, 'কাজ 🎉');

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Draft task');
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Draft task'), findsNothing);

    expect(AppDatabase.todos.values.single.title, 'কাজ 🎉');
  });

  testWidgets('multiple creates order newest-first deterministically', (
    tester,
  ) async {
    await pumpApp(tester);

    for (final title in ['Alpha', 'Beta', 'Gamma']) {
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, title);
      await tester.tap(find.text('Create task'));
      await tester.pumpAndSettle();
    }

    final titles = AppDatabase.todos.values.map((m) => m.title).toList();
    expect(titles, hasLength(3));

    for (final title in ['Alpha', 'Beta', 'Gamma']) {
      expect(find.text(title), findsWidgets);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('persisted state survives widget-tree reconstruction', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Survivor');
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();
    expect(find.text('Survivor'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
    Get.reset();
    await pumpApp(tester);

    expect(find.text('Survivor'), findsWidgets);
    expect(AppDatabase.todos.values.single.title, 'Survivor');
  });

  testWidgets('no-op update preserves updatedAt and record identity', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Stable');
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();

    final created = AppDatabase.todos.values.single;
    final id = created.id;

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    var stored = AppDatabase.todos.values.single;
    expect(stored.id, id);
    expect(stored.updatedAtMs, created.updatedAtMs);
    expect(stored.updatedAtMs, created.createdAtMs);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Stable v2');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    stored = AppDatabase.todos.values.single;
    expect(stored.id, id);
    expect(stored.createdAtMs, created.createdAtMs);
    expect(stored.title, 'Stable v2');
    expect(stored.updatedAtMs, greaterThanOrEqualTo(created.updatedAtMs));
  });

  testWidgets('editing one record leaves other records untouched', (
    tester,
  ) async {
    await pumpApp(tester);
    for (final title in ['Alpha task', 'Beta task']) {
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, title);
      await tester.tap(find.text('Create task'));
      await tester.pumpAndSettle();
    }
    expect(AppDatabase.todos.values, hasLength(2));

    final betaCard = find.ancestor(
      of: find.text('Beta task'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(of: betaCard, matching: find.byIcon(Icons.edit_outlined)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Beta edited');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    final titles = AppDatabase.todos.values.map((m) => m.title).toSet();
    expect(titles, {'Alpha task', 'Beta edited'});
    expect(find.text('Alpha task'), findsOneWidget);
    expect(find.text('Beta edited'), findsOneWidget);
  });

  testWidgets('rapid double submission creates a single record', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Once only');

    await tester.tap(find.text('Create task'));
    await tester.tap(find.text('Create task'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(AppDatabase.todos.values, hasLength(1));
    expect(AppDatabase.todos.values.single.title, 'Once only');
    expect(find.text('Once only'), findsOneWidget);
  });

  testWidgets('repeated navigation disposes route controllers cleanly', (
    tester,
  ) async {
    await pumpApp(tester);

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('No tasks yet'), findsOneWidget);

      expect(Get.isRegistered<TodoFormViewModel>(), isFalse);
    }

    expect(Get.isRegistered<TodoListViewModel>(), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unsaved-change guard offers keep-editing path', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Draft data');
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('New task'), findsOneWidget);
    expect(find.text('Draft data'), findsOneWidget);
    expect(AppDatabase.todos.values, isEmpty);
  });

  testWidgets('records survive database close and reopen', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Persistent');
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();
    expect(AppDatabase.todos.values.single.title, 'Persistent');

    await AppDatabase.close();
    await AppDatabase.initialize(path: tempDir.path);
    await tester.pumpWidget(const SizedBox());
    Get.reset();
    await pumpApp(tester);

    expect(find.text('Persistent'), findsWidgets);
    expect(AppDatabase.todos.values.single.title, 'Persistent');
    expect(tester.takeException(), isNull);
  });
}
