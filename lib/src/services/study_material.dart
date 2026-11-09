import '../models/exercise.dart';
import '../models/flashcard.dart';
import '../models/summary.dart';

class StudyMaterial {
  final List<Exercise> exercises;
  final List<Flashcard> flashcards;
  final List<Summary> summaries;
  final List<String> sources;
  final List<String> warnings;
  const StudyMaterial({
    required this.exercises,
    required this.flashcards,
    required this.summaries,
    this.sources = const [],
    this.warnings = const [],
  });
}
