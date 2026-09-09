import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/core/theme.dart';
import 'package:want_lab/domain/models/desire_history.dart';
import 'package:want_lab/presentation/wants/widgets/desire_history_chart.dart';

import '../../helpers/builders.dart';

const String placeholder = '欲望度を変えると、ここに推移が残ります';

Future<void> pumpChart(WidgetTester tester, List<DesireHistory> history) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(),
      home: Scaffold(
        body: SizedBox(width: 600, child: DesireHistoryChart(history: history)),
      ),
    ),
  );
}

List<DesireHistory> series(Map<DateTime, int> points) {
  var index = 0;
  return [
    for (final entry in points.entries)
      buildHistory(
        id: 'h${index++}',
        desireLevel: entry.value,
        recordedAt: entry.key,
      ),
  ];
}

void main() {
  testWidgets('記録が無ければ案内を出す', (tester) async {
    await pumpChart(tester, const []);

    expect(find.text(placeholder), findsOneWidget);
  });

  testWidgets('記録が1点だけでも案内のまま', (tester) async {
    await pumpChart(
      tester,
      series({DateTime(2026, 9): 91}),
    );

    expect(find.text(placeholder), findsOneWidget);
  });

  testWidgets('2点以上で推移を描き、最初と最後の日付を出す', (tester) async {
    await pumpChart(
      tester,
      series({
        DateTime(2026, 9): 91,
        DateTime(2026, 9, 5): 87,
        DateTime(2026, 9, 20): 42,
      }),
    );

    expect(find.text(placeholder), findsNothing);
    expect(find.text('09/01'), findsOneWidget);
    expect(find.text('09/20'), findsOneWidget);
  });

  testWidgets('同じ時刻に集中していても描画で落ちない', (tester) async {
    final at = DateTime(2026, 9);
    await pumpChart(tester, [
      buildHistory(id: 'a', desireLevel: 10, recordedAt: at),
      buildHistory(id: 'b', desireLevel: 90, recordedAt: at),
    ]);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('09/01'), findsNWidgets(2));
  });

  testWidgets('欲望度が0や100でも描画で落ちない', (tester) async {
    await pumpChart(
      tester,
      series({
        DateTime(2026, 9): 0,
        DateTime(2026, 9, 2): 100,
        DateTime(2026, 9, 3): 0,
      }),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
