import '../utils/text_normalization.dart';
import 'summary.dart';

class Flashcard {
  final int? id;
  final int difficulty;
  final String question;
  final String answer;
  final DateTime createdAt;
  final String? sourceUrl;
  final String? categoryId;
  final String? subcategory;

  late final String searchIndex = normalizeText('$question $answer');

  /// Cached progress key for O(1) stats lookups without toIso8601String recomputations.
  late final String progressKey = 'flashcards:$id:${createdAt.toIso8601String()}';

  Flashcard({
    this.id,
    this.difficulty = 1,
    this.sourceUrl,
    this.categoryId,
    this.subcategory,
    required this.question,
    required this.answer,
    required this.createdAt,
  });

  static final RegExp _spaceBeforePunctRegex = RegExp(r'\s+([,.;:!?])');

  static String _cleanField(String raw) {
    var text = Summary.cleanTitle(raw);
    text = text.replaceAllMapped(_spaceBeforePunctRegex, (m) => m.group(1)!);
    return text.trim();
  }

  static Flashcard sanitize(Flashcard c) => Flashcard(
    id: c.id,
    difficulty: c.difficulty,
    sourceUrl: c.sourceUrl,
    categoryId: c.categoryId,
    subcategory: c.subcategory,
    question: _cleanField(c.question),
    answer: _cleanField(c.answer),
    createdAt: c.createdAt,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'difficulty': difficulty,
    'question': question,
    'sourceUrl': sourceUrl,
    'categoryId': categoryId,
    'subcategory': subcategory,
    'answer': answer,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Flashcard.fromMap(Map<String, Object?> map) => sanitize(
    Flashcard(
      id: map['id'] as int?,
      difficulty: (map['difficulty'] as int? ?? 1).clamp(0, 2),
      sourceUrl: map['sourceUrl'] as String?,
      categoryId: map['categoryId'] as String?,
      subcategory: map['subcategory'] as String?,
      question: map['question'] as String,
      answer: map['answer'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    ),
  );
}
