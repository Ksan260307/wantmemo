import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../domain/models/desire_history.dart';

/// 欲望度の推移。折れ線1本だけの素朴なチャート。
///
/// 「欲しかったけど、時間が経ったらどうでもよくなった」が
/// 一目で分かることだけを狙っている。
class DesireHistoryChart extends StatelessWidget {
  const DesireHistoryChart({super.key, required this.history});

  final List<DesireHistory> history;

  @override
  Widget build(BuildContext context) {
    if (history.length < 2) {
      return Container(
        height: 120,
        alignment: Alignment.center,
        child: const Text(
          '欲望度を変えると、ここに推移が残ります',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 140,
          child: CustomPaint(painter: _DesireChartPainter(history)),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              formatShortDate(history.first.recordedAt),
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
              ),
            ),
            Text(
              formatShortDate(history.last.recordedAt),
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DesireChartPainter extends CustomPainter {
  _DesireChartPainter(this.history);

  final List<DesireHistory> history;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppTheme.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final first = history.first.recordedAt.millisecondsSinceEpoch;
    final last = history.last.recordedAt.millisecondsSinceEpoch;
    final span = (last - first).toDouble();

    Offset pointAt(int index) {
      final h = history[index];
      // 記録が同時刻に集中している場合は等間隔に並べる。
      final ratio = span <= 0
          ? (history.length == 1 ? 0.0 : index / (history.length - 1))
          : (h.recordedAt.millisecondsSinceEpoch - first) / span;
      final x = ratio * size.width;
      final y = size.height * (1 - h.desireLevel / 100);
      return Offset(x, y);
    }

    final points = [for (var i = 0; i < history.length; i++) pointAt(i)];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }

    final fill = Path.from(path)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.accent.withOpacity(0.28),
            AppTheme.accent.withOpacity(0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = AppTheme.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(
        points[i],
        3,
        Paint()..color = AppTheme.desireColor(history[i].desireLevel),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DesireChartPainter old) =>
      old.history != history;
}
