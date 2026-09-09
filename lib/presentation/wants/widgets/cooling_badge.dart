import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../domain/models/want_item.dart';

/// 冷却中のアイテムに出す「あと◯日」バッジ。
class CoolingBadge extends StatelessWidget {
  const CoolingBadge({super.key, required this.item, this.expanded = false});

  final WantItem item;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final status = item.coolingStatus();
    if (status == null) return const SizedBox.shrink();

    final finished = status.isFinished;
    final color = finished ? AppTheme.accent : AppTheme.cool;

    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        finished ? '❄ 冷却完了 判断のとき' : '❄ ${status.remainingLabel}',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (!expanded) return badge;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            badge,
            const Spacer(),
            Text(
              '${formatCoolingHours(item.coolingHours ?? 0)}の冷却',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: status.progress,
            minHeight: 6,
            backgroundColor: AppTheme.surfaceHigh,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${formatDateTime(status.startedAt)}  →  ${formatDateTime(status.endsAt)}',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}
