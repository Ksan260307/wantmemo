import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/core/theme.dart';
import 'package:want_lab/domain/models/want_status.dart';
import 'package:want_lab/presentation/wants/widgets/status_chip.dart';

Future<void> pumpChip(WidgetTester tester, WantStatus status) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(),
      home: Scaffold(body: StatusChip(status: status)),
    ),
  );
}

void main() {
  testWidgets('どのステータスも絵文字とラベルで表示される', (tester) async {
    for (final status in WantStatus.values) {
      await pumpChip(tester, status);

      expect(
        find.text('${status.emoji} ${status.label}'),
        findsOneWidget,
        reason: '$status の表示',
      );
    }
  });

  testWidgets('ステータスごとに色が変わる', (tester) async {
    await pumpChip(tester, WantStatus.want);
    final want = tester
        .widget<Text>(find.textContaining('欲しい'))
        .style!
        .color;

    await pumpChip(tester, WantStatus.cooling);
    final cooling = tester
        .widget<Text>(find.textContaining('冷却中'))
        .style!
        .color;

    expect(want, WantStatus.want.color);
    expect(cooling, WantStatus.cooling.color);
    expect(want, isNot(cooling));
  });

  testWidgets('購入済みのラベルが出る', (tester) async {
    await pumpChip(tester, WantStatus.bought);

    expect(find.text('🎁 購入済み'), findsOneWidget);
  });
}
