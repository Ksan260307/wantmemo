import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/models/cooling_period.dart';
import '../../domain/models/desire_history.dart';
import '../../domain/models/want_item.dart';
import '../../domain/models/want_status.dart';
import '../state/wants_view_model.dart';
import 'want_edit_page.dart';
import 'widgets/cooling_badge.dart';
import 'widgets/desire_bar.dart';
import 'widgets/desire_history_chart.dart';
import 'widgets/status_chip.dart';

class WantDetailPage extends StatefulWidget {
  const WantDetailPage({super.key, required this.itemId});

  final String itemId;

  @override
  State<WantDetailPage> createState() => _WantDetailPageState();
}

class _WantDetailPageState extends State<WantDetailPage> {
  /// スライダー操作中の一時値。指を離したときに確定して履歴に残す。
  int? _draggingLevel;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WantsViewModel>();
    final item = vm.byId(widget.itemId);

    if (item == null) {
      // 削除直後などにここへ来る。1フレーム後に閉じる。
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(item.category.label),
        actions: [
          IconButton(
            tooltip: '編集',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => WantEditPage(item: item)),
            ),
          ),
          IconButton(
            tooltip: '削除',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, item),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          _Header(item: item),
          const SizedBox(height: 20),
          _DesireSection(
            item: item,
            draggingLevel: _draggingLevel,
            onChanged: (value) => setState(() => _draggingLevel = value),
            onChangeEnd: (value) async {
              await vm.updateDesireLevel(item, value);
              if (mounted) setState(() => _draggingLevel = null);
            },
          ),
          if (item.status == WantStatus.cooling) ...[
            const SizedBox(height: 12),
            AppPanel(child: CoolingBadge(item: item, expanded: true)),
          ],
          const SizedBox(height: 12),
          _StatusSection(item: item),
          const SizedBox(height: 12),
          _HistorySection(itemId: item.id, revision: item.updatedAt),
          if (item.memo != null) ...[
            const SizedBox(height: 12),
            AppPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _PanelTitle('メモ'),
                  const SizedBox(height: 8),
                  Text(item.memo!, style: const TextStyle(height: 1.6)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _MetaSection(item: item),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WantItem item) async {
    final vm = context.read<WantsViewModel>();
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('削除しますか？'),
        content: Text('「${item.title}」と、その欲望度の記録がすべて消えます。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.accent),
            child: const Text('削除'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    await vm.remove(item.id);
    navigator.pop();
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.item});

  final WantItem item;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StatusChip(status: item.status),
        const SizedBox(height: 12),
        Text(
          item.title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          formatYen(item.price),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppTheme.accent,
          ),
        ),
        if (item.url != null) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => _openUrl(context, item.url!),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('商品ページを開く'),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: AppTheme.cool,
              alignment: Alignment.centerLeft,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      messenger.showSnackBar(const SnackBar(content: Text('リンクを開けませんでした')));
    }
  }
}

class _DesireSection extends StatelessWidget {
  const _DesireSection({
    required this.item,
    required this.draggingLevel,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final WantItem item;
  final int? draggingLevel;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final level = draggingLevel ?? item.desireLevel;
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PanelTitle('欲望度'),
          const SizedBox(height: 12),
          DesireBar(level: level, height: 12),
          Slider(
            value: level.toDouble(),
            max: 100,
            divisions: 100,
            label: '$level',
            activeColor: AppTheme.desireColor(level),
            onChanged: (value) => onChanged(value.round()),
            onChangeEnd: (value) => onChangeEnd(value.round()),
          ),
          const Text(
            'いまの気持ちに合わせて動かすと、変化が記録されます。',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _StatusSection extends StatelessWidget {
  const _StatusSection({required this.item});

  final WantItem item;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PanelTitle('次にどうする'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final next in item.status.nextCandidates)
                OutlinedButton(
                  onPressed: () => _handle(context, next),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: next.color,
                    side: BorderSide(color: next.color.withOpacity(0.5)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text('${next.emoji} ${_actionLabel(next)}'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _actionLabel(WantStatus status) => switch (status) {
        WantStatus.want => '欲しいに戻す',
        WantStatus.cooling => '冷却する',
        WantStatus.buy => '買うと決める',
        WantStatus.bought => '購入した',
        WantStatus.abandoned => '諦める',
      };

  Future<void> _handle(BuildContext context, WantStatus next) async {
    final vm = context.read<WantsViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    if (next == WantStatus.cooling) {
      final hours = await _askCoolingHours(context);
      if (hours == null) return;
      await vm.changeStatus(item, next, coolingHours: hours);
      messenger.showSnackBar(
        SnackBar(content: Text('${formatCoolingHours(hours)}の冷却を始めました')),
      );
      return;
    }

    if (next == WantStatus.abandoned) {
      final ok = await _confirmAbandon(context);
      if (ok != true) return;
      await vm.changeStatus(item, next);
      messenger.showSnackBar(
        SnackBar(content: Text('🎉 ${formatYen(item.price)} 節約しました')),
      );
      return;
    }

    await vm.changeStatus(item, next);
  }

  Future<int?> _askCoolingHours(BuildContext context) {
    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Text(
                'どれくらい待つ？',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                '待っているあいだに欲望度がどう動くかを見ます。',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
            for (final preset in CoolingPreset.values)
              ListTile(
                leading: const Text('❄', style: TextStyle(fontSize: 18)),
                title: Text(preset.label),
                trailing: item.coolingHours == preset.hours
                    ? const Icon(Icons.check, color: AppTheme.cool, size: 18)
                    : null,
                onTap: () => Navigator.of(context).pop(preset.hours),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmAbandon(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('買わないことにしますか？'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('「${item.title}」を諦めます。'),
            const SizedBox(height: 12),
            Text(
              '💰 ${formatYen(item.price)} の節約になります',
              style: const TextStyle(
                color: AppTheme.cool,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('まだ考える'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
            child: const Text('諦める'),
          ),
        ],
      ),
    );
  }
}

class _HistorySection extends StatefulWidget {
  const _HistorySection({required this.itemId, required this.revision});

  final String itemId;

  /// アイテムの updatedAt。変わったら履歴を取り直す。
  final DateTime revision;

  @override
  State<_HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<_HistorySection> {
  late Future<List<DesireHistory>> _future = _load();

  Future<List<DesireHistory>> _load() =>
      context.read<WantsViewModel>().historyOf(widget.itemId);

  @override
  void didUpdateWidget(covariant _HistorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 欲望度が変わったときだけ読み直す。ドラッグ中の再描画では走らせない。
    if (oldWidget.revision != widget.revision) {
      setState(() => _future = _load());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PanelTitle('欲望度の推移'),
          const SizedBox(height: 12),
          FutureBuilder<List<DesireHistory>>(
            future: _future,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final history = snapshot.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DesireHistoryChart(history: history),
                  if (history.length >= 2) ...[
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),
                    for (final record in history.reversed.take(8))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Text(
                              formatDate(record.recordedAt),
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DesireBar(
                                level: record.desireLevel,
                                height: 6,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetaSection extends StatelessWidget {
  const _MetaSection({required this.item});

  final WantItem item;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PanelTitle('記録'),
          const SizedBox(height: 8),
          _row('登録日', formatDate(item.createdAt)),
          _row('登録から', '${item.daysSinceCreated()}日'),
          if (item.plannedPurchaseDate != null)
            _row('購入予定日', formatDate(item.plannedPurchaseDate!)),
          if (item.coolingHours != null)
            _row('冷却期間', formatCoolingHours(item.coolingHours!)),
          if (item.purchasedAt != null)
            _row('購入日', formatDate(item.purchasedAt!)),
          if (item.abandonedAt != null) ...[
            _row('諦めた日', formatDate(item.abandonedAt!)),
            _row('節約額', formatYen(item.savedAmount)),
          ],
          _row('最終更新', formatDateTime(item.updatedAt)),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            Text(value, style: const TextStyle(fontSize: 13)),
          ],
        ),
      );
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: AppTheme.textSecondary,
      ),
    );
  }
}
