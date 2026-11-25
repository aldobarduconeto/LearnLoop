import 'study_plan.dart';

class StudyFlow {
  final int? id;
  final String name;
  final String description;
  final String? categoryId;
  final String? subcategory;
  final String? language;
  final String? level;
  final String? topic;
  final List<int> summaryIds;
  final List<int> podcastIds;

  String get statisticsTheme =>
      topic?.trim().isNotEmpty == true ? topic!.trim() : subcategory ?? name;

  bool get isLaw {
    if (categoryId == 'law') return true;
    if (categoryId != null &&
        categoryId != 'custom' &&
        !categoryId!.startsWith('custom_')) {
      return false;
    }
    final sub = (subcategory ?? '').toLowerCase();
    final n = name.toLowerCase();
    final t = (topic ?? '').toLowerCase();
    return sub.contains('direito') ||
        sub.contains('oab') ||
        n.contains('direito') ||
        n.contains('oab') ||
        t.contains('direito') ||
        t.contains('oab');
  }

  StudyPlan get plan => StudyPlan(
    categoryId: categoryId,
    subcategory: subcategory ?? name,
    level: level,
    focus: topic ?? '',
    description: description,
  );
  final List<int> videoIds;
  final List<int> exerciseIds;
  final List<int> flashcardIds;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const StudyFlow({
    this.id,
    required this.name,
    required this.description,
    this.categoryId,
    this.subcategory,
    this.language,
    this.level,
    this.topic,
    this.summaryIds = const [],
    this.podcastIds = const [],
    required this.videoIds,
    required this.exerciseIds,
    required this.flashcardIds,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'description': description,
    'categoryId': categoryId,
    'subcategory': subcategory,
    'language': language,
    'level': level,
    'topic': topic,
    'summaryIds': summaryIds.join(','),
    'podcastIds': podcastIds.join(','),
    'videoIds': videoIds.join(','),
    'exerciseIds': exerciseIds.join(','),
    'flashcardIds': flashcardIds.join(','),
    'createdAt': createdAt.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };

  factory StudyFlow.fromMap(Map<String, Object?> map) => StudyFlow(
    id: map['id'] as int?,
    name: map['name'] as String,
    description: map['description'] as String,
    categoryId: map['categoryId'] as String?,
    subcategory: map['subcategory'] as String?,
    language: map['language'] as String?,
    level: map['level'] as String?,
    topic: map['topic'] as String?,
    podcastIds: _parseIds(map['podcastIds'] as String? ?? ''),
    summaryIds: _parseIds(map['summaryIds'] as String? ?? ''),
    videoIds: _parseIds(map['videoIds'] as String),
    exerciseIds: _parseIds(map['exerciseIds'] as String),
    flashcardIds: _parseIds(map['flashcardIds'] as String),
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: map['updatedAt'] != null
        ? DateTime.parse(map['updatedAt'] as String)
        : null,
  );

  static List<int> _parseIds(String value) =>
      value.split(',').where((id) => id.isNotEmpty).map(int.parse).toList();

  StudyFlow copyWith({
    int? id,
    String? name,
    String? description,
    String? categoryId,
    String? subcategory,
    String? language,
    String? level,
    String? topic,
    List<int>? summaryIds,
    List<int>? podcastIds,
    List<int>? videoIds,
    List<int>? exerciseIds,
    List<int>? flashcardIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StudyFlow(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      subcategory: subcategory ?? this.subcategory,
      language: language ?? this.language,
      level: level ?? this.level,
      topic: topic ?? this.topic,
      summaryIds: summaryIds ?? this.summaryIds,
      podcastIds: podcastIds ?? this.podcastIds,
      videoIds: videoIds ?? this.videoIds,
      exerciseIds: exerciseIds ?? this.exerciseIds,
      flashcardIds: flashcardIds ?? this.flashcardIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
