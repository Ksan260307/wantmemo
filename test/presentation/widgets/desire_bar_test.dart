import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/core/theme.dart';
import 'package:want_lab/presentation/wants/widgets/desire_bar.dart';

Future<void> pumpBar(
  WidgetTester tester, {
  required int level,
  bool showValue = true,
  double height = 8,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(),
      home: Scaffold(
        body: SizedBox(
          width: 400,
          child: DesireBar(level: level, showValue: showValue, height: height),
        ),
      ),
    ),
  );
}

double widthFactorOf(WidgetTester tester) =>
    tester.widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
        .widthFactor!;

void main() {
  testWidgets('欲望度の数値が出る', (tester) async {
    await pumpBar(tester, level: 73);

    expect(find.text('73'), findsOneWidget);
  });

  testWidgets('showValue が false なら数値は出ない', (tester) async {
    await pumpBar(tester, level: 73, showValue: false);

    expect(find.text('73'), findsNothing);
  });

  testWidgets('バーの長さは欲望度に比例する', (tester) async {
    await pumpBar(tester, level: 73);
    expect(widthFactorOf(tester), closeTo(0.73, 0.0001));

    await pumpBar(tester, level: 0);
    expect(widthFactorOf(tester), 0.0);

    await pumpBar(tester, level: 100);
    expect(widthFactorOf(tester), 1.0);
  });

  testWidgets('範囲外の値でもバーははみ出さない', (tester) async {
    await pumpBar(tester, level: 150);
    expect(widthFactorOf(tester), 1.0);

    await pumpBar(tester, level: -20);
    expect(widthFactorOf(tester), 0.0);
  });

  testWidgets('高さを指定できる', (tester) async {
    await pumpBar(tester, level: 50, height: 20);

    final bar = tester.widget<FractionallySizedBox>(
      find.byType(FractionallySizedBox),
    );
    final inner = tester.widget<Container>(
      find.descendant(
        of: find.byWidget(bar),
        matching: find.byType(Container),
      ),
    );
    expect(inner.constraints?.maxHeight, 20);
  });

  testWidgets('欲望度が高いほど熱い色になる', (tester) async {
    await pumpBar(tester, level: 91);
    final hot = tester.widget<Text>(find.text('91')).style!.color;

    await pumpBar(tester, level: 5);
    final cold = tester.widget<Text>(find.text('5')).style!.color;

    expect(hot, AppTheme.desireColor(91));
    expect(cold, AppTheme.desireColor(5));
    expect(hot, isNot(cold));
  });
}
