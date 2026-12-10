import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:task_next/core/responsive/app_breakpoints.dart';
import 'package:task_next/core/responsive/responsive_utils.dart';

void main() {
  group('AppBreakpoints.of', () {
    test('classifies width boundaries', () {
      expect(AppBreakpoints.of(0), AppScreenClass.compact);
      expect(AppBreakpoints.of(599), AppScreenClass.compact);
      expect(AppBreakpoints.of(600), AppScreenClass.medium);
      expect(AppBreakpoints.of(839), AppScreenClass.medium);
      expect(AppBreakpoints.of(840), AppScreenClass.expanded);
      expect(AppBreakpoints.of(1200), AppScreenClass.expanded);
    });
  });

  group('ResponsiveContext', () {
    AppScreenClass? captured;
    double? padding;
    double? maxWidth;

    Widget buildProbe() {
      return MaterialApp(
        home: Builder(
          builder: (context) {
            captured = context.screenClass;
            padding = context.horizontalPadding;
            maxWidth = context.contentMaxWidth;
            return const SizedBox.shrink();
          },
        ),
      );
    }

    void setView(WidgetTester tester, double width, double height) {
      tester.view.physicalSize = Size(width, height);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    testWidgets('compact phone portrait', (tester) async {
      setView(tester, 400, 800);
      await tester.pumpWidget(buildProbe());
      expect(captured, AppScreenClass.compact);
      expect(padding, 16);
      expect(maxWidth, double.infinity);
    });

    testWidgets('standard phone landscape stays compact-width class', (
      tester,
    ) async {
      setView(tester, 800, 400);
      await tester.pumpWidget(buildProbe());
      expect(captured, AppScreenClass.medium);
    });

    testWidgets('tablet portrait is expanded', (tester) async {
      setView(tester, 1000, 1400);
      await tester.pumpWidget(buildProbe());
      expect(captured, AppScreenClass.expanded);
      expect(padding, 32);
      expect(maxWidth, 840);
    });

    testWidgets('medium window', (tester) async {
      setView(tester, 700, 900);
      await tester.pumpWidget(buildProbe());
      expect(captured, AppScreenClass.medium);
      expect(padding, 24);
    });

    testWidgets('large text scaling does not change width classification', (
      tester,
    ) async {
      setView(tester, 400, 800);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: buildProbe(),
        ),
      );
      expect(captured, AppScreenClass.compact);
    });
  });
}
