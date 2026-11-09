class PodcastEpisode {
  const PodcastEpisode({
    this.id,
    required this.title,
    required this.show,
    required this.audioUrl,
    required this.sourceUrl,
    required this.feedUrl,
    required this.language,
    required this.description,
    required this.createdAt,
  });
  final int? id;
  final String title, show, audioUrl, sourceUrl, feedUrl, language, description;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'show': show,
    'audioUrl': audioUrl,
    'sourceUrl': sourceUrl,
    'feedUrl': feedUrl,
    'language': language,
    'description': description,
    'createdAt': createdAt.toIso8601String(),
  };
  factory PodcastEpisode.fromMap(Map<String, Object?> row) => PodcastEpisode(
    id: row['id'] as int?,
    title: row['title'] as String,
    show: row['show'] as String,
    audioUrl: row['audioUrl'] as String,
    sourceUrl: row['sourceUrl'] as String,
    feedUrl: row['feedUrl'] as String,
    language: row['language'] as String,
    description: row['description'] as String,
    createdAt: DateTime.parse(row['createdAt'] as String),
  );
}
