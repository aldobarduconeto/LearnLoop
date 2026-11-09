class Video {
  final int? id;
  final String title;
  final String url;
  final DateTime createdAt;

  const Video({
    this.id,
    required this.title,
    required this.url,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'url': url,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Video.fromMap(Map<String, Object?> map) => Video(
    id: map['id'] as int?,
    title: map['title'] as String,
    url: map['url'] as String,
    createdAt: DateTime.parse(map['createdAt'] as String),
  );
}
