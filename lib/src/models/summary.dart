import '../utils/text_normalization.dart';

class Summary {
  final int? id;
  final String title;
  final String content;
  final DateTime createdAt;

  late final String sortTitle = normalizeText(title);
  late final String searchIndex = normalizeText('$title $content');
  late final int readingMinutes = _calculateReadingMinutes();

  Summary({
    this.id,
    required this.title,
    required this.content,
    required this.createdAt,
  });

  static final RegExp _uiNoiseRegex = RegExp(
    r'\b(?:Ver\s+Resposta|Mostrar\s+Resposta|Ocultar\s+Resposta|Esconder\s+Resposta|Confira\s+a\s+resposta|Continua\s+ap[oó]s\s+a\s+publicidade|Publicidade|Ou[çc]a\s+este\s+artigo)\b\s*[:–-]?\s*',
    caseSensitive: false,
  );

  static final RegExp _optionLineRegex = RegExp(
    r'^\s*(?:[\[(]?[a-eA-E][\]).:-]|\([a-eA-E]\))\s+',
  );

  static final RegExp _commentaryLineRegex = RegExp(
    r'^\s*(?:[a-eA-E]\s*[).:-]\s*)?(?:ERRAD[AO]S?|CORRET[AO]S?|INCORRET[AO]S?|Alternativa\s+correta|Gabarito|Resolu[çc][aã]o)\s*[:–-]',
    caseSensitive: false,
  );

  static final RegExp _anySpaceRegex = RegExp(r'\s+');
  static final RegExp _inlineSpaceRegex = RegExp(r'[ \t]+');
  static final RegExp _doubleNewlineRegex = RegExp(r'\n{2,}');
  static final RegExp _seoParentheticalRegex = RegExp(
    r'\s*\((?:com\s+)?(?:gabarito|respostas?|exerc[ií]cios?\s+resolvidos?)[^)]*\)',
    caseSensitive: false,
  );
  static final RegExp _publisherSuffixRegex = RegExp(
    r'\s*[-|–]\s*(?:Toda\s+Mat[eé]ria|Brasil\s+Escola|Mundo\s+Educa[çc][aã]o|InfoEscola|S[oó]\s+Matem[aá]tica|Wikip[eé]dia).*$',
    caseSensitive: false,
  );
  static final RegExp _markerTagRegex = RegExp(
    r'\[(?:Quest[aã]o|Gabarito/Resposta)\]:?\s*',
    caseSensitive: false,
  );
  static final RegExp _crossLinkLineRegex = RegExp(
    r'^(?:Veja\s+tamb[eé]m|Leia\s+tamb[eé]m|Saiba\s+mais)\s*:',
    caseSensitive: false,
  );
  static final RegExp _spaceBeforePunctRegex = RegExp(r'\s+([,.;:!?])');

  static String cleanTitle(String raw) {
    var text = raw.replaceAll(_anySpaceRegex, ' ').trim();
    text = text.replaceAll(_seoParentheticalRegex, '');
    text = text.replaceAll(_publisherSuffixRegex, '');
    return text.trim();
  }

  static String cleanContent(String raw) {
    var text = raw.replaceAll('\r\n', '\n').trim();
    if (text.isEmpty) return text;

    text = text
        .replaceAll(_markerTagRegex, '')
        .replaceAll(_uiNoiseRegex, ' ');

    final cleanedParagraphs = <String>[];
    for (final block in text.split(_doubleNewlineRegex)) {
      final lines = block
          .split('\n')
          .map((l) => l.replaceAll(_inlineSpaceRegex, ' ').trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;

      final keptLines = <String>[];
      for (final line in lines) {
        if (_optionLineRegex.hasMatch(line) && line.length < 220) continue;
        if (_commentaryLineRegex.hasMatch(line) && line.length < 320) continue;
        if (_crossLinkLineRegex.hasMatch(line)) continue;
        keptLines.add(line);
      }
      if (keptLines.isEmpty) continue;

      var para = keptLines.join('\n');
      para = para.replaceAllMapped(_spaceBeforePunctRegex, (m) => m.group(1)!);
      cleanedParagraphs.add(para.trim());
    }

    return cleanedParagraphs.join('\n\n').trim();
  }

  int _calculateReadingMinutes() {
    final words = content.split(_anySpaceRegex).where((w) => w.isNotEmpty).length;
    return (words / 200).ceil().clamp(1, 999);
  }

  static Summary sanitize(Summary s) => Summary(
    id: s.id,
    title: cleanTitle(s.title),
    content: cleanContent(s.content),
    createdAt: s.createdAt,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'content': content,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Summary.fromMap(Map<String, Object?> map) => sanitize(
    Summary(
      id: map['id'] as int?,
      title: map['title'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    ),
  );
}
