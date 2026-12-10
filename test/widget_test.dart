import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/app/app.dart';

void main() {
  testWidgets('TaskNext app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskNextApp());

    expect(find.text('TaskNext'), findsOneWidget);
  });
}
