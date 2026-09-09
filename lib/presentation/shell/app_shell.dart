import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../settings/settings_page.dart';
import '../wants/want_edit_page.dart';
import '../wants/wants_page.dart';

/// ボトムナビゲーションの器。
///
/// 設計書の 5 タブ（Home / Wants / Add / Analytics / Settings）のうち、
/// Phase 1〜2 で意味を持つ Wants / Add / Settings だけを出している。
/// Home（ダッシュボード）と Analytics は Phase 3 でここに差し込む。
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _addIndex = 1;

  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index == 0 ? 0 : 1,
        children: const [WantsPage(), SettingsPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: AppTheme.surface,
        indicatorColor: AppTheme.accent.withOpacity(0.18),
        surfaceTintColor: Colors.transparent,
        onDestinationSelected: _onDestinationSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.local_fire_department_outlined),
            selectedIcon: Icon(Icons.local_fire_department),
            label: 'WANTS',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: '追加',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '設定',
          ),
        ],
      ),
    );
  }

  Future<void> _onDestinationSelected(int index) async {
    if (index == _addIndex) {
      // 「追加」はタブではなく画面を積む操作。選択状態は移さない。
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const WantEditPage()),
      );
      return;
    }
    setState(() => _index = index);
  }
}
