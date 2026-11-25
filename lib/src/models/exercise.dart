import '../utils/text_normalization.dart';

class Exercise {
  final int? id;
  final int difficulty;
  final String question;
  final List<String> options;
  final int correctIndex;
  final DateTime createdAt;
  final String? sourceUrl;
  final String? categoryId;
  final String? subcategory;
  final String? explanation;

  /// -1 denotes an original question without a verified answer key.
  bool get hasAnswer => correctIndex >= 0 && correctIndex < options.length;

  /// Cached normalized search text to ensure 60fps instant filtering without
  /// re-normalizing multi-paragraph stems and options on every keystroke.
  late final String searchIndex = normalizeText(
    '$question ${options.join(' ')} ${explanation ?? ''} ${subcategory ?? ''}',
  );

  /// Cached progress key for O(1) stats lookups without toIso8601String recomputations.
  late final String progressKey = 'exercise:$id:${createdAt.toIso8601String()}';

  Exercise({
    this.id,
    this.difficulty = 1,
    this.sourceUrl,
    this.categoryId,
    this.subcategory,
    this.explanation,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.createdAt,
  });

  /// Matches where an option accidentally continues into the answer/resolution
  /// block, whether separated by a newline OR inline after a sentence.
  static final RegExp _optionTailBoundaryRegex = RegExp(
    r'(?:(?:^|\n)\s*|\s+)(?:\[Gabarito/Resposta\]:?|(?:Ver|Mostrar|Ocultar|Esconder|Confira(?:\s+a)?)\s+resposta\b|Resolu[çc][aã]o\s*[:–-]?|Gabarito\s*[:–-]?|Resposta(?:\s+correta|\s+certa)?\s*[:–-]?|Alternativa\s+(?:correta|certa)\s*[:=–-]?|Letra\s+(?:correta|certa)\s*[:=–-]?|Op[çc][aã]o\s+(?:correta|certa)\s*[:=–-]?|Coment[aá]rio\s*[:–-]?|Justificativa\s*[:–-]?|Fontes?\s*:|Refer[eê]ncias?\s*:|Bibliografia\s*:|Veja\s+tamb[eé]m\b|Leia\s+tamb[eé]m\b|Tabela\s+com\s+os\b)|(?:^|\n)\s*(?:Resolu[çc][aã]o\b|Gabarito\b|Alternativa\s+[a-eA-E](?:\b|[.)])|Letra\s+[a-eA-E](?:\b|[.)]))',
    caseSensitive: false,
  );

  /// Detects commentary lines that start with "ERRADA:", "CORRETA:", "INCORRETA:"
  /// which some portals (e.g. Toda Matéria) prefix with `a)`, `b)`, `c)` inside
  /// the resolution block.
  static final RegExp _commentaryOptionRegex = RegExp(
    r'^\s*(?:[a-eA-E]\s*[).:-]\s*)?(?:ERRAD[AO]S?|CORRET[AO]S?|INCORRET[AO]S?)\s*[:–-]',
    caseSensitive: false,
  );

  static final RegExp _embeddedAnswerKeyRegex = RegExp(
    r'(?:\[Gabarito/Resposta\]:?|(?:A\s+)?alternativa(?:\s+correta|\s+certa)?|(?:A\s+)?resposta(?:\s+correta|\s+certa)?|gabarito(?:\s+oficial)?|letra(?:\s+correta|\s+certa)?|op[çc][aã]o(?:\s+correta|\s+certa)?|item(?:\s+correto|\s+certo)?)\s*(?:[ée]\s+a\s+)?[:=–-]?\s*(?:alternativa\s+|letra\s+|op[çc][aã]o\s+|item\s+)?([a-eA-E])(?:\b|[.)])|([a-eA-E])\s*[).:-]\s*(?:CORRET[AO]|CERT[AO]|VERDADEIR[AO])\b',
    caseSensitive: false,
  );

  static final RegExp _explanationCutoffRegex = RegExp(
    r'(?:^|\n)\s*(?:Fontes?\s*:|Refer[eê]ncias?\s*:|Bibliografia\s*:|Veja\s+tamb[eé]m\b|Leia\s+tamb[eé]m\b|Tabela\s+com\s+os\b|Continua\s+ap[oó]s\s+a\s+publicidade\b)',
    caseSensitive: false,
  );

  static final RegExp _uiNoiseRegex = RegExp(
    r'\b(?:Ver\s+Resposta|Mostrar\s+Resposta|Ocultar\s+Resposta|Esconder\s+Resposta|Confira\s+a\s+resposta|Continua\s+ap[oó]s\s+a\s+publicidade|Publicidade)\b\s*[:–-]?\s*',
    caseSensitive: false,
  );

  static final RegExp _seoParentheticalRegex = RegExp(
    r'\s*\((?:com\s+)?(?:gabarito|respostas?|exerc[ií]cios?\s+resolvidos?)[^)]*\)',
    caseSensitive: false,
  );

  static final RegExp _legacyDisclaimerRegex = RegExp(
    r'(?:\n|^)\s*(?:A\s+apostila\s+n[aã]o\s+trouxe\s+um\s+gabarito\s+reconhecido\b[^\n]*|Quest[aã]o\s+sem\s+gabarito\s+oficial\s+detectado\b[^\n]*)\s*',
    caseSensitive: false,
  );

  static final RegExp _questionPrefixNoiseRegex = RegExp(
    r'^(?:quest[oõ]es|exerc[ií]cios|lista\s+de\s+exerc[ií]cios|atividades)\s+(?:sobre|de|do|da|dos|das)\s+(?:a\s+|o\s+|os\s+|as\s+)?',
    caseSensitive: false,
  );

  static final RegExp _publisherSuffixRegex = RegExp(
    r'\s*[-|–]\s*(?:Toda\s+Mat[eé]ria|Brasil\s+Escola|Mundo\s+Educa[çc][aã]o|InfoEscola|S[oó]\s+Matem[aá]tica).*$',
    caseSensitive: false,
  );

  static final RegExp _legalArticleBreakRegex = RegExp(
    r'(?<=[.:;”"])\s+(?=Art\.\s*\d+)',
    caseSensitive: false,
  );

  static final RegExp _romanNumeralBreakRegex = RegExp(
    r'(?<=[.:;])\s+(?=(?:I|II|III|IV|V)\s*[–—.-]\s+[A-ZÁÉÍÓÚÂÊÔÃÕÇ])',
  );

  static final RegExp _doubleNewlineRegex = RegExp(r'\n{2,}');
  static final RegExp _multiNewlineRegex = RegExp(r'\n+');
  static final RegExp _inlineSpaceRegex = RegExp(r'[ \t]+');
  static final RegExp _anySpaceRegex = RegExp(r'\s+');
  static final RegExp _leadingOptionMarkerRegex = RegExp(
    r'^(?:[a-eA-E]|\d)\s*[).:-]\s+',
  );
  static final RegExp _gabaritoTagPrefixRegex = RegExp(
    r'^\[Gabarito/Resposta\]:?\s*',
    caseSensitive: false,
  );
  static final RegExp _resolucaoPrefixRegex = RegExp(
    r'^Resolu[çc][aã]o\s*[:–-]?\s*',
    caseSensitive: false,
  );
  static final RegExp _inlineCommentaryBreakRegex = RegExp(
    r'(?<=[.!?])\s+(?=(?:[a-eA-E]\s*[).:-]\s*)?(?:ERRAD[AO]|CORRET[AO]|INCORRET[AO])\s*:)',
    caseSensitive: false,
  );

  static String cleanQuestionText(String raw) {
    var text = raw.replaceAll('\r\n', '\n').trim();
    if (text.isEmpty) return text;

    text = text.replaceAll(_seoParentheticalRegex, '');
    text = text.replaceAll(_legacyDisclaimerRegex, '');

    final dashIdx = text.indexOf(' — ');
    if (dashIdx > 0) {
      var prefix = text.substring(0, dashIdx).trim();
      final rest = text.substring(dashIdx + 3).trim();
      prefix = prefix
          .replaceFirst(_questionPrefixNoiseRegex, '')
          .replaceFirst(_publisherSuffixRegex, '')
          .trim();
      if (prefix.isNotEmpty) {
        prefix = prefix[0].toUpperCase() + prefix.substring(1);
        text = '$prefix — $rest';
      } else {
        text = rest;
      }
    }

    text = text.replaceAll(_uiNoiseRegex, ' ');
    text = text.replaceAllMapped(_legalArticleBreakRegex, (_) => '\n\n');
    text = text.replaceAllMapped(_romanNumeralBreakRegex, (_) => '\n');

    final paragraphs = text
        .split(_doubleNewlineRegex)
        .map(
          (p) => p
              .split('\n')
              .map((l) => l.replaceAll(_inlineSpaceRegex, ' ').trim())
              .where((l) => l.isNotEmpty)
              .join('\n'),
        )
        .where((p) => p.isNotEmpty)
        .toList();

    return paragraphs.join('\n\n');
  }

  static String cleanOptionText(String raw) {
    var text = raw
        .replaceAll(_uiNoiseRegex, ' ')
        .replaceAll(_anySpaceRegex, ' ')
        .trim();
    text = text.replaceFirst(_leadingOptionMarkerRegex, '');
    return text.trim();
  }

  static String? cleanExplanationText(String? raw) {
    if (raw == null) return null;
    var text = raw.replaceAll('\r\n', '\n').trim();
    if (text.isEmpty) return null;

    final cutoff = _explanationCutoffRegex.firstMatch(text);
    if (cutoff != null) {
      text = text.substring(0, cutoff.start).trim();
    }

    text = text
        .replaceAll(_uiNoiseRegex, '')
        .replaceFirst(_gabaritoTagPrefixRegex, '')
        .replaceFirst(_resolucaoPrefixRegex, '')
        .trim();

    text = text.replaceAllMapped(_inlineCommentaryBreakRegex, (_) => '\n\n');

    final paragraphs = text
        .split(_doubleNewlineRegex)
        .map(
          (p) => p
              .split('\n')
              .map((l) => l.replaceAll(_inlineSpaceRegex, ' ').trim())
              .where((l) => l.isNotEmpty)
              .join('\n'),
        )
        .where((p) => p.isNotEmpty)
        .toList();

    final result = paragraphs.join('\n\n').trim();
    return result.isEmpty ? null : result;
  }

  /// Formats the exercise as readable plain text for clipboard sharing.
  String toClipboardText() {
    final buffer = StringBuffer(question)..writeln();
    for (var i = 0; i < options.length; i++) {
      final letter = String.fromCharCode(97 + i);
      buffer.writeln('$letter) ${options[i]}');
    }
    if (hasAnswer) {
      final letter = String.fromCharCode(65 + correctIndex);
      buffer.writeln('\nGabarito: Alternativa $letter');
    }
    if (explanation != null && explanation!.trim().isNotEmpty) {
      buffer.writeln('Resolução: ${explanation!.trim()}');
    }
    return buffer.toString().trim();
  }

  /// Cleans options that accidentally swallowed the resolution/answer key,
  /// inline "Ver Resposta", or "ERRADA:/CORRETA:" commentary lines, and
  /// recovers `correctIndex` and `explanation`.
  static Exercise sanitize(Exercise ex) {
    final cleanedQuestion = cleanQuestionText(ex.question);
    if (ex.options.isEmpty) {
      return Exercise(
        id: ex.id,
        difficulty: ex.difficulty,
        sourceUrl: ex.sourceUrl,
        categoryId: ex.categoryId,
        subcategory: ex.subcategory,
        explanation: cleanExplanationText(ex.explanation),
        question: cleanedQuestion,
        options: const [],
        correctIndex: ex.correctIndex,
        createdAt: ex.createdAt,
      );
    }

    final rawOptions = List<String>.from(ex.options);
    final cleanedOptions = <String>[];
    final extraExplanationParts = <String>[];
    var resolvedIndex = ex.correctIndex;
    var cutOccurred = false;

    for (var i = 0; i < rawOptions.length; i++) {
      final opt = rawOptions[i].trim();
      if (opt.isEmpty) continue;

      if (cutOccurred || _commentaryOptionRegex.hasMatch(opt)) {
        extraExplanationParts.add(opt);
        continue;
      }

      final match = _optionTailBoundaryRegex.firstMatch(opt);
      if (match != null && match.start > 0) {
        final head = cleanOptionText(opt.substring(0, match.start));
        final tail = opt.substring(match.start).trim();
        if (head.isNotEmpty) {
          cleanedOptions.add(head);
        }
        if (tail.isNotEmpty) {
          extraExplanationParts.add(tail);
        }
        cutOccurred = true;
      } else if (opt.contains('\n')) {
        final lines = opt
            .split(_multiNewlineRegex)
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .toList();
        if (lines.length > 1) {
          final tailText = lines.sublist(1).join('\n');
          final ansMatch = _embeddedAnswerKeyRegex.firstMatch(tailText);
          if (ansMatch != null) {
            cleanedOptions.add(cleanOptionText(lines.first));
            extraExplanationParts.add(tailText);
            cutOccurred = true;
          } else if (cleanedOptions.isNotEmpty &&
              cleanedOptions.every((o) => !o.contains('\n') && o.length < 90) &&
              lines.first.length < 90 &&
              tailText.length > 80) {
            cleanedOptions.add(cleanOptionText(lines.first));
            extraExplanationParts.add(tailText);
            cutOccurred = true;
          } else {
            cleanedOptions.add(cleanOptionText(opt));
          }
        } else {
          cleanedOptions.add(cleanOptionText(opt));
        }
      } else {
        cleanedOptions.add(cleanOptionText(opt));
      }
    }

    final combinedExplanationRaw = [
      if (ex.explanation != null && ex.explanation!.trim().isNotEmpty)
        ex.explanation!.trim(),
      ...extraExplanationParts,
    ].join('\n\n');

    if (resolvedIndex < 0 || resolvedIndex >= cleanedOptions.length) {
      final ansMatch = _embeddedAnswerKeyRegex.firstMatch(
        combinedExplanationRaw,
      ) ?? _embeddedAnswerKeyRegex.firstMatch(cleanedQuestion);
      if (ansMatch != null) {
        final letterStr = (ansMatch.group(1) ?? ansMatch.group(2))!.toLowerCase();
        final idx = letterStr.codeUnitAt(0) - 'a'.codeUnitAt(0);
        if (idx >= 0 && idx < cleanedOptions.length) {
          resolvedIndex = idx;
        }
      }
    }

    final resolvedExplanation = cleanExplanationText(
      combinedExplanationRaw.isEmpty ? null : combinedExplanationRaw,
    );

    return Exercise(
      id: ex.id,
      difficulty: ex.difficulty,
      sourceUrl: ex.sourceUrl,
      categoryId: ex.categoryId,
      subcategory: ex.subcategory,
      explanation: resolvedExplanation,
      question: cleanedQuestion,
      options: cleanedOptions,
      correctIndex:
          resolvedIndex >= 0 && resolvedIndex < cleanedOptions.length
          ? resolvedIndex
          : -1,
      createdAt: ex.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'difficulty': difficulty,
    'question': question,
    'sourceUrl': sourceUrl,
    'categoryId': categoryId,
    'subcategory': subcategory,
    'explanation': explanation,
    'options': options.join('||'),
    'correctIndex': correctIndex,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Exercise.fromMap(Map<String, Object?> map) => sanitize(
    Exercise(
      id: map['id'] as int?,
      difficulty: (map['difficulty'] as int? ?? 1).clamp(0, 2),
      sourceUrl: map['sourceUrl'] as String?,
      categoryId: map['categoryId'] as String?,
      subcategory: map['subcategory'] as String?,
      explanation: map['explanation'] as String?,
      question: map['question'] as String,
      options: (map['options'] as String).isEmpty
          ? const []
          : (map['options'] as String).split('||'),
      correctIndex: map['correctIndex'] as int,
      createdAt: DateTime.parse(map['createdAt'] as String),
    ),
  );
}
