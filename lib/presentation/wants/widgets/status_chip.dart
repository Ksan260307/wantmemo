import 'package:flutter/material.dart';

import '../../../domain/models/want_status.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final WantStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status.color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${status.emoji} ${status.label}',
        style: TextStyle(
          color: status.color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
