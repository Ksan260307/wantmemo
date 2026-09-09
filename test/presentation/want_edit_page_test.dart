import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/want_category.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/domain/models/want_status.dart';
import 'package:want_lab/presentation/wants/want_edit_page.dart';

import '../helpers/builders.dart';
import '../helpers/pump_app.dart';

Finder get titleField => find.byType(TextFormField).at(0);
Finder get priceField => find.byType(TextFormField).at(1);
Finder get urlField => find.byType(TextFormField).at(2);
Finder get memoField => find.byType(TextFormField).at(3);

Future<TestHarness> openEditor(
  WidgetTester tester, {
  WantItem? item,
  Map<String, Object> preferences = const {},
}) async {
  await useLargeSurface(tester);
  final harness = await pumpApp(
    tester,
    home: PageOpener(builder: (_) => WantEditPage(item: item)),
    seed: item == null ? const [] : [item],
    preferences: preferences,
  );
  await openPage(tester);
  return harness;
}

void main() {
  group('新規登録', () {
    testWidgets('登録用の見出しとボタンが出る', (tester) async {
      await openEditor(tester);

      expect(find.text('欲しいものを登録'), findsOneWidget);
      expect(find.text('登録する'), findsOneWidget);
    });

    testWidgets('商品名と金額が空なら登録できない', (tester) async {
      final harness = await openEditor(tester);

      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(find.text('商品名は必須です'), findsOneWidget);
      expect(find.text('金額を数字で入力してください'), findsOneWidget);
      expect(harness.wants.items, isEmpty);
    });

    testWidgets('URL の形式が違えば登録できない', (tester) async {
      final harness = await openEditor(tester);

      await tester.enterText(titleField, 'MacBook Air');
      await tester.enterText(priceField, '168000');
      await tester.enterText(urlField, 'example.com');
      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(find.text('URL の形式が正しくありません'), findsOneWidget);
      expect(harness.wants.items, isEmpty);
    });

    testWidgets('入力した内容がそのまま登録される', (tester) async {
      final harness = await openEditor(tester);

      await tester.enterText(titleField, 'MacBook Air');
      await tester.enterText(priceField, '168000');
      await tester.enterText(urlField, 'https://example.com/macbook');
      await tester.enterText(memoField, 'なぜ欲しいのか');
      await tester.tap(find.text('ゲーム'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      final stored = harness.wants.items.single;
      expect(stored.title, 'MacBook Air');
      expect(stored.price, 168000);
      expect(stored.url, 'https://example.com/macbook');
      expect(stored.memo, 'なぜ欲しいのか');
      expect(stored.category, WantCategory.game);
      expect(stored.status, WantStatus.want, reason: '登録直後は必ず WANT');
    });

    testWidgets('登録すると前の画面に戻る', (tester) async {
      await openEditor(tester);

      await tester.enterText(titleField, 'A');
      await tester.enterText(priceField, '1');
      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(find.text(PageOpener.label), findsOneWidget);
    });

    testWidgets('金額は数字しか入らない', (tester) async {
      await openEditor(tester);

      await tester.enterText(priceField, 'abc123');
      await tester.pumpAndSettle();

      expect(find.text('123'), findsOneWidget);
    });

    testWidgets('URL は任意', (tester) async {
      final harness = await openEditor(tester);

      await tester.enterText(titleField, 'A');
      await tester.enterText(priceField, '1');
      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(harness.wants.items.single.url, isNull);
    });
  });

  group('欲望度', () {
    testWidgets('初期値は70で、気持ちの説明が付く', (tester) async {
      await openEditor(tester);

      expect(find.text('70'), findsOneWidget);
      expect(find.text('かなり欲しい。冷却期間の出番かもしれない'), findsOneWidget);
    });

    testWidgets('動かすと値も説明も変わる', (tester) async {
      final harness = await openEditor(tester);

      await tester.drag(find.byType(Slider), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(find.text('70'), findsNothing);

      await tester.enterText(titleField, 'A');
      await tester.enterText(priceField, '1');
      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(harness.wants.items.single.desireLevel, lessThan(70));
    });
  });

  group('冷却期間', () {
    testWidgets('設定の既定値が最初から選ばれている', (tester) async {
      final harness = await openEditor(
        tester,
        preferences: {'default_cooling_hours': 24 * 30},
      );

      expect(harness.settings.defaultCoolingHours, 24 * 30);

      await tester.enterText(titleField, 'A');
      await tester.enterText(priceField, '1');
      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(harness.wants.items.single.coolingHours, 24 * 30);
    });

    testWidgets('プリセットを選べる', (tester) async {
      final harness = await openEditor(tester);

      await tester.tap(find.text('90日'));
      await tester.pumpAndSettle();

      await tester.enterText(titleField, 'A');
      await tester.enterText(priceField, '1');
      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(harness.wants.items.single.coolingHours, 24 * 90);
    });

    testWidgets('なしを選べる', (tester) async {
      final harness = await openEditor(tester);

      await tester.tap(find.text('なし'));
      await tester.pumpAndSettle();

      await tester.enterText(titleField, 'A');
      await tester.enterText(priceField, '1');
      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(harness.wants.items.single.coolingHours, isNull);
    });

    testWidgets('カスタム日数を入れられる', (tester) async {
      final harness = await openEditor(tester);

      await tester.tap(find.text('カスタム'));
      await tester.pumpAndSettle();

      expect(find.text('冷却期間（日数）'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '5');
      await tester.tap(find.text('決定'));
      await tester.pumpAndSettle();

      expect(find.text('カスタム 5日'), findsOneWidget);

      await tester.enterText(titleField, 'A');
      await tester.enterText(priceField, '1');
      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(harness.wants.items.single.coolingHours, 24 * 5);
    });

    testWidgets('カスタムをやめれば元のまま', (tester) async {
      await openEditor(tester);

      await tester.tap(find.text('カスタム'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      expect(find.text('カスタム'), findsOneWidget);
    });

    testWidgets('登録時点では冷却は始まらない', (tester) async {
      final harness = await openEditor(tester);

      await tester.enterText(titleField, 'A');
      await tester.enterText(priceField, '1');
      await tester.tap(find.text('登録する'));
      await tester.pumpAndSettle();

      expect(harness.wants.items.single.coolingStartedAt, isNull);
      expect(harness.wants.items.single.status, WantStatus.want);
    });
  });

  group('購入予定日', () {
    testWidgets('最初は未設定', (tester) async {
      await openEditor(tester);

      expect(find.text('未設定'), findsOneWidget);
    });

    testWidgets('カレンダーから選べる', (tester) async {
      await openEditor(tester);

      await tester.tap(find.text('未設定'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('未設定'), findsNothing);
    });

    testWidgets('選んだあと消せる', (tester) async {
      await openEditor(
        tester,
        item: buildItem(plannedPurchaseDate: DateTime(2026, 10, 15)),
      );

      expect(find.text('2026/10/15'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.text('未設定'), findsOneWidget);
    });
  });

  group('編集', () {
    testWidgets('既存の値が入った状態で開く', (tester) async {
      await openEditor(
        tester,
        item: buildItem(
          title: 'MacBook Air',
          price: 168000,
          url: 'https://example.com',
          memo: 'メモ',
          desireLevel: 42,
          coolingHours: 24 * 30,
        ),
      );

      expect(find.text('編集'), findsOneWidget);
      expect(find.text('保存する'), findsOneWidget);
      expect(find.text('MacBook Air'), findsOneWidget);
      expect(find.text('168000'), findsOneWidget);
      expect(find.text('https://example.com'), findsOneWidget);
      expect(find.text('メモ'), findsWidgets);
      expect(find.text('42'), findsOneWidget);
    });

    testWidgets('保存すると内容が入れ替わる', (tester) async {
      final harness = await openEditor(
        tester,
        item: buildItem(title: 'MacBook Air', price: 168000),
      );

      await tester.enterText(titleField, 'MacBook Pro');
      await tester.enterText(priceField, '248000');
      await tester.tap(find.text('保存する'));
      await tester.pumpAndSettle();

      final stored = harness.wants.byId('id-1')!;
      expect(stored.title, 'MacBook Pro');
      expect(stored.price, 248000);
      expect(harness.wants.items, hasLength(1), reason: '新規登録にはならない');
    });

    testWidgets('編集ではステータスも登録日も動かない', (tester) async {
      final original = buildItem(
        status: WantStatus.buy,
        createdAt: DateTime(2026, 9),
      );
      final harness = await openEditor(tester, item: original);

      await tester.enterText(titleField, '変更後');
      await tester.tap(find.text('保存する'));
      await tester.pumpAndSettle();

      final stored = harness.wants.byId('id-1')!;
      expect(stored.status, WantStatus.buy);
      expect(stored.createdAt, DateTime(2026, 9));
    });

    testWidgets('編集で欲望度を変えると履歴が残る', (tester) async {
      final harness = await openEditor(
        tester,
        item: buildItem(desireLevel: 91),
      );

      await tester.drag(find.byType(Slider), const Offset(-400, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存する'));
      await tester.pumpAndSettle();

      expect(await harness.wants.historyOf('id-1'), hasLength(2));
    });
  });
}
