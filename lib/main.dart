import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const TaskNextApp());
}

class TaskNextApp extends StatelessWidget {
  const TaskNextApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskNext',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const Scaffold(body: Center(child: Text('TaskNext'))),
    );
  }
}
