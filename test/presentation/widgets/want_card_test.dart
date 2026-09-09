import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/core/theme.dart';
import 'package:want_lab/domain/models/want_category.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/domain/models/want_status.dart';
import 'package:want_lab/presentation/wants/widgets/cooling_badge.dart';
import 'package:want_lab/presentation/wants/widgets/desire_bar.dart';
import 'package:want_lab/presentation/wants/widgets/want_card.dart';

import '../../helpers/builders.dart';

Future<void> pumpCard(
  WidgetTester tester,
  WantItem item, {
  VoidCallback? onTap,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(),
      home: Scaffold(
        body: SizedBox(
          width: 500,
          child: WantCard(item: item, onTap: onTap ?? () {}),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('商品名と価格とステータスが出る', (tester) async {
    await pumpCard(
      tester,
      buildItem(title: 'MacBook Air', price: 168000),
    );

    expect(find.text('MacBook Air'), findsOneWidget);
    expect(find.text('¥168,000'), findsOneWidget);
    expect(find.text('🔥 欲しい'), findsOneWidget);
    expect(find.byType(DesireBar), findsOneWidget);
  });

  testWidgets('カテゴリのアイコンが出る', (tester) async {
    await pumpCard(tester, buildItem(category: WantCategory.game));

    expect(find.byIcon(WantCategory.game.icon), findsOneWidget);
  });

  testWidgets('冷却中でなければ登録からの日数が出る', (tester) async {
    final item = buildItem(
      createdAt: DateTime.now().subtract(const Duration(days: 24)),
    );

    await pumpCard(tester, item);

    expect(find.text('登録から 24日'), findsOneWidget);
    expect(find.byType(CoolingBadge), findsNothing);
  });

  testWidgets('冷却中なら残り日数が出る', (tester) async {
    await pumpCard(
      tester,
      buildCoolingItem(
        total: const Duration(days: 30),
        elapsed: const Duration(days: 12, hours: 12),
      ),
    );

    expect(find.byType(CoolingBadge), findsOneWidget);
    expect(find.text('❄ あと17日'), findsOneWidget);
    expect(find.textContaining('登録から'), findsNothing);
  });

  testWidgets('タップすると通知される', (tester) async {
    var taps = 0;
    await pumpCard(tester, buildItem(), onTap: () => taps++);

    await tester.tap(find.text('MacBook Air'));
    await tester.pumpAndSettle();

    expect(taps, 1);
  });

  testWidgets('決着のついたものは薄く表示される', (tester) async {
    double opacityOf(WidgetTester tester) =>
        tester.widget<Opacity>(find.byType(Opacity)).opacity;

    await pumpCard(tester, buildItem(status: WantStatus.want));
    expect(opacityOf(tester), 1.0);

    await pumpCard(tester, buildItem(status: WantStatus.bought));
    expect(opacityOf(tester), lessThan(1.0));

    await pumpCard(tester, buildItem(status: WantStatus.abandoned));
    expect(opacityOf(tester), lessThan(1.0));

    await pumpCard(tester, buildItem(status: WantStatus.cooling));
    expect(opacityOf(tester), 1.0);
  });

  testWidgets('長い商品名でもはみ出さない', (tester) async {
    await pumpCard(
      tester,
      buildItem(title: 'とても長い商品名' * 20),
    );

    expect(tester.takeException(), isNull);
  });
}
