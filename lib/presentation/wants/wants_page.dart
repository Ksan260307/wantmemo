import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../domain/models/want_item.dart';
import '../../domain/models/want_status.dart';
import '../state/wants_view_model.dart';
import 'want_detail_page.dart';
import 'want_edit_page.dart';
import 'widgets/want_card.dart';

class WantsPage extends StatefulWidget {
  const WantsPage({super.key});

  @override
  State<WantsPage> createState() => _WantsPageState();
}

class _WantsPageState extends State<WantsPage> {
  /// null は「すべて」。
  WantStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WantsViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('WANT LAB'),
        actions: [
          PopupMenuButton<WantSort>(
            tooltip: '並び替え',
            icon: const Icon(Icons.swap_vert),
            initialValue: vm.sort,
            onSelected: vm.setSort,
            itemBuilder: (context) => [
              for (final sort in WantSort.values)
                PopupMenuItem(value: sort, child: Text(sort.label)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(
            selected: _filter,
            countAll: vm.items.length,
            countOf: vm.countOf,
            onSelected: (status) => setState(() => _filter = status),
          ),
          Expanded(child: _buildBody(context, vm)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, WantsViewModel vm) {
    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.error != null) {
      return _ErrorView(error: vm.error!, onRetry: vm.load);
    }

    final items = vm.visibleItems(_filter);
    final finished = vm.coolingFinished();
    final bannerCount = finished.isEmpty ? 0 : 1;

    if (items.isEmpty) {
      return _EmptyView(filter: _filter, onAdd: () => _openEditor(context));
    }

    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: items.length + bannerCount,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (bannerCount == 1 && index == 0) {
            return _CoolingFinishedBanner(
              items: finished,
              onTap: () => setState(() => _filter = WantStatus.cooling),
            );
          }
          final item = items[index - bannerCount];
          return WantCard(
            item: item,
            onTap: () => _openDetail(context, item),
          );
        },
      ),
    );
  }

  Future<void> _openEditor(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const WantEditPage()),
    );
  }

  Future<void> _openDetail(BuildContext context, WantItem item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => WantDetailPage(itemId: item.id)),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.selected,
    required this.countAll,
    required this.countOf,
    required this.onSelected,
  });

  final WantStatus? selected;
  final int countAll;
  final int Function(WantStatus) countOf;
  final ValueChanged<WantStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip(label: 'すべて $countAll', value: null),
          for (final status in WantStatus.values)
            _chip(
              label: '${status.emoji} ${status.label} ${countOf(status)}',
              value: status,
            ),
        ],
      ),
    );
  }

  Widget _chip({required String label, required WantStatus? value}) {
    final isSelected = selected == value;
    final color = value?.color ?? AppTheme.accent;
    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        backgroundColor: AppTheme.surface,
        selectedColor: color.withOpacity(0.18),
        side: BorderSide(color: isSelected ? color : AppTheme.border),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isSelected ? color : AppTheme.textSecondary,
        ),
        onSelected: (_) => onSelected(value),
      ),
    );
  }
}

class _CoolingFinishedBanner extends StatelessWidget {
  const _CoolingFinishedBanner({required this.items, required this.onTap});

  final List<WantItem> items;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: AppPanel(
        onTap: onTap,
        child: Row(
          children: [
            const Text('❄', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '冷却期間が明けたものが ${items.length}件',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'いま欲しいか、もう一度たしかめる',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.filter, required this.onAdd});

  final WantStatus? filter;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final filter = this.filter;
    final isAll = filter == null;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔬', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 16),
            Text(
              filter == null ? '欲しいものは、まだ0件' : '${filter.label}のものはありません',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              '欲しいを、研究する。\nまずは1つ登録して、欲望度が\nどう変わるか観察してみましょう。',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, height: 1.6),
            ),
            if (isAll) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: const Text('欲しいものを登録'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});

  final Object error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppTheme.accent, size: 40),
            const SizedBox(height: 16),
            const Text('データを読み込めませんでした'),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onRetry, child: const Text('再試行')),
          ],
        ),
      ),
    );
  }
}
