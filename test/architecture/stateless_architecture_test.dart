import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source-level guard for the strict stateless/GetX-only architecture:
/// zero project-owned `StatefulWidget`, `State<T>`, `setState`, or
/// StatefulBuilder implementations under lib/ and test/.
///
/// Uses line-based regexes (comments are stripped first) — pragmatic and
/// deterministic; it cannot see through unusual formatting, which is
/// acceptable for a guard rail alongside `flutter analyze`.
void main() {
  final prohibited = <String, RegExp>{
    'StatefulWidget': RegExp(r'extends\s+StatefulWidget\b'),
    'State<T> implementation': RegExp(r'extends\s+State\s*<'),
    'setState': RegExp(r'\bsetState\s*\('),
    'StatefulBuilder': RegExp(r'\bStatefulBuilder\s*\('),
  };

  List<File> dartFiles(String dir) {
    return Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
  }

  for (final entry in prohibited.entries) {
    test('no ${entry.key} in project sources', () {
      final violations = <String>[];
      for (final dir in ['lib', 'test']) {
        for (final file in dartFiles(dir)) {
          final lines = file.readAsLinesSync();
          for (var i = 0; i < lines.length; i++) {
            // Strip line comments to avoid documentation false positives.
            final code = lines[i].split('//').first;
            if (entry.value.hasMatch(code)) {
              violations.add('${file.path}:${i + 1}');
            }
          }
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  }
}
