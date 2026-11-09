/// Recognizes public YouTube URL formats without matching look-alike hosts.
class VideoLocation {
  static final _id = RegExp(r'^[a-zA-Z0-9_-]{11}$');
  static Uri? networkUri(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
            const ['https', 'http'].contains(uri.scheme) &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? uri
        : null;
  }

  static bool isYoutube(String value) {
    final host = networkUri(value)?.host.toLowerCase();
    return const {
      'youtube.com',
      'www.youtube.com',
      'm.youtube.com',
      'music.youtube.com',
      'youtube-nocookie.com',
      'www.youtube-nocookie.com',
      'youtu.be',
      'www.youtu.be',
    }.contains(host);
  }

  static String? youtubeId(String value) {
    final uri = networkUri(value);
    if (uri == null || !isYoutube(value)) return null;
    final segments = uri.pathSegments;
    final id = uri.host.endsWith('youtu.be')
        ? (segments.isEmpty ? null : segments.first)
        : uri.path == '/watch'
        ? uri.queryParameters['v']
        : segments.length >= 2 &&
              const {'embed', 'shorts', 'live', 'v'}.contains(segments.first)
        ? segments[1]
        : null;
    return id != null && _id.hasMatch(id) ? id : null;
  }

  static Uri? thumbnail(String value) {
    final id = youtubeId(value);
    return id == null
        ? null
        : Uri.https('i.ytimg.com', '/vi/$id/hqdefault.jpg');
  }

  static String label(String value) =>
      isYoutube(value) ? 'YouTube' : networkUri(value)?.host ?? 'Vídeo';
}
