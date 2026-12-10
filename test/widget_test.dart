import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/app/app.dart';
import 'package:task_next/core/database/app_database.dart';

void main() {
  late Directory tempDir;

  // Real file I/O runs outside the fake-async widget-test zone.
  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('tasknext_smoke_');
  });

  tearDownAll(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  testWidgets('TaskNext app smoke test', (WidgetTester tester) async {
    await tester.runAsync(() => AppDatabase.initialize(path: tempDir.path));
    addTearDown(() => tester.runAsync(() => AppDatabase.close()));

    await tester.pumpWidget(const TaskNextApp());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('TaskNext'), findsOneWidget);
    expect(find.text('No tasks yet'), findsOneWidget);
  });
}
