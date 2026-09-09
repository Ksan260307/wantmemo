import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/core/theme.dart';

void main() {
  group('desireColor', () {
    test('欲望度が高いほど熱い色、低いほど冷たい色になる', () {
      expect(AppTheme.desireColor(100), AppTheme.accent);
      expect(AppTheme.desireColor(80), AppTheme.accent);
      expect(AppTheme.desireColor(0), AppTheme.cool);
    });

    test('境界でだけ色が切り替わる', () {
      expect(AppTheme.desireColor(79), isNot(AppTheme.desireColor(80)));
      expect(AppTheme.desireColor(59), isNot(AppTheme.desireColor(60)));
      expect(AppTheme.desireColor(39), isNot(AppTheme.desireColor(40)));
      expect(AppTheme.desireColor(19), isNot(AppTheme.desireColor(20)));
      expect(AppTheme.desireColor(60), AppTheme.desireColor(79));
    });

    test('5段階すべてが異なる色になっている', () {
      final colors = [0, 20, 40, 60, 80].map(AppTheme.desireColor).toSet();
      expect(colors, hasLength(5));
    });
  });

  group('build', () {
    test('暗色テーマで、背景色が指定されている', () {
      final theme = AppTheme.build();
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, AppTheme.background);
      expect(theme.colorScheme.primary, AppTheme.accent);
      expect(theme.useMaterial3, isTrue);
    });
  });

  group('AppPanel', () {
    testWidgets('onTap が無くても描画できる', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppPanel(child: Text('中身'))),
        ),
      );

      expect(find.text('中身'), findsOneWidget);
    });

    testWidgets('onTap を渡すとタップできる', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppPanel(
              onTap: () => tapped++,
              child: const Text('押せる'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('押せる'));
      await tester.pumpAndSettle();

      expect(tapped, 1);
    });
  });
}
