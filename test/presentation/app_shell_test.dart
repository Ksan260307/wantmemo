import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/presentation/shell/app_shell.dart';
import 'package:want_lab/presentation/wants/want_edit_page.dart';

import '../helpers/pump_app.dart';

/// IndexedStack は選ばれていない画面も組み立てるので、
/// ナビゲーションの項目は必ずナビゲーションバーの中から探す。
Finder navItem(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

int selectedIndex(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

int stackIndex(WidgetTester tester) =>
    tester.widget<IndexedStack>(find.byType(IndexedStack)).index!;

void main() {
  testWidgets('3つの行き先が並ぶ', (tester) async {
    await useLargeSurface(tester);
    await pumpApp(tester, home: const AppShell());

    expect(navItem('WANTS'), findsOneWidget);
    expect(navItem('追加'), findsOneWidget);
    expect(navItem('設定'), findsOneWidget);
  });

  testWidgets('最初は WANTS が選ばれている', (tester) async {
    await useLargeSurface(tester);
    await pumpApp(tester, home: const AppShell());

    expect(selectedIndex(tester), 0);
    expect(stackIndex(tester), 0);
    expect(find.text('すべて 0'), findsOneWidget, reason: '一覧のフィルタが見えている');
  });

  testWidgets('設定へ切り替えられる', (tester) async {
    await useLargeSurface(tester);
    await pumpApp(tester, home: const AppShell());

    await tester.tap(navItem('設定'));
    await tester.pumpAndSettle();

    expect(selectedIndex(tester), 2);
    expect(stackIndex(tester), 1);
  });

  testWidgets('設定から WANTS へ戻れる', (tester) async {
    await useLargeSurface(tester);
    await pumpApp(tester, home: const AppShell());

    await tester.tap(navItem('設定'));
    await tester.pumpAndSettle();
    await tester.tap(navItem('WANTS'));
    await tester.pumpAndSettle();

    expect(selectedIndex(tester), 0);
    expect(stackIndex(tester), 0);
  });

  testWidgets('追加はタブではなく画面を積む', (tester) async {
    await useLargeSurface(tester);
    await pumpApp(tester, home: const AppShell());

    await tester.tap(navItem('追加'));
    await tester.pumpAndSettle();

    expect(find.byType(WantEditPage), findsOneWidget);
    expect(find.text('欲しいものを登録'), findsOneWidget);
  });

  testWidgets('追加から戻っても WANTS が選ばれたまま', (tester) async {
    await useLargeSurface(tester);
    await pumpApp(tester, home: const AppShell());

    await tester.tap(navItem('追加'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(WantEditPage), findsNothing);
    expect(selectedIndex(tester), 0);
  });

  testWidgets('設定タブのまま追加を開いても選択は移らない', (tester) async {
    await useLargeSurface(tester);
    await pumpApp(tester, home: const AppShell());

    await tester.tap(navItem('設定'));
    await tester.pumpAndSettle();
    await tester.tap(navItem('追加'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(selectedIndex(tester), 2);
    expect(stackIndex(tester), 1);
  });
}
