import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/core/theme.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/presentation/wants/widgets/cooling_badge.dart';

import '../../helpers/builders.dart';

Future<void> pumpBadge(
  WidgetTester tester,
  WantItem item, {
  bool expanded = false,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(),
      home: Scaffold(
        body: SizedBox(
          width: 600,
          child: CoolingBadge(item: item, expanded: expanded),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('冷却の設定が無ければ何も出さない', (tester) async {
    await pumpBadge(tester, buildItem());

    expect(find.textContaining('❄'), findsNothing);
  });

  testWidgets('残り日数を出す', (tester) async {
    await pumpBadge(
      tester,
      buildCoolingItem(
        total: const Duration(days: 30),
        elapsed: const Duration(days: 12, hours: 12),
      ),
    );

    expect(find.text('❄ あと17日'), findsOneWidget);
  });

  testWidgets('残りが1日を切れば時間で出す', (tester) async {
    await pumpBadge(
      tester,
      buildCoolingItem(
        total: const Duration(days: 1),
        elapsed: const Duration(hours: 20, minutes: 30),
      ),
    );

    expect(find.text('❄ あと3時間'), findsOneWidget);
  });

  testWidgets('冷却が明けたら判断を促す', (tester) async {
    await pumpBadge(
      tester,
      buildCoolingItem(
        total: const Duration(days: 7),
        elapsed: const Duration(days: 9),
      ),
    );

    expect(find.text('❄ 冷却完了 判断のとき'), findsOneWidget);
  });

  testWidgets('明けたものは色が変わる', (tester) async {
    await pumpBadge(
      tester,
      buildCoolingItem(
        total: const Duration(days: 7),
        elapsed: const Duration(days: 3),
      ),
    );
    final running =
        tester.widget<Text>(find.textContaining('❄')).style!.color;

    await pumpBadge(
      tester,
      buildCoolingItem(
        total: const Duration(days: 7),
        elapsed: const Duration(days: 9),
      ),
    );
    final finished =
        tester.widget<Text>(find.textContaining('❄')).style!.color;

    expect(running, AppTheme.cool);
    expect(finished, AppTheme.accent);
  });

  group('展開表示', () {
    testWidgets('進捗バーと冷却の長さ、開始と終了の日時が出る', (tester) async {
      await pumpBadge(
        tester,
        buildCoolingItem(
          total: const Duration(days: 30),
          elapsed: const Duration(days: 12, hours: 12),
        ),
        expanded: true,
      );

      expect(find.text('❄ あと17日'), findsOneWidget);
      expect(find.text('30日の冷却'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.textContaining('→'), findsOneWidget);
    });

    testWidgets('進捗は経過に比例する', (tester) async {
      await pumpBadge(
        tester,
        buildCoolingItem(
          total: const Duration(days: 10),
          elapsed: const Duration(days: 5),
        ),
        expanded: true,
      );

      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, closeTo(0.5, 0.01));
    });

    testWidgets('明けていれば進捗は満了', (tester) async {
      await pumpBadge(
        tester,
        buildCoolingItem(
          total: const Duration(days: 10),
          elapsed: const Duration(days: 20),
        ),
        expanded: true,
      );

      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 1.0);
    });

    testWidgets('設定が無ければ展開しても何も出さない', (tester) async {
      await pumpBadge(tester, buildItem(), expanded: true);

      expect(find.byType(LinearProgressIndicator), findsNothing);
    });
  });
}
