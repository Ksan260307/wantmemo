import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../domain/models/want_item.dart';
import '../../../domain/models/want_status.dart';
import 'cooling_badge.dart';
import 'desire_bar.dart';
import 'status_chip.dart';

class WantCard extends StatelessWidget {
  const WantCard({super.key, required this.item, required this.onTap});

  final WantItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dimmed = item.status == WantStatus.abandoned ||
        item.status == WantStatus.bought;

    return AppPanel(
      onTap: onTap,
      child: Opacity(
        opacity: dimmed ? 0.62 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(item.category.icon,
                    size: 18, color: AppTheme.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatYen(item.price),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DesireBar(level: item.desireLevel),
            const SizedBox(height: 12),
            Row(
              children: [
                StatusChip(status: item.status),
                const SizedBox(width: 8),
                if (item.status == WantStatus.cooling)
                  CoolingBadge(item: item)
                else
                  Text(
                    '登録から ${item.daysSinceCreated()}日',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
