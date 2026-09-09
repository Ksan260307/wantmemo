import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/data/local/settings_store.dart';
import 'package:want_lab/presentation/settings/settings_page.dart';

import '../helpers/builders.dart';
import '../helpers/pump_app.dart';

void main() {
  group('冷却期間のデフォルト', () {
    testWidgets('現在の設定が出る', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(tester, home: const SettingsPage());

      expect(find.text('現在: 7日'), findsOneWidget);
    });

    testWidgets('保存済みの設定を反映する', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(
        tester,
        home: const SettingsPage(),
        preferences: {'default_cooling_hours': 24 * 14},
      );

      expect(find.text('現在: 14日'), findsOneWidget);
    });

    testWidgets('選び直すとその場で変わり、永続化される', (tester) async {
      await useLargeSurface(tester);
      final harness = await pumpApp(tester, home: const SettingsPage());

      await tester.tap(find.text('30日'));
      await tester.pumpAndSettle();

      expect(find.text('現在: 30日'), findsOneWidget);
      expect(harness.settings.defaultCoolingHours, 24 * 30);
      expect(await SettingsStore().loadDefaultCoolingHours(), 24 * 30);
    });

    testWidgets('プリセットが6つ並ぶ', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(tester, home: const SettingsPage());

      for (final label in ['24時間', '3日', '7日', '14日', '30日', '90日']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });
  });

  group('データの削除', () {
    testWidgets('確認してからでないと消えない', (tester) async {
      await useLargeSurface(tester);
      final harness = await pumpApp(
        tester,
        home: const SettingsPage(),
        seed: [buildItem(id: 'a'), buildItem(id: 'b')],
      );

      await tester.tap(find.text('すべての記録を削除'));
      await tester.pumpAndSettle();

      expect(find.text('すべて削除しますか？'), findsOneWidget);
      expect(find.textContaining('元に戻せません'), findsOneWidget);

      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      expect(harness.wants.items, hasLength(2));
    });

    testWidgets('確認すれば全部消える', (tester) async {
      await useLargeSurface(tester);
      final harness = await pumpApp(
        tester,
        home: const SettingsPage(),
        seed: [buildItem(id: 'a'), buildItem(id: 'b')],
      );

      await tester.tap(find.text('すべての記録を削除'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('削除する'));
      await tester.pumpAndSettle();

      expect(harness.wants.items, isEmpty);
      expect(harness.repository.history, isEmpty);
      expect(find.text('すべて削除しました'), findsOneWidget);
    });
  });

  group('このアプリについて', () {
    testWidgets('コンセプトと現在地が書いてある', (tester) async {
      await useLargeSurface(tester);
      await pumpApp(tester, home: const SettingsPage());

      expect(find.text('WANT LAB'), findsOneWidget);
      expect(find.text('欲しいを、研究する。'), findsOneWidget);
      expect(find.textContaining('Phase 1〜2'), findsOneWidget);
    });
  });

  testWidgets('見出しが揃っている', (tester) async {
    await useLargeSurface(tester);
    await pumpApp(tester, home: const SettingsPage());

    expect(find.text('設定'), findsOneWidget);
    expect(find.text('冷却期間のデフォルト'), findsOneWidget);
    expect(find.text('データ'), findsOneWidget);
    expect(find.text('このアプリについて'), findsOneWidget);
  });
}
