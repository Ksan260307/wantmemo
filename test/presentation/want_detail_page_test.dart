import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/core/link_launcher.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/domain/models/want_status.dart';
import 'package:want_lab/presentation/wants/want_detail_page.dart';
import 'package:want_lab/presentation/wants/want_edit_page.dart';
import 'package:want_lab/presentation/wants/widgets/cooling_badge.dart';

import '../helpers/builders.dart';
import '../helpers/pump_app.dart';

/// 詳細画面を「戻れる」状態で開く。
Future<TestHarness> openDetail(
  WidgetTester tester, {
  required WantItem item,
}) async {
  await useLargeSurface(tester);
  final harness = await pumpApp(
    tester,
    home: PageOpener(builder: (_) => WantDetailPage(itemId: item.id)),
    seed: [item],
  );
  await openPage(tester);
  return harness;
}

void main() {
  group('表示', () {
    testWidgets('商品名・価格・ステータス・カテゴリが出る', (tester) async {
      await openDetail(tester, item: buildItem(title: 'MacBook Air'));

      expect(find.text('MacBook Air'), findsOneWidget);
      expect(find.text('¥168,000'), findsOneWidget);
      expect(find.text('🔥 欲しい'), findsOneWidget);
      expect(find.text('ガジェット'), findsOneWidget);
    });

    testWidgets('メモがあれば出る', (tester) async {
      await openDetail(tester, item: buildItem(memo: 'なぜ欲しいのか'));

      expect(find.text('メモ'), findsOneWidget);
      expect(find.text('なぜ欲しいのか'), findsOneWidget);
    });

    testWidgets('メモが無ければ欄ごと出ない', (tester) async {
      await openDetail(tester, item: buildItem());

      expect(find.text('メモ'), findsNothing);
    });

    testWidgets('記録の欄に登録日と経過日数が出る', (tester) async {
      await openDetail(
        tester,
        item: buildItem(
          createdAt: DateTime.now().subtract(const Duration(days: 24)),
        ),
      );

      expect(find.text('登録日'), findsOneWidget);
      expect(find.text('登録から'), findsOneWidget);
      expect(find.text('24日'), findsOneWidget);
      expect(find.text('最終更新'), findsOneWidget);
    });

    testWidgets('諦めたものは節約額が出る', (tester) async {
      await openDetail(
        tester,
        item: buildItem(
          price: 84800,
          status: WantStatus.abandoned,
          abandonedAt: DateTime(2026, 9, 5),
        ),
      );

      expect(find.text('諦めた日'), findsOneWidget);
      expect(find.text('節約額'), findsOneWidget);
      expect(find.text('¥84,800'), findsNWidgets(2), reason: '価格と節約額');
    });

    testWidgets('冷却中なら進捗つきで残りが出る', (tester) async {
      await openDetail(
        tester,
        item: buildCoolingItem(
          total: const Duration(days: 30),
          elapsed: const Duration(days: 12, hours: 12),
        ),
      );

      expect(find.byType(CoolingBadge), findsOneWidget);
      expect(find.text('❄ あと17日'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });
  });

  group('リンク', () {
    tearDown(LinkLauncher.reset);

    testWidgets('URL があれば開くボタンが出る', (tester) async {
      Uri? opened;
      LinkLauncher.open = (uri) async {
        opened = uri;
        return true;
      };

      await openDetail(
        tester,
        item: buildItem(url: 'https://example.com/macbook'),
      );

      await tester.tap(find.text('商品ページを開く'));
      await tester.pumpAndSettle();

      expect(opened, Uri.parse('https://example.com/macbook'));
    });

    testWidgets('URL が無ければボタンは出ない', (tester) async {
      await openDetail(tester, item: buildItem());

      expect(find.text('商品ページを開く'), findsNothing);
    });

    testWidgets('開けなければ知らせる', (tester) async {
      LinkLauncher.open = (uri) async => false;

      await openDetail(tester, item: buildItem(url: 'https://example.com'));

      await tester.tap(find.text('商品ページを開く'));
      await tester.pumpAndSettle();

      expect(find.text('リンクを開けませんでした'), findsOneWidget);
    });
  });

  group('欲望度', () {
    testWidgets('スライダーを動かすと値が変わり、履歴が残る', (tester) async {
      final harness = await openDetail(
        tester,
        item: buildItem(desireLevel: 91),
      );

      await tester.drag(find.byType(Slider), const Offset(-200, 0));
      await tester.pumpAndSettle();

      final stored = harness.wants.byId('id-1')!;
      expect(stored.desireLevel, lessThan(91));
      expect(await harness.wants.historyOf('id-1'), hasLength(2));
    });

    testWidgets('履歴が1点だけなら推移は案内のまま', (tester) async {
      await openDetail(tester, item: buildItem());

      expect(find.text('欲望度を変えると、ここに推移が残ります'), findsOneWidget);
    });

    testWidgets('変化があれば推移が描かれる', (tester) async {
      await openDetail(tester, item: buildItem(desireLevel: 91));

      await tester.drag(find.byType(Slider), const Offset(-200, 0));
      await tester.pumpAndSettle();

      expect(find.text('欲望度を変えると、ここに推移が残ります'), findsNothing);
    });
  });

  group('ステータス遷移', () {
    testWidgets('欲しい状態からの選択肢が出る', (tester) async {
      await openDetail(tester, item: buildItem());

      expect(find.text('❄ 冷却する'), findsOneWidget);
      expect(find.text('🛒 買うと決める'), findsOneWidget);
      expect(find.text('💰 諦める'), findsOneWidget);
      expect(find.text('🎁 購入した'), findsNothing);
    });

    testWidgets('冷却を始めると期間を選ばされる', (tester) async {
      final harness = await openDetail(tester, item: buildItem());

      await tester.tap(find.text('❄ 冷却する'));
      await tester.pumpAndSettle();

      expect(find.text('どれくらい待つ？'), findsOneWidget);
      expect(find.text('24時間'), findsOneWidget);

      await tester.tap(find.text('7日'));
      await tester.pumpAndSettle();

      final stored = harness.wants.byId('id-1')!;
      expect(stored.status, WantStatus.cooling);
      expect(stored.coolingHours, 24 * 7);
      expect(stored.coolingStartedAt, isNotNull);
      expect(find.text('7日の冷却を始めました'), findsOneWidget);
    });

    testWidgets('期間を選ばずに閉じれば冷却は始まらない', (tester) async {
      final harness = await openDetail(tester, item: buildItem());

      await tester.tap(find.text('❄ 冷却する'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(harness.wants.byId('id-1')!.status, WantStatus.want);
    });

    testWidgets('諦めるときは節約額を見せて確認する', (tester) async {
      final harness = await openDetail(
        tester,
        item: buildItem(price: 84800),
      );

      await tester.tap(find.text('💰 諦める'));
      await tester.pumpAndSettle();

      expect(find.text('買わないことにしますか？'), findsOneWidget);
      expect(find.text('💰 ¥84,800 の節約になります'), findsOneWidget);

      await tester.tap(find.text('諦める'));
      await tester.pumpAndSettle();

      expect(harness.wants.byId('id-1')!.status, WantStatus.abandoned);
      expect(find.text('🎉 ¥84,800 節約しました'), findsOneWidget);
    });

    testWidgets('やめれば諦めたことにはならない', (tester) async {
      final harness = await openDetail(tester, item: buildItem());

      await tester.tap(find.text('💰 諦める'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('まだ考える'));
      await tester.pumpAndSettle();

      expect(harness.wants.byId('id-1')!.status, WantStatus.want);
    });

    testWidgets('購入予定からは購入済みにできる', (tester) async {
      final harness = await openDetail(
        tester,
        item: buildItem(status: WantStatus.buy),
      );

      await tester.tap(find.text('🎁 購入した'));
      await tester.pumpAndSettle();

      final stored = harness.wants.byId('id-1')!;
      expect(stored.status, WantStatus.bought);
      expect(stored.purchasedAt, isNotNull);
      expect(find.text('🎁 購入済み'), findsOneWidget);
    });

    testWidgets('購入済みからは欲しいに戻せる', (tester) async {
      final harness = await openDetail(
        tester,
        item: buildItem(
          status: WantStatus.bought,
          purchasedAt: DateTime(2026, 9, 5),
        ),
      );

      await tester.tap(find.text('🔥 欲しいに戻す'));
      await tester.pumpAndSettle();

      final stored = harness.wants.byId('id-1')!;
      expect(stored.status, WantStatus.want);
      expect(stored.purchasedAt, isNull);
    });
  });

  group('編集と削除', () {
    testWidgets('編集画面へ進める', (tester) async {
      await openDetail(tester, item: buildItem());

      await tester.tap(find.byTooltip('編集'));
      await tester.pumpAndSettle();

      expect(find.byType(WantEditPage), findsOneWidget);
      expect(find.text('編集'), findsWidgets);
    });

    testWidgets('削除には確認が要る', (tester) async {
      final harness = await openDetail(tester, item: buildItem());

      await tester.tap(find.byTooltip('削除'));
      await tester.pumpAndSettle();

      expect(find.text('削除しますか？'), findsOneWidget);
      expect(
        find.textContaining('欲望度の記録がすべて消えます'),
        findsOneWidget,
      );

      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      expect(harness.wants.items, hasLength(1));
    });

    testWidgets('削除すると一覧へ戻る', (tester) async {
      final harness = await openDetail(tester, item: buildItem());

      await tester.tap(find.byTooltip('削除'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();

      expect(harness.wants.items, isEmpty);
      expect(find.text(PageOpener.label), findsOneWidget);
    });
  });
}
