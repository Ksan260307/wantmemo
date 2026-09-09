import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/want_status.dart';
import 'package:want_lab/presentation/wants/want_detail_page.dart';
import 'package:want_lab/presentation/wants/want_edit_page.dart';
import 'package:want_lab/presentation/wants/wants_page.dart';
import 'package:want_lab/presentation/wants/widgets/want_card.dart';

import '../helpers/builders.dart';
import '../helpers/fake_want_repository.dart';
import '../helpers/pump_app.dart';

List<String> titlesInOrder(WidgetTester tester) => tester
    .widgetList<WantCard>(find.byType(WantCard))
    .map((card) => card.item.title)
    .toList();

void main() {
  group('読み込み', () {
    testWidgets('読み込み中はスピナーを出す', (tester) async {
      await pumpApp(tester, home: const WantsPage(), settle: false);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('失敗したら理由と再試行を出す', (tester) async {
      final repository = FakeWantRepository()..failOnFetch = true;

      await pumpApp(
        tester,
        home: const WantsPage(),
        repository: repository,
      );

      expect(find.text('データを読み込めませんでした'), findsOneWidget);
      expect(find.text('再試行'), findsOneWidget);
    });

    testWidgets('再試行で復帰できる', (tester) async {
      final repository = FakeWantRepository()..failOnFetch = true;
      await pumpApp(
        tester,
        home: const WantsPage(),
        repository: repository,
        seed: [buildItem(title: 'MacBook Air')],
      );

      repository.failOnFetch = false;
      await tester.tap(find.text('再試行'));
      await tester.pumpAndSettle();

      expect(find.text('データを読み込めませんでした'), findsNothing);
      expect(find.text('MacBook Air'), findsOneWidget);
    });
  });

  group('空のとき', () {
    testWidgets('コンセプトと登録ボタンを出す', (tester) async {
      await pumpApp(tester, home: const WantsPage());

      expect(find.text('欲しいものは、まだ0件'), findsOneWidget);
      expect(find.textContaining('欲しいを、研究する。'), findsOneWidget);
      expect(find.text('欲しいものを登録'), findsOneWidget);
    });

    testWidgets('登録ボタンから登録画面へ進める', (tester) async {
      await pumpApp(tester, home: const WantsPage());

      await tester.tap(find.text('欲しいものを登録'));
      await tester.pumpAndSettle();

      expect(find.byType(WantEditPage), findsOneWidget);
    });

    testWidgets('絞り込んだ結果が空なら、そのステータス名で伝える', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [buildItem(title: 'MacBook Air')],
      );

      await tester.tap(find.textContaining('購入済み'));
      await tester.pumpAndSettle();

      expect(find.text('購入済みのものはありません'), findsOneWidget);
      expect(find.text('欲しいものを登録'), findsNothing);
    });
  });

  group('一覧', () {
    testWidgets('登録したものが並ぶ', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [
          buildItem(id: 'a', title: 'MacBook Air', price: 168000),
          buildItem(id: 'b', title: 'Steam Deck', price: 59800),
        ],
      );

      expect(find.byType(WantCard), findsNWidgets(2));
      expect(find.text('MacBook Air'), findsOneWidget);
      expect(find.text('¥59,800'), findsOneWidget);
    });

    testWidgets('ステータスで絞り込める', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [
          buildItem(id: 'a', title: '欲しいもの'),
          buildItem(
            id: 'b',
            title: '買ったもの',
            status: WantStatus.bought,
            purchasedAt: DateTime(2026, 9, 5),
          ),
        ],
      );

      await tester.tap(find.text('🎁 購入済み 1'));
      await tester.pumpAndSettle();

      expect(titlesInOrder(tester), ['買ったもの']);

      await tester.tap(find.text('すべて 2'));
      await tester.pumpAndSettle();

      expect(find.byType(WantCard), findsNWidgets(2));
    });

    testWidgets('件数がチップに出る', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [
          buildItem(id: 'a'),
          buildItem(id: 'b'),
          buildItem(id: 'c', status: WantStatus.abandoned),
        ],
      );

      expect(find.text('すべて 3'), findsOneWidget);
      expect(find.text('🔥 欲しい 2'), findsOneWidget);
      expect(find.text('💰 諦めた 1'), findsOneWidget);
    });

    testWidgets('既定では欲望度の高い順に並ぶ', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [
          buildItem(id: 'a', title: '低い', desireLevel: 20),
          buildItem(id: 'b', title: '高い', desireLevel: 95),
        ],
      );

      expect(titlesInOrder(tester), ['高い', '低い']);
    });

    testWidgets('並び替えを選べる', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [
          buildItem(id: 'a', title: '安い', price: 1000, desireLevel: 95),
          buildItem(id: 'b', title: '高い', price: 900000, desireLevel: 20),
        ],
      );

      await tester.tap(find.byIcon(Icons.swap_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('高い順').last);
      await tester.pumpAndSettle();

      expect(titlesInOrder(tester), ['高い', '安い']);
    });

    testWidgets('カードから詳細へ進める', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [buildItem(title: 'MacBook Air')],
      );

      await tester.tap(find.byType(WantCard));
      await tester.pumpAndSettle();

      expect(find.byType(WantDetailPage), findsOneWidget);
      expect(find.text('¥168,000'), findsOneWidget);
    });
  });

  group('冷却明けの知らせ', () {
    testWidgets('明けたものがあれば先頭で知らせる', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [
          buildCoolingItem(
            id: 'a',
            title: '明けたもの',
            total: const Duration(days: 7),
            elapsed: const Duration(days: 9),
          ),
        ],
      );

      expect(find.text('冷却期間が明けたものが 1件'), findsOneWidget);
      expect(find.text('いま欲しいか、もう一度たしかめる'), findsOneWidget);
    });

    testWidgets('明けていなければ知らせは出ない', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [
          buildCoolingItem(
            id: 'a',
            title: '冷却中',
            total: const Duration(days: 30),
            elapsed: const Duration(days: 1),
          ),
        ],
      );

      expect(find.textContaining('冷却期間が明けた'), findsNothing);
    });

    testWidgets('知らせをタップすると冷却中に絞り込まれる', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const WantsPage(),
        seed: [
          buildCoolingItem(
            id: 'a',
            title: '明けたもの',
            total: const Duration(days: 7),
            elapsed: const Duration(days: 9),
          ),
          buildItem(id: 'b', title: 'ただ欲しいもの'),
        ],
      );

      await tester.tap(find.text('冷却期間が明けたものが 1件'));
      await tester.pumpAndSettle();

      expect(titlesInOrder(tester), ['明けたもの']);
    });
  });
}
