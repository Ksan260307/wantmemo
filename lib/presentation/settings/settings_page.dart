import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/models/cooling_period.dart';
import '../state/settings_view_model.dart';
import '../state/wants_view_model.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const _SectionLabel('冷却期間のデフォルト'),
          AppPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '新しく登録するときに最初から選ばれている長さです。',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in CoolingPreset.values)
                      ChoiceChip(
                        label: Text(preset.label),
                        selected: settings.defaultCoolingHours == preset.hours,
                        showCheckmark: false,
                        backgroundColor: AppTheme.surfaceHigh,
                        selectedColor: AppTheme.cool.withOpacity(0.18),
                        side: BorderSide(
                          color: settings.defaultCoolingHours == preset.hours
                              ? AppTheme.cool
                              : AppTheme.border,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: settings.defaultCoolingHours == preset.hours
                              ? AppTheme.cool
                              : AppTheme.textSecondary,
                        ),
                        onSelected: (_) =>
                            settings.setDefaultCoolingHours(preset.hours),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '現在: ${formatCoolingHours(settings.defaultCoolingHours)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionLabel('データ'),
          AppPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined,
                      color: AppTheme.accent),
                  title: const Text('すべての記録を削除'),
                  subtitle: const Text(
                    '欲しいものと欲望度の履歴が消えます',
                    style: TextStyle(fontSize: 12),
                  ),
                  onTap: () => _confirmWipe(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionLabel('このアプリについて'),
          const AppPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WANT LAB',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 4),
                Text(
                  '欲しいを、研究する。',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
                SizedBox(height: 12),
                Text(
                  '買う前も、買った後も。あなたの物欲を記録する。\n'
                  'いまは Phase 1〜2（登録・欲望度・冷却期間・購入済み管理）まで。\n'
                  '予算とダッシュボード、占いと実績、AI 相談は次の段階で入ります。',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmWipe(BuildContext context) async {
    final wants = context.read<WantsViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('すべて削除しますか？'),
        content: const Text('登録した欲しいものと、欲望度の推移がすべて消えます。元に戻せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.accent),
            child: const Text('削除する'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    await wants.wipe();
    messenger.showSnackBar(const SnackBar(content: Text('すべて削除しました')));
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }
}
