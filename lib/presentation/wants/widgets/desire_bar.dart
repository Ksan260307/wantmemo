import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../../core/theme.dart';

/// 欲望度 0〜100 のバー表示。
class DesireBar extends StatelessWidget {
  const DesireBar({
    super.key,
    required this.level,
    this.height = 8,
    this.showValue = true,
  });

  final int level;
  final double height;
  final bool showValue;

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.desireColor(level);
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(height),
            child: Stack(
              children: [
                Container(height: height, color: AppTheme.surfaceHigh),
                FractionallySizedBox(
                  widthFactor: (level / 100).clamp(0.0, 1.0),
                  child: Container(height: height, color: color),
                ),
              ],
            ),
          ),
        ),
        if (showValue) ...[
          const SizedBox(width: 10),
          SizedBox(
            width: 32,
            child: Text(
              '$level',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
