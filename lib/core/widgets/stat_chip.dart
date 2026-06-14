import 'package:flutter/material.dart';

class StatChip extends StatelessWidget {
  const StatChip(
    this.label, {
    super.key,
    this.icon,
    this.color,
  });
  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: c),
          const SizedBox(width: 2),
        ],
        Text(label, style: TextStyle(fontSize: 11, color: c)),
      ],
    );
  }
}
