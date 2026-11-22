import 'package:flutter/material.dart';
import '../../services/learning_progress.dart';

class DifficultyBadge extends StatelessWidget {
  const DifficultyBadge({
    super.key,
    required this.difficulty,
    this.compact = false,
  });

  final int difficulty;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final diff = difficulty.clamp(0, 2);

    final color = switch (diff) {
      0 => const Color(0xFF10B981), // Emerald
      1 => const Color(0xFFF59E0B), // Amber
      _ => const Color(0xFFF43F5E), // Rose
    };

    final icon = switch (diff) {
      0 => Icons.signal_cellular_alt_1_bar_rounded,
      1 => Icons.signal_cellular_alt_2_bar_rounded,
      _ => Icons.signal_cellular_alt_rounded,
    };

    final label = LearningProgress.labels[diff];

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.15 : 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: dark ? 0.35 : 0.25),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: color),
          SizedBox(width: compact ? 4 : 6),
          Text(
            compact ? label : 'Dificuldade: $label',
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
