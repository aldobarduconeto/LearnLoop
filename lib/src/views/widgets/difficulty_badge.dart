import 'package:flutter/material.dart';
import '../../services/learning_progress.dart';

class DifficultyBadge extends StatelessWidget {
  const DifficultyBadge({super.key, required this.difficulty});
  final int difficulty;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(
      [
        Icons.signal_cellular_alt_1_bar,
        Icons.signal_cellular_alt_2_bar,
        Icons.signal_cellular_alt,
      ][difficulty],
      size: 18,
    ),
    label: Text('Dificuldade: ${LearningProgress.labels[difficulty]}'),
  );
}
