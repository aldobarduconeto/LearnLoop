import '../utils/text_normalization.dart';
import '../models/category.dart';
import '../models/exercise.dart';
import '../models/flashcard.dart';
import '../models/study_plan.dart';
import '../models/summary.dart';
import 'language_study_generator.dart';
import 'academic_study_generator.dart';
import 'study_material.dart';
import 'web_content_service.dart';

/// Builds study material strictly from real text retrieved from web sources or
/// user-imported files. Never fabricates questions, options, or facts.
class StudyMaterialBuilder {
  static final _whitespaceRegex = RegExp(r'\s+');
  static final _spaceBeforePunctRegex = RegExp(r'\s+([,.;:!?])');
  static final _sourceLineRegex = RegExp(
    r'\n*Fonte:\s*https?://\S+',
    caseSensitive: false,
  );
  static final _sourceExtractRegex = RegExp(
    r'Fonte:\s*(https?://\S+)',
    caseSensitive: false,
  );
  static final _paragraphSplitRegex = RegExp(r'\n{2,}');
  static final _sentenceSplitRegex = RegExp(r'(?<=[.!?])\s+');
  static final _leadingMarkerRegex = RegExp(r'^[-•*\d.)\s]+');
  static final _questionNumberRegex = RegExp(
    r'(?:^|\n)\s*(?:(?:\[Quest[aã]o\]:?\s*)?(?:quest[aã]o|exerc[ií]cio|pergunta)\s*\d*\s*[:.)-]?|\d{1,2}\s*[.)-])\s+',
    caseSensitive: false,
  );
  static final _questionHeaderStartRegex = RegExp(
    r'^(?:quest[aã]o|exerc[ií]cio)\s*\d+\b',
    caseSensitive: false,
  );
  static final _proseAnswerNoiseRegex = RegExp(
    r'\b(?:Ver\s+Resposta|Alternativa\s+correta\s*:)',
    caseSensitive: false,
  );
  static final _nonContentNoiseRegex = RegExp(
    r'^(?:'
    r'leia\s+(?:tamb[eé]m|mais)|veja\s+(?:tamb[eé]m|mais|abaixo)|saiba\s+mais|'
    r'compartilhe\s+(?:este|no|nas|com)|siga(?:\-nos)?\s+nas\s+redes|inscreva\-se|'
    r'todos\s+os\s+direitos\s+reservados|copyright\s*©?|'
    r'publicado\s+em|atualizado\s+em|por\s+[a-z]+|'
    r'clique\s+aqui\s+para|baixe\s+o\s+app|deixe\s+(?:seu|um)\s+coment[aá]rio|'
    r'pol[ií]tica\s+de\s+privacidade|termos\s+de\s+uso|'
    r'publicidade|an[uú]ncio|continua\s+ap[oó]s|cr[eé]ditos\s+d(?:as?|os?)\s+imagens?|'
    r'avali[ae]\s+este\s+artigo|fonte\s+da\s+imagem|fale\s+conosco|quem\s+somos'
    r')\b',
    caseSensitive: false,
  );
  static final _optionMarkerRegex = RegExp(
    r'(?:^|\n)\s*(?:[\[(]?([a-e])[\]).:-]|\(([a-e])\))\s+',
    caseSensitive: false,
  );
  static final _inBlockAnswerRegex = RegExp(
    r'(?:\[Gabarito/Resposta\]:?|(?:A\s+)?alternativa(?:\s+correta|\s+certa)?|(?:A\s+)?resposta(?:\s+correta|\s+certa)?|gabarito(?:\s+oficial)?|letra(?:\s+correta|\s+certa)?|op[çc][aã]o(?:\s+correta|\s+certa)?|item(?:\s+correto|\s+certo)?)\s*(?:[ée]\s+a\s+)?[:=–-]?\s*(?:alternativa\s+|letra\s+|op[çc][aã]o\s+|item\s+)?([a-e])(?:\b|[.)])|([a-e])\s*[).:-]\s*(?:CORRET[AO]|CERT[AO]|VERDADEIR[AO])\b',
    caseSensitive: false,
  );
  static final _postOptionBoundaryRegex = RegExp(
    r'(?:(?:^|\n)\s*|\s+)(?:\[Gabarito/Resposta\]:?|(?:Ver|Mostrar|Ocultar|Esconder|Confira(?:\s+a)?)\s+resposta\b|Resolu[çc][aã]o\s*[:–-]?|Gabarito\s*[:–-]?|Resposta(?:\s+correta|\s+certa)?\s*[:–-]?|Alternativa\s+(?:correta|certa)\s*[:=–-]?|Letra\s+(?:correta|certa)\s*[:=–-]?|Op[çc][aã]o\s+(?:correta|certa)\s*[:=–-]?|Coment[aá]rio\s*[:–-]?|Justificativa\s*[:–-]?|Fontes?\s*:|Refer[eê]ncias?\s*:|Bibliografia\s*:|Veja\s+tamb[eé]m\b|Leia\s+tamb[eé]m\b|Tabela\s+com\s+os\b)|(?:^|\n)\s*(?:Resolu[çc][aã]o\b|Gabarito\b|Alternativa\s+[a-e](?:\b|[.)])|Letra\s+[a-e](?:\b|[.)]))',
    caseSensitive: false,
  );
  static final _commentaryOptionRegex = RegExp(
    r'^\s*(?:[a-e]\s*[).:-]\s*)?(?:ERRAD[AO]S?|CORRET[AO]S?|INCORRET[AO]S?)\s*[:–-]',
    caseSensitive: false,
  );
  static final _globalAnswerRegex = RegExp(
    r'(\d{1,2})\s*[\).:-]?\s*(?:alternativa\s+|letra\s+|gabarito\s*[:=-]?\s*|resposta\s*[:=-]?\s*)?([a-e])\b',
    caseSensitive: false,
  );
  static final _gabaritoSectionRegex = RegExp(
    r'(?:^|\n)\s*gabarito\b[\s\S]*$',
    caseSensitive: false,
  );
  static final _numberedHeaderRegex = RegExp(
    r'^(?:quest[aã]o|exerc[ií]cio|pergunta)?\s*(\d{1,2})\b',
    caseSensitive: false,
  );
  static final _cleanHeaderRegex = RegExp(
    r'^(?:\[Quest[aã]o\]:?\s*)?(?:(?:quest[aã]o|exerc[ií]cio|pergunta)\s*\d*\s*[:.)-]?|\d{1,2}\s*[.)-])\s*',
    caseSensitive: false,
  );
  static final _interrogativeRegex = RegExp(
    r'\b(?:qual|quais|como|por que|porque|o que|determine|calcule|explique|assinale|analise|julgue|resolva|encontre|identifique|demonstre|mostre que)\b',
    caseSensitive: false,
  );
  static final _openAnswerSplitRegex = RegExp(
    r'(?:\[Gabarito/Resposta\]:?|(?:Ver|Mostrar|Confira(?:\s+a)?)\s+resposta\b|resolu[çc][aã]o\s*:|resposta\s*:|gabarito\s*:)',
    caseSensitive: false,
  );
  static final _definitionSplitRegex = RegExp(
    r'^([^.:\n]{3,90}?)\s+(?:é|são|consiste em|define-se como|representa|indica|significa|refere-se a)\s+(.{25,320})$',
    caseSensitive: false,
  );
  static final _colonDefinitionRegex = RegExp(
    r'^([^:\n]{3,80}):\s+(.{25,320})$',
  );
  static final _mathPertinenceRegex = RegExp(
    r'[\d+\-*/=^√∫%<>]|\bx\b|\by\b|\bf\(x\)|calcule|determine|resolva|equa[çc][aã]o|valor\s+de|resultado|montante|juros|derivada|integral|limite',
    caseSensitive: false,
  );
  static final _historyPertinenceRegex = RegExp(
    r'\b(?:1\d{3}|20\d{2}|s[eé]c(?:ulo|\.)?|[IVXLCDM]{2,}|revolu[çc][aã]o|guerra|tratado|rep[uú]blica|imp[eé]rio|era|governo|crise|batalha|acordo|constituinte|golpe|doutrina)\b',
    caseSensitive: false,
  );

  /// Precomputed normalized category names and subcategories to avoid
  /// re-normalizing 25 categories and 223 subcategories on every article check.
  static final List<({String normCatName, List<({String normSub, String slug})> subs})>
  _normalizedCatalog = [
    for (final cat in Category.allCategories)
      (
        normCatName: normalizeText(cat.name).trim(),
        subs: [
          for (final s in cat.subcategories)
            (
              normSub: normalizeText(s).trim(),
              slug: normalizeText(s).trim().replaceAll(' ', '-'),
            ),
        ],
      ),
  ];

  static String _clean(String text) => text
      .replaceAll(_whitespaceRegex, ' ')
      .replaceAllMapped(_spaceBeforePunctRegex, (m) => m.group(1)!)
      .trim();

  static bool _isStubOrSyllabusContent(String rawBody) {
    final withoutSource = rawBody.replaceAll(_sourceLineRegex, '').trim();
    if (withoutSource.length < 220) return true;
    final norm = normalizeText(withoutSource);
    if ((norm.contains('voce esta em ') ||
            norm.contains('pagina inicial') ||
            norm.contains('home >') ||
            norm.contains('indice >') ||
            norm.endsWith('> indice') ||
            norm.contains(' > indice')) &&
        withoutSource.length < 550) {
      return true;
    }
    if ((norm.contains('carga horaria') || norm.contains('videos de')) &&
        (norm.contains('curso de') ||
            norm.contains('aproximadamente') ||
            norm.contains('a1 a b2')) &&
        withoutSource.length < 500) {
      return true;
    }
    if (norm.contains(
          'foca em comunicacao pratica atraves de uma metodologia',
        ) &&
        withoutSource.length < 500) {
      return true;
    }
    if ((norm.contains('clique aqui para') ||
            norm.contains('faca login para') ||
            norm.contains('assine para ter acesso')) &&
        withoutSource.length < 400) {
      return true;
    }
    return false;
  }

  /// Checks whether a topic/article strictly matches the requested subcategory,
  /// rejecting sibling subcategories (e.g. "Matemática Financeira" when studying
  /// "Matemática Discreta") and generic category-only pages (e.g. "Matemática"
  /// or "Matemática Viva").
  static bool isStrictSubcategoryMatch({
    required String subcategory,
    required String articleTitle,
    required String body,
    String url = '',
    String? categoryId,
    String focus = '',
    List<String> extraAllowedTopics = const [],
  }) {
    if (_isStubOrSyllabusContent(body)) return false;

    final normSub = normalizeText(subcategory).trim();
    if (normSub.isEmpty) return false;
    final normTitle = normalizeText(articleTitle).trim();
    final normUrl = normalizeText(Uri.decodeFull(url));
    final normBody = normalizeText(body);
    final normLead = normBody.length > 700
        ? normBody.substring(0, 700)
        : normBody;
    final subSpecific = WebContentService.specificTerms(subcategory);

    // 1. Reject explicit collisions with other subcategories from the catalog.
    for (final cat in _normalizedCatalog) {
      final normCatName = cat.normCatName;
      if (normSub != normCatName &&
          (normTitle == normCatName ||
              normTitle == '$normCatName viva' ||
              normTitle.startsWith('$normCatName viva '))) {
        if (subSpecific.isNotEmpty &&
            !subSpecific.every(
              (t) => normTitle.contains(t) || normLead.contains(t),
            )) {
          return false;
        }
      }
      for (final other in cat.subs) {
        if (other.normSub == normSub || other.normSub.length < 4) continue;
        if ((normTitle.contains(other.normSub) ||
                normUrl.contains(other.slug)) &&
            !normTitle.contains(normSub)) {
          return false;
        }
      }
    }

    // 2. If focus is specified, require focus terms to appear in the article.
    if (focus.trim().isNotEmpty) {
      final focusTerms = WebContentService.specificTerms(focus);
      final allWords = WebContentService.terms('$articleTitle $url $body');
      if (focusTerms.isNotEmpty && !focusTerms.every(allWords.contains)) {
        return false;
      }
    }

    // 3. Direct phrase match of the subcategory in title, URL, or lead paragraph.
    if (normTitle.contains(normSub) ||
        normUrl.contains(normSub.replaceAll(' ', '-')) ||
        normUrl.contains(normSub.replaceAll(' ', '_')) ||
        normLead.contains(normSub)) {
      return true;
    }

    final titleAndUrlWords = WebContentService.terms(
      '$articleTitle ${Uri.decodeFull(url)}',
    );
    final leadWords = WebContentService.terms(
      '$articleTitle ${Uri.decodeFull(url)} $normLead',
    );

    // 4. All specific (non-generic-root) terms AND all core terms of the subcategory
    // appear in the title/URL/lead.
    final subCore = WebContentService.coreTerms(subcategory);
    if (subSpecific.isNotEmpty &&
        subSpecific.every(titleAndUrlWords.contains) &&
        subCore.every(leadWords.contains)) {
      return true;
    }

    // 5. Check known strict subtopics for this subcategory.
    final allowedPhrases = <String>[
      ...?StudyPlan.subcategorySubtopics[normSub],
      ...extraAllowedTopics,
    ];
    for (final phrase in allowedPhrases) {
      final normPhrase = normalizeText(phrase).trim();
      if (normPhrase.isEmpty) continue;
      if (normTitle.contains(normPhrase) ||
          normUrl.contains(normPhrase.replaceAll(' ', '-'))) {
        return true;
      }
      final phraseSpecific = WebContentService.specificTerms(phrase);
      if (phraseSpecific.length >= 2 &&
          phraseSpecific.every(titleAndUrlWords.contains)) {
        return true;
      }
    }

    return false;
  }

  static bool matchesPlan(WebArticle article, StudyPlan plan) {
    return isStrictSubcategoryMatch(
      subcategory: plan.subcategory,
      articleTitle: article.title,
      body: article.text,
      url: article.url,
      categoryId: plan.categoryId,
      focus: plan.focus,
      extraAllowedTopics: plan.searchTopics,
    );
  }

  /// Validates an existing or newly generated [Summary] so stub pages or
  /// off-subcategory summaries from earlier runs are filtered out.
  static bool isSummaryValid(Summary summary, {StudyPlan? activePlan}) {
    final normSummaryTitle = normalizeText(summary.title).trim();
    if (normSummaryTitle.startsWith('nota de estudo')) {
      if (activePlan != null) {
        final normPlanSub = normalizeText(activePlan.subcategory).trim();
        if (normSummaryTitle.contains(' · ') &&
            !normSummaryTitle.contains(normPlanSub)) {
          return false;
        }
      }
      return summary.content.trim().isNotEmpty;
    }
    if (_isStubOrSyllabusContent(summary.content)) return false;

    final dashIndex = summary.title.indexOf(' — ');
    if (dashIndex >= 0) {
      final label = summary.title.substring(0, dashIndex).trim();
      final articleTitle = summary.title.substring(dashIndex + 3).trim();
      final subcat = label.split(' · ').first.trim();
      if (subcat.isNotEmpty &&
          subcat != 'Revisão local Gemma 4 E2B' &&
          articleTitle.isNotEmpty) {
        final urlMatch = _sourceExtractRegex.firstMatch(summary.content);
        final url = urlMatch?.group(1) ?? '';
        if (!isStrictSubcategoryMatch(
          subcategory: subcat,
          articleTitle: articleTitle,
          body: summary.content,
          url: url,
          categoryId: activePlan?.categoryId,
        )) {
          return false;
        }
      }
    }

    if (activePlan != null) {
      final normPlanSub = normalizeText(activePlan.subcategory).trim();
      if (dashIndex >= 0) {
        final labelSub = normalizeText(
          summary.title.substring(0, dashIndex).split(' · ').first,
        ).trim();
        if (labelSub != 'revisao local gemma 4 e2b' &&
            labelSub != normPlanSub) {
          return false;
        }
      } else {
        final normTitle = normalizeText(summary.title).trim();
        if (!normTitle.contains(normPlanSub) &&
            !normalizeText(summary.content).contains(normPlanSub)) {
          return false;
        }
      }
    }
    return true;
  }

  static StudyMaterial build(
    WebContentResult web, {
    required String topic,
    StudyPlan? plan,
  }) {
    final matching = plan == null
        ? web.articles
        : web.articles.where((a) => matchesPlan(a, plan)).toList();

    final now = DateTime.now();
    final labelPrefix = plan != null ? '${plan.label} — ' : '';
    final summaries = <Summary>[];
    final flashcards = <Flashcard>[];
    final exercises = <Exercise>[];
    final sources = <String>{};
    final seenQuestions = <String>{};

    final seenSummariesTopics = <String>{};

    for (final article in matching) {
      final cleanArticleTitle = Summary.cleanTitle(article.title);
      final normTitle = normalizeText(cleanArticleTitle);

      // Prevent flood of repetitive duplicate topics (e.g. 10 alphabet articles)
      final isAlphabet = normTitle.contains('alfabeto');
      if (isAlphabet && seenSummariesTopics.contains('topic:alfabeto')) {
        continue;
      }
      if (isAlphabet) seenSummariesTopics.add('topic:alfabeto');

      final titleTokens = normTitle
          .split(RegExp(r'\W+'))
          .where((t) => t.length > 3 && !t.startsWith('guia') && !t.startsWith('iniciante') && !t.startsWith('como'))
          .toSet();
      if (titleTokens.isNotEmpty) {
        final tokenKey = titleTokens.take(3).join('_');
        if (seenSummariesTopics.contains(tokenKey)) continue;
        seenSummariesTopics.add(tokenKey);
      }

      final parsed = fromText(
        article.text,
        cleanArticleTitle,
        plan: plan,
        sourceUrl: article.url,
      );
      final proseParagraphs = _extractProseParagraphs(
        article.text.replaceAll('\r\n', '\n').trim(),
      );
      if (proseParagraphs.isNotEmpty) {
        final summaryBody = proseParagraphs.take(6).join('\n\n');
        final summaryGoalHeader = (summaries.isEmpty && plan?.description.trim().isNotEmpty == true)
            ? '> 🎯 **Objetivo & Motivo do Estudo:** ${plan!.description.trim()}\n\n'
            : '';
        final fullContent = article.url.isNotEmpty
            ? '$summaryGoalHeader$summaryBody\n\nFonte: ${article.url}'
            : '$summaryGoalHeader$summaryBody';
        final candidateSummary = Summary.sanitize(
          Summary(
            title: '$labelPrefix$cleanArticleTitle',
            content: fullContent,
            createdAt: now,
          ),
        );
        if (isSummaryValid(candidateSummary, activePlan: plan)) {
          summaries.add(candidateSummary);
          sources.add(article.source);
        }
      }
      for (final card in parsed.cards) {
        final key = normalizeText(card.question);
        if (seenQuestions.add('fc:$key')) {
          flashcards.add(card);
          sources.add(article.source);
        }
      }
      for (final ex in parsed.exercises) {
        final key = normalizeText(ex.question);
        if (seenQuestions.add('ex:$key')) {
          exercises.add(ex);
          sources.add(article.source);
        }
      }
    }

    final isLang = LanguageStudyGenerator.isLanguageTopic(
      plan?.categoryId,
      plan?.subcategory,
      topic,
    );
    if (isLang) {
      final langPkg = LanguageStudyGenerator.generateCompletePackage(
        language: plan?.subcategory ?? topic,
        difficulty: plan?.difficulty ?? 0,
        subcategory: plan?.subcategory ?? topic,
        labelPrefix: labelPrefix,
        description: plan?.description,
      );

      // Guarantee balanced pedagogical exercises for Vocabulário, Gramática, and Leitura
      if (exercises.length < 9) {
        for (final ex in langPkg.exercises) {
          final key = normalizeText(ex.question);
          if (seenQuestions.add('ex:$key')) {
            exercises.add(ex);
          }
        }
      }

      // Guarantee flashcards exist
      if (flashcards.length < 5) {
        for (final card in langPkg.flashcards) {
          final key = normalizeText(card.question);
          if (seenQuestions.add('fc:$key')) {
            flashcards.add(card);
          }
        }
      }

      // Guarantee structured summaries for Vocabulário, Gramática, and Leitura exist
      if (summaries.length < 3) {
        for (final s in langPkg.summaries) {
          if (!summaries.any((existing) => normalizeText(existing.title).contains(normalizeText(s.title)))) {
            summaries.add(s);
          }
        }
      }
    }

    final isAcademic = AcademicStudyGenerator.isAcademicOrUnconventionalTopic(
      plan?.categoryId,
      plan?.subcategory,
      topic,
    );
    if (isAcademic) {
      final academicPkg = AcademicStudyGenerator.generatePackage(
        subcategory: plan?.subcategory ?? topic,
        difficulty: plan?.difficulty ?? 1,
        categoryId: plan?.categoryId,
        labelPrefix: labelPrefix,
        description: plan?.description,
      );

      // Guarantee rigorous exercises exist for unconventional/college topics
      if (exercises.length < 8) {
        for (final ex in academicPkg.exercises) {
          final key = normalizeText(ex.question);
          if (seenQuestions.add('ex:$key')) {
            exercises.add(ex);
          }
        }
      }

      // Guarantee flashcards exist
      if (flashcards.length < 5) {
        for (final card in academicPkg.flashcards) {
          final key = normalizeText(card.question);
          if (seenQuestions.add('fc:$key')) {
            flashcards.add(card);
          }
        }
      }

      // Guarantee structured summaries exist
      if (summaries.length < 3) {
        for (final s in academicPkg.summaries) {
          if (!summaries.any((existing) => normalizeText(existing.title).contains(normalizeText(s.title)))) {
            summaries.add(s);
          }
        }
      }
    }

    return StudyMaterial(
      summaries: summaries,
      flashcards: flashcards,
      exercises: exercises,
      sources: sources.toList(),
      warnings: web.warnings,
    );
  }

  static ({List<Flashcard> cards, List<Exercise> exercises}) fromText(
    String text,
    String title, {
    StudyPlan? plan,
    String? sourceUrl,
  }) {
    final timestamp = DateTime.now();
    final normalizedText = text.replaceAll('\r\n', '\n').trim();
    if (normalizedText.isEmpty) {
      return (cards: const <Flashcard>[], exercises: const <Exercise>[]);
    }

    final cleanTitle = Summary.cleanTitle(title);
    final difficulty = plan?.difficulty ?? 1;
    final categoryId = plan?.categoryId;
    final subcategory = plan?.subcategory;

    final exercises = _extractExercises(
      rawText: normalizedText,
      title: cleanTitle,
      difficulty: difficulty,
      sourceUrl: sourceUrl,
      categoryId: categoryId,
      subcategory: subcategory,
      now: timestamp,
    );

    final proseParagraphs = _extractProseParagraphs(normalizedText);
    final flashcards = _extractFlashcards(
      paragraphs: proseParagraphs,
      title: cleanTitle,
      plan: plan,
      categoryId: categoryId,
      subcategory: subcategory,
      now: timestamp,
    );

    return (cards: flashcards, exercises: exercises);
  }

  static List<String> _extractProseParagraphs(String text) {
    final result = <String>[];
    for (final raw in text.split(_paragraphSplitRegex)) {
      final trimmed = raw.trim();
      if (trimmed.length < 60) continue;
      if (trimmed.startsWith('[Questão]') ||
          trimmed.startsWith('[Gabarito/Resposta]') ||
          _commentaryOptionRegex.hasMatch(trimmed) ||
          _questionHeaderStartRegex.hasMatch(trimmed) ||
          _proseAnswerNoiseRegex.hasMatch(trimmed) ||
          _nonContentNoiseRegex.hasMatch(trimmed)) {
        continue;
      }
      if (_optionMarkerRegex.allMatches(trimmed).length >= 2) continue;
      final clean = _clean(trimmed);
      if (clean.length >= 60 && !_nonContentNoiseRegex.hasMatch(clean)) {
        result.add(clean);
      }
    }
    return result;
  }

  static List<Flashcard> _extractFlashcards({
    required List<String> paragraphs,
    required String title,
    required StudyPlan? plan,
    required String? categoryId,
    required String? subcategory,
    required DateTime now,
  }) {
    final cards = <Flashcard>[];
    final seenTerms = <String>{};
    final scopePrefix = plan != null ? '${plan.label} / ' : '';

    for (final paragraph in paragraphs) {
      for (final rawSentence in paragraph.split(_sentenceSplitRegex)) {
        final sentence = _clean(
          rawSentence.replaceFirst(_leadingMarkerRegex, ''),
        );
        if (sentence.length < 35 || sentence.length > 340) continue;

        final defMatch =
            _definitionSplitRegex.firstMatch(sentence) ??
            _colonDefinitionRegex.firstMatch(sentence);
        if (defMatch == null) continue;

        final term = _clean(defMatch.group(1)!);
        final definition = _clean(defMatch.group(2)!);
        if (term.length < 3 ||
            term.length > 75 ||
            definition.length < 25 ||
            term.split(' ').length > 9) {
          continue;
        }
        final normTerm = normalizeText(term);
        if (normTerm.isEmpty || !seenTerms.add(normTerm)) continue;

        cards.add(
          Flashcard.sanitize(
            Flashcard(
              question: '$scopePrefix$title: $term',
              answer: sentence,
              categoryId: categoryId,
              subcategory: subcategory,
              createdAt: now,
            ),
          ),
        );
        if (cards.length >= 8) return cards;
      }
    }
    return cards;
  }

  static List<Exercise> _extractExercises({
    required String rawText,
    required String title,
    required int difficulty,
    required String? sourceUrl,
    required String? categoryId,
    required String? subcategory,
    required DateTime now,
  }) {
    final exercises = <Exercise>[];

    final answerKeyByNumber = <int, int>{};
    final gabaritoSectionMatch = _gabaritoSectionRegex.firstMatch(rawText);
    if (gabaritoSectionMatch != null) {
      final section = gabaritoSectionMatch.group(0)!;
      for (final m in _globalAnswerRegex.allMatches(section)) {
        final num = int.tryParse(m.group(1)!);
        final letter = m.group(2)!.toLowerCase().codeUnitAt(0) - 97;
        if (num != null && letter >= 0 && letter < 5) {
          answerKeyByNumber[num] = letter;
        }
      }
    }

    final starts = _questionNumberRegex
        .allMatches(rawText)
        .map((m) => m.start)
        .toList();
    if (starts.isEmpty) return exercises;

    for (var i = 0; i < starts.length; i++) {
      final start = starts[i];
      final end = i + 1 < starts.length ? starts[i + 1] : rawText.length;
      final block = rawText.substring(start, end).trim();
      if (block.length < 30) continue;

      final numMatch = _numberedHeaderRegex.firstMatch(block);
      final questionNumber = numMatch != null
          ? int.tryParse(numMatch.group(1)!)
          : null;

      final allOptMatches = _optionMarkerRegex.allMatches(block).toList();
      if (allOptMatches.length >= 2) {
        final firstOptStart = allOptMatches.first.start;
        final stemRaw = block
            .substring(0, firstOptStart)
            .replaceFirst(_cleanHeaderRegex, '')
            .trim();
        final stem = Exercise.cleanQuestionText(stemRaw);
        if (stem.length < 12) continue;

        int? answerOffsetInBlock;
        final boundaryMatch = _postOptionBoundaryRegex.firstMatch(
          block.substring(firstOptStart),
        );
        if (boundaryMatch != null && boundaryMatch.start > 0) {
          answerOffsetInBlock = firstOptStart + boundaryMatch.start;
        }

        final inBlockMatch = _inBlockAnswerRegex.firstMatch(
          block.substring(firstOptStart),
        );
        int correctIndex = -1;
        if (inBlockMatch != null) {
          final inBlockAbsStart = firstOptStart + inBlockMatch.start;
          if (answerOffsetInBlock == null ||
              (inBlockAbsStart < answerOffsetInBlock &&
                  inBlockAbsStart > firstOptStart)) {
            answerOffsetInBlock = inBlockAbsStart;
          }
          final letter =
              inBlockMatch.group(1)!.toLowerCase().codeUnitAt(0) - 97;
          if (letter >= 0 && letter < 5) {
            correctIndex = letter;
          }
        }

        final optMatches = <RegExpMatch>[];
        for (final m in allOptMatches) {
          if (answerOffsetInBlock != null && m.start >= answerOffsetInBlock) {
            break;
          }
          final letterStr = (m.group(1) ?? m.group(2) ?? '').toLowerCase();
          if (letterStr.isEmpty) continue;
          final expectedLetter = String.fromCharCode(97 + optMatches.length);
          if (letterStr != expectedLetter) {
            if (optMatches.length >= 2) {
              if (answerOffsetInBlock == null || m.start < answerOffsetInBlock) {
                answerOffsetInBlock = m.start;
              }
              break;
            }
            continue;
          }
          optMatches.add(m);
          if (optMatches.length >= 5) break;
        }

        if (optMatches.length >= 2) {
          String? explanation;
          if (answerOffsetInBlock != null &&
              answerOffsetInBlock < block.length) {
            final tail = block.substring(answerOffsetInBlock).trim();
            explanation = Exercise.cleanExplanationText(tail);
          }

          final options = <String>[];
          for (var j = 0; j < optMatches.length; j++) {
            final optStart = optMatches[j].end;
            final optEnd = j + 1 < optMatches.length
                ? optMatches[j + 1].start
                : (answerOffsetInBlock != null && answerOffsetInBlock > optStart
                      ? answerOffsetInBlock
                      : block.length);
            if (optEnd <= optStart) continue;
            final rawOpt = block.substring(optStart, optEnd).trim();
            if (_commentaryOptionRegex.hasMatch(rawOpt)) {
              break;
            }
            final optText = Exercise.cleanOptionText(rawOpt);
            if (optText.isNotEmpty) options.add(optText);
          }

          if (correctIndex < 0 &&
              questionNumber != null &&
              answerKeyByNumber.containsKey(questionNumber)) {
            final mapped = answerKeyByNumber[questionNumber]!;
            if (mapped < options.length) correctIndex = mapped;
          }

          if (options.length >= 2) {
            exercises.add(
              Exercise.sanitize(
                Exercise(
                  difficulty: difficulty,
                  question: '$title — $stem',
                  options: options,
                  correctIndex:
                      correctIndex >= 0 && correctIndex < options.length
                      ? correctIndex
                      : -1,
                  explanation: explanation,
                  sourceUrl: sourceUrl,
                  categoryId: categoryId,
                  subcategory: subcategory,
                  createdAt: now,
                ),
              ),
            );
          }
        }
      } else {
        final splitMatch = _openAnswerSplitRegex.firstMatch(block);
        if (splitMatch == null) continue;
        final stem = Exercise.cleanQuestionText(
          block
              .substring(0, splitMatch.start)
              .replaceFirst(_cleanHeaderRegex, ''),
        );
        final resolution = Exercise.cleanExplanationText(
          block.substring(splitMatch.end),
        );
        if (stem.length < 18 ||
            resolution == null ||
            resolution.length < 10 ||
            (!stem.contains('?') && !_interrogativeRegex.hasMatch(stem))) {
          continue;
        }
        exercises.add(
          Exercise.sanitize(
            Exercise(
              difficulty: difficulty,
              question: '$title — $stem',
              options: const [],
              correctIndex: -1,
              explanation: resolution,
              sourceUrl: sourceUrl,
              categoryId: categoryId,
              subcategory: subcategory,
              createdAt: now,
            ),
          ),
        );
      }

      if (exercises.length >= 10) break;
    }

    // Prioriza questões altamente pertinentes à disciplina (contas/cálculos em exatas, eventos/datas em humanas)
    exercises.sort((a, b) {
      final aPertinent = isPertinentExercise(
        a.question,
        a.options,
        categoryId,
        subcategory,
      );
      final bPertinent = isPertinentExercise(
        b.question,
        b.options,
        categoryId,
        subcategory,
      );
      if (aPertinent && !bPertinent) return -1;
      if (!aPertinent && bPertinent) return 1;
      return 0;
    });

    return exercises;
  }

  /// Verifica se a questão é prioritária para a disciplina:
  /// - Em Matemática/Exatas: problemas de contas, cálculos e equações.
  /// - Em História/Humanas: questões sobre eventos históricos específicos, datas e conjunturas.
  static bool isPertinentExercise(
    String question,
    List<String> options,
    String? categoryId,
    String? subcategory,
  ) {
    final normSub = (subcategory ?? '').toLowerCase();
    final isMath = categoryId == 'math' ||
        normSub.contains('matemática') ||
        normSub.contains('matematica') ||
        normSub.contains('calculo') ||
        normSub.contains('cálculo') ||
        normSub.contains('álgebra') ||
        normSub.contains('algebra') ||
        normSub.contains('geometria') ||
        normSub.contains('física') ||
        normSub.contains('fisica') ||
        normSub.contains('química') ||
        normSub.contains('quimica') ||
        normSub.contains('estatística') ||
        normSub.contains('estatistica') ||
        normSub.contains('financeira');

    if (isMath) {
      final combined = '$question ${options.join(' ')}';
      return _mathPertinenceRegex.hasMatch(combined);
    }

    final isHistory = categoryId == 'history' ||
        categoryId == 'current_affairs' ||
        normSub.contains('historia') ||
        normSub.contains('história') ||
        normSub.contains('revolução') ||
        normSub.contains('revolucao') ||
        normSub.contains('guerra');

    if (isHistory) {
      final combined = '$question ${options.join(' ')}';
      return _historyPertinenceRegex.hasMatch(combined);
    }

    return true;
  }
}
