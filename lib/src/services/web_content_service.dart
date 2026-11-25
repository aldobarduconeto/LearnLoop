import 'request_service.dart';
import '../utils/text_normalization.dart';
import 'dart:convert';
import 'package:html/parser.dart' as html;
import 'package:html/dom.dart' show Text, Element, Node;
import 'package:xml/xml.dart';
import 'package:http/http.dart' as http;

class WebArticle {
  const WebArticle({
    required this.title,
    required this.text,
    required this.url,
    required this.source,
  });
  final String title, text, url, source;
  String get extract => text;
}

abstract class WebArticleCache {
  Future<List<WebArticle>> load(String key);
  Future<void> save(String key, List<WebArticle> articles);
}

class WebContentResult {
  const WebContentResult(this.articles, this.warnings);
  final List<WebArticle> articles;
  final List<String> warnings;
}

/// Each source fails independently; a blocked site cannot discard other results.
class WebContentService {
  WebContentService({http.Client? client, RequestService? requests, this.cache})
    : _requests =
          requests ??
          (client == null
              ? RequestService.shared
              : RequestService(client: client));
  final WebArticleCache? cache;
  static const maxArticlesPerSource = 12;
  final RequestService _requests;
  bool _refreshNetwork = false;
  static const languageCodes = {
    'Português': 'pt',
    'Inglês': 'en',
    'Espanhol': 'es',
    'Francês': 'fr',
    'Alemão': 'de',
    'Italiano': 'it',
    'Japonês': 'ja',
    'Chinês': 'zh',
    'Coreano': 'ko',
    'Russo': 'ru',
    'Árabe': 'ar',
    'Hindi': 'hi',
    'Grego': 'el',
    'Holandês': 'nl',
    'Sueco': 'sv',
    'Turco': 'tr',
    'Latim': 'la',
  };

  static final _nonAlnumRegex = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
  static final _whitespaceRegex = RegExp(r'\s+');
  static final _blockedExtRegex = RegExp(
    r'\.(pdf|zip|mp4|mp3|jpg|png|gif|jpeg|svg)$',
    caseSensitive: false,
  );
  static final _blockedPathRegex = RegExp(
    r'/(login|cadastro|assine|contato|termos|privacidade|politica|quem-somos|anuncie)(/|\.|$)',
    caseSensitive: false,
  );
  static final _crossLinkPrefixRegex = RegExp(
    r'^(Leia também|Veja também|Saiba mais|Anuncie)',
    caseSensitive: false,
  );
  static final _noiseLineRegex = RegExp(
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
  static const _blockedOpenWebDomains = {
    'youtube.com',
    'youtu.be',
    'facebook.com',
    'instagram.com',
    'tiktok.com',
    'twitter.com',
    'x.com',
    'pinterest.com',
    'linkedin.com',
    'reddit.com',
    'mercadolivre.com.br',
    'amazon.com.br',
    'amazon.com',
    'shopee.com.br',
    'brainly.com.br',
    'passeidireto.com',
    'scribd.com',
    'studocu.com',
  };

  static const _stopWords = {
    'para',
    'com',
    'uma',
    'das',
    'dos',
    'sobre',
    'the',
    'and',
    'por',
    'nos',
    'nas',
    'que',
    'como',
  };

  static const _searchIntentWords = {
    'fundamentos',
    'aplicacoes',
    'teoria',
    'lingua',
    'aula',
    'exercicios',
    'exercicio',
    'resolvidos',
    'resolvido',
    'questoes',
    'questao',
    'conceito',
    'conceitos',
    'resumo',
    'gabarito',
    'comentadas',
  };

  static const _genericDisciplineRoots = {
    'matematica',
    'fisica',
    'quimica',
    'biologia',
    'historia',
    'geografia',
    'literatura',
    'filosofia',
    'sociologia',
    'psicologia',
    'direito',
    'engenharia',
    'educacao',
    'design',
    'arte',
    'artes',
    'saude',
    'ciencia',
    'ciencias',
    'computacao',
    'desenvolvimento',
    'programacao',
    'gestao',
    'economia',
    'administracao',
    'estudos',
    'lingua',
    'idioma',
    'idiomas',
    'basico',
    'basica',
    'intermediario',
    'intermediaria',
    'avancado',
    'avancada',
    'geral',
    'introducao',
    'analise',
    'sistemas',
  };

  static String normalize(String text) => normalizeText(
    text,
  ).replaceAll(_nonAlnumRegex, ' ').replaceAll(_whitespaceRegex, ' ').trim();

  static Set<String> terms(String query) => normalize(query)
      .split(' ')
      .where(
        (t) =>
            t.length > 2 &&
            !_stopWords.contains(t) &&
            !_searchIntentWords.contains(t),
      )
      .toSet();

  /// Returns the core topic terms of [query] (excluding search intent modifiers).
  static Set<String> coreTerms(String query) => terms(query);

  /// Returns the specific distinguishing terms of [query] by removing broad
  /// discipline prefixes like "matematica" or "historia" when more specific
  /// qualifiers like "discreta" or "financeira" are present.
  static Set<String> specificTerms(String query) {
    final core = coreTerms(query);
    final specific = core.difference(_genericDisciplineRoots);
    return specific.isNotEmpty ? specific : core;
  }

  /// Checks whether a candidate link label + URL path matches the specific
  /// subcategory topic rather than just sharing a broad root like "matematica".
  static bool labelMatchesTopic(String label, String topic) {
    final normLabel = normalize(label);
    if (normLabel.isEmpty) return false;
    final spec = specificTerms(topic);
    if (spec.isEmpty) return true;
    if (spec.length == 1) {
      return normLabel.contains(spec.first);
    }
    final matched = spec.where(normLabel.contains).length;
    return matched >= (spec.length * 0.7).ceil();
  }

  /// Checks whether a parsed [WebArticle] actually covers the specific [topic]
  /// and is not an index/breadcrumb stub.
  static bool articleMatchesTopic(WebArticle article, String topic) {
    final normBody = normalize(article.text);
    if (normBody.length < 160) return false;
    if (normBody.startsWith('voce esta em ') &&
        normBody.contains(' indice') &&
        article.text.length < 450) {
      return false;
    }
    final spec = specificTerms(topic);
    if (spec.isEmpty) return true;
    final normHeader = normalize('${article.title} ${Uri.decodeFull(article.url)}');
    final normLead = normBody.length > 700 ? normBody.substring(0, 700) : normBody;
    final combinedLead = '$normHeader $normLead';
    return spec.every(combinedLead.contains);
  }

  static bool _hasExerciseContent(String text) {
    final lower = text.toLowerCase();
    return lower.contains('[questão]') ||
        lower.contains('[gabarito/resposta]') ||
        RegExp(
          r'(?:quest[aã]o|exerc[ií]cio)\s*\d',
          caseSensitive: false,
        ).hasMatch(text);
  }

  Future<String> read(Uri uri) async {
    final response = await _requests.get(
      uri,
      refresh: _refreshNetwork,
      headers: const {'User-Agent': 'LearnLoop/1.0 educational reader'},
    );
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode}: ${uri.host}');
    }
    if (response.bodyBytes.length > 5 * 1024 * 1024) {
      throw StateError('Resposta muito grande: ${uri.host}');
    }
    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (contentType.contains('charset=iso-8859-1') ||
        contentType.contains('charset=windows-1252')) {
      return response.body;
    }
    return utf8.decode(response.bodyBytes, allowMalformed: true);
  }

  Future<WebContentResult> search(
    List<String> topics, {
    String language = 'Português',
    bool refresh = false,
  }) async {
    _refreshNetwork = refresh;
    final queryKey = jsonEncode([
      'web-v4',
      language,
      topics.map(normalize).toSet().toList()..sort(),
    ]);
    final cacheWarnings = <String>[];
    var saved = <WebArticle>[];
    try {
      saved = await cache?.load(queryKey) ?? <WebArticle>[];
    } catch (_) {
      cacheWarnings.add('Não foi possível ler o conteúdo offline.');
    }
    if (!refresh && saved.isNotEmpty) {
      final validSaved = saved
          .where((a) => topics.any((t) => articleMatchesTopic(a, t)))
          .toList();
      if (validSaved.length >= 3) {
        return WebContentResult(validSaved, const [
          'Conteúdo salvo no dispositivo. Disponível offline; atualize as fontes para buscar novidades.',
        ]);
      }
    }
    final warnings = <String>[...cacheWarnings];
    final jobs = <Future<List<WebArticle>>>[];
    Future<List<WebArticle>> guarded(
      String source,
      Future<List<WebArticle>> Function() run,
    ) async {
      try {
        final articles = await run();
        if (articles.isEmpty) {
          warnings.add('$source não retornou artigos para este tema.');
        }
        return articles;
      } catch (_) {
        warnings.add('$source indisponível nesta busca.');
        return [];
      }
    }

    final queries = topics
        .map((q) => q.trim())
        .where((q) => q.isNotEmpty)
        .toSet()
        .toList();
    for (final topic in queries) {
      for (final source in publishers.entries) {
        jobs.add(
          guarded(source.key, () async {
            final key = 'topic-v4:${source.value}:${normalize(topic)}';
            var prior = <WebArticle>[];
            try {
              prior = await cache?.load(key) ?? <WebArticle>[];
            } catch (_) {
              warnings.add('Não foi possível ler o cache de ${source.key}.');
            }
            final validPrior = prior
                .where((a) => articleMatchesTopic(a, topic))
                .toList();
            if (!refresh && validPrior.isNotEmpty) return validPrior;
            final found = await _discover(topic, source.key, source.value);
            final merged = {
              for (final a in validPrior) a.url: a,
              for (final a in found)
                if (articleMatchesTopic(a, topic)) a.url: a,
            }.values.toList();
            if (merged.isNotEmpty) {
              try {
                await cache?.save(key, merged);
              } catch (_) {
                warnings.add(
                  'Falha ao salvar conteúdo de ${source.key} offline.',
                );
              }
            }
            return merged;
          }),
        );
      }
    }
    final groups = await Future.wait(jobs);
    final articles = <WebArticle>[];
    final seen = <String>{};
    // Round-robin reserves space for each publisher across all publishers.
    for (var i = 0; i < maxArticlesPerSource; i++) {
      for (final group in groups) {
        if (i < group.length && seen.add(group[i].url)) articles.add(group[i]);
      }
    }

    // If the provided sources did not return sufficient relevant articles or
    // exercises for the subcategory, automatically expand the search online.
    final exerciseCount = articles
        .where((a) => _hasExerciseContent(a.text))
        .length;
    if (articles.length < 4 || exerciseCount < 2) {
      try {
        final onlineExtra = await _discoverOnlineFallback(
          queries,
          language: language,
          seenUrls: seen,
          needExercises: exerciseCount < 2,
        );
        for (final extra in onlineExtra) {
          if (seen.add(extra.url)) {
            articles.add(extra);
          }
        }
      } catch (_) {
        /* Online fallback is best-effort and never breaks existing results. */
      }
    }

    // A failed refresh never deletes a previously downloaded valid article.
    for (final article in saved) {
      if (topics.any((t) => articleMatchesTopic(article, t)) &&
          seen.add(article.url)) {
        articles.add(article);
      }
    }
    if (articles.isNotEmpty) {
      try {
        await cache?.save(queryKey, articles);
      } catch (_) {
        warnings.add(
          'Não foi possível salvar as novas fontes para uso offline. Tente novamente.',
        );
      }
    }
    return WebContentResult(articles, warnings.toSet().toList());
  }

  /// Expands the search beyond the fixed publishers when they have insufficient
  /// content for the chosen subcategory (using Wikipedia API + open web search).
  Future<List<WebArticle>> _discoverOnlineFallback(
    List<String> queries, {
    required String language,
    required Set<String> seenUrls,
    required bool needExercises,
  }) async {
    if (queries.isEmpty) return const [];
    final results = <WebArticle>[];
    final primaryTopic = queries.first;

    // 1. Search Wikipedia API for reliable encyclopedic summaries on the exact subcategory.
    final langCode = languageCodes[language] ?? 'pt';
    final wikiHosts = {
      'pt.wikipedia.org',
      if (langCode != 'pt') '$langCode.wikipedia.org',
    };
    for (final wikiHost in wikiHosts) {
      for (final q in queries.take(3)) {
        if (results.length >= 6) break;
        try {
          final wikiArticles = await _fetchWikipediaArticles(
            q,
            host: wikiHost,
            seenUrls: seenUrls,
          );
          results.addAll(wikiArticles);
        } catch (_) {}
      }
    }

    // 2. Open web search via Bing RSS for educational pages and resolved exercises.
    final openQueries = <String>[
      if (needExercises) '$primaryTopic exercicios resolvidos gabarito',
      if (needExercises && queries.length > 1)
        '${queries[1]} exercicios resolvidos',
      '$primaryTopic resumo conceitos exemplos',
      for (final q in queries.skip(1).take(2)) q,
    ];
    final candidateUrls = <({Uri uri, String topic})>[];
    for (final q in openQueries) {
      if (candidateUrls.length >= 10) break;
      try {
        final rssUri = Uri.https('www.bing.com', '/search', {
          'q': q,
          'format': 'rss',
        });
        final feed = XmlDocument.parse(await read(rssUri));
        for (final item in feed.findAllElements('item')) {
          final linkText = item.getElement('link')?.innerText.trim() ?? '';
          final uri = Uri.tryParse(linkText);
          if (uri == null || !_allowedOpenWeb(uri)) continue;
          final cleanUri = uri.replace(fragment: '');
          if (seenUrls.contains(cleanUri.toString()) ||
              candidateUrls.any((c) => c.uri == cleanUri)) {
            continue;
          }
          final label =
              '${item.getElement('title')?.innerText ?? ''} ${uri.path}';
          if (labelMatchesTopic(label, q) ||
              labelMatchesTopic(label, primaryTopic)) {
            candidateUrls.add((uri: cleanUri, topic: primaryTopic));
          }
        }
      } catch (_) {}
    }

    for (var offset = 0; offset < candidateUrls.length && results.length < 10; offset += 3) {
      final batch = await Future.wait(
        candidateUrls.skip(offset).take(3).map((cand) async {
          try {
            final htmlBody = await read(cand.uri);
            final pubName =
                publisherNameForHost(cand.uri.host) ??
                cand.uri.host.replaceFirst('www.', '');
            final article = parsePublisherArticle(
              htmlBody,
              cand.uri,
              source: pubName,
            );
            if (article != null &&
                (articleMatchesTopic(article, cand.topic) ||
                    queries.any((q) => articleMatchesTopic(article, q)))) {
              return article;
            }
          } catch (_) {}
          return null;
        }),
      );
      results.addAll(batch.whereType<WebArticle>());
    }

    return results;
  }

  Future<List<WebArticle>> _fetchWikipediaArticles(
    String topic, {
    required String host,
    required Set<String> seenUrls,
  }) async {
    final searchUri = Uri.https(host, '/w/api.php', {
      'action': 'query',
      'list': 'search',
      'srsearch': topic,
      'srlimit': '4',
      'utf8': '1',
      'format': 'json',
    });
    final searchJson = jsonDecode(await read(searchUri)) as Map<String, dynamic>;
    final searchResults =
        (searchJson['query'] as Map<String, dynamic>?)?['search'] as List?;
    if (searchResults == null || searchResults.isEmpty) return const [];

    final matchingPageIds = <String>[];
    for (final item in searchResults) {
      final map = item as Map<String, dynamic>;
      final title = (map['title'] as String?) ?? '';
      final snippet = (map['snippet'] as String?) ?? '';
      if (labelMatchesTopic('$title $snippet', topic)) {
        final pageId = map['pageid']?.toString();
        if (pageId != null) matchingPageIds.add(pageId);
      }
    }
    if (matchingPageIds.isEmpty) return const [];

    final extractUri = Uri.https(host, '/w/api.php', {
      'action': 'query',
      'prop': 'extracts',
      'explaintext': '1',
      'pageids': matchingPageIds.join('|'),
      'utf8': '1',
      'format': 'json',
    });
    final extractJson =
        jsonDecode(await read(extractUri)) as Map<String, dynamic>;
    final pages =
        (extractJson['query'] as Map<String, dynamic>?)?['pages']
            as Map<String, dynamic>?;
    if (pages == null) return const [];

    final articles = <WebArticle>[];
    for (final entry in pages.values) {
      final page = entry as Map<String, dynamic>;
      final title = (page['title'] as String?)?.trim() ?? '';
      final extract = (page['extract'] as String?)?.trim() ?? '';
      if (title.isEmpty || extract.length < 220) continue;
      final url =
          'https://$host/wiki/${Uri.encodeComponent(title.replaceAll(' ', '_'))}';
      if (seenUrls.contains(url)) continue;
      final article = WebArticle(
        title: title,
        text: extract,
        url: url,
        source: 'Wikipédia',
      );
      if (articleMatchesTopic(article, topic)) {
        articles.add(article);
      }
    }
    return articles;
  }

  static String? publisherNameForHost(String host) {
    final clean = host.replaceFirst('www.', '');
    for (final entry in publishers.entries) {
      final pubHost = entry.value.replaceFirst('www.', '');
      if (clean == pubHost || clean.endsWith('.$pubHost')) {
        return entry.key;
      }
    }
    return null;
  }

  static bool _allowedOpenWeb(Uri uri) {
    if (uri.scheme != 'https' || uri.path == '/' || uri.path.isEmpty) {
      return false;
    }
    final cleanHost = uri.host.toLowerCase().replaceFirst('www.', '');
    for (final blocked in _blockedOpenWebDomains) {
      if (cleanHost == blocked || cleanHost.endsWith('.$blocked')) {
        return false;
      }
    }
    if (_blockedExtRegex.hasMatch(uri.path)) return false;
    if (_blockedPathRegex.hasMatch(uri.path)) return false;
    return true;
  }

  static const publishers = {
    'Toda Matéria': 'www.todamateria.com.br',
    'Estuda.com': 'estuda.com',
    'Unesp Aberta': 'unespaberta.ead.unesp.br',
    'Kultivi': 'kultivi.com',
    'MIT OpenCourseWare': 'ocw.mit.edu',
    'Brasil Escola': 'brasilescola.uol.com.br',
    'Mundo Educação': 'mundoeducacao.uol.com.br',
    'Só Matemática': 'www.somatematica.com.br',
    'InfoEscola': 'www.infoescola.com',
    'Cursa': 'cursa.app',
    'Coursera': 'www.coursera.org',
    'Udemy': 'www.udemy.com',
  };

  Future<List<WebArticle>> _discover(
    String topic,
    String source,
    String host,
  ) async {
    final collected = <WebArticle>[];
    if (source == 'Toda Matéria' || source == 'Brasil Escola') {
      try {
        final direct = await _publisher(
          topic,
          brasil: source == 'Brasil Escola',
        );
        collected.addAll(
          direct.where((a) => articleMatchesTopic(a, topic)),
        );
      } catch (_) {
        /* Try indexed public articles if site search fails. */
      }
    }
    if (collected.length >= maxArticlesPerSource) return collected;
    // Search only discovers URLs. Content and credits come from the publisher.
    final urls = <Uri>{};
    for (final offset in [1, 11]) {
      if (urls.length + collected.length >= maxArticlesPerSource) break;
      try {
        final search = Uri.https('www.bing.com', '/search', {
          'q': 'site:$host $topic',
          'format': 'rss',
          'first': '$offset',
        });
        final feed = XmlDocument.parse(await read(search));
        for (final item in feed.findAllElements('item')) {
          final uri = Uri.tryParse(item.getElement('link')?.innerText ?? '');
          final label =
              '${item.getElement('title')?.innerText ?? ''} ${uri?.path ?? ''}';
          if (uri != null &&
              _allowed(uri, host) &&
              labelMatchesTopic(label, topic)) {
            urls.add(uri.replace(fragment: ''));
          }
        }
      } catch (_) {
        /* Other discovery paths and downloaded content survive. */
      }
    }
    // Native searches complement the external index, including less indexed pages.
    final nativeSearch = switch (source) {
      'InfoEscola' ||
      'Kultivi' ||
      'Estuda.com' => Uri.https(host, '/', {'s': topic}),
      'Mundo Educação' => Uri.https(host, '/busca', {'q': topic}),
      'Só Matemática' => Uri.https(host, '/busca.php', {'q': topic}),
      _ => null,
    };
    if (nativeSearch != null &&
        urls.length + collected.length < maxArticlesPerSource) {
      try {
        final doc = html.parse(await read(nativeSearch));
        for (final link in doc.querySelectorAll('a[href]')) {
          final uri = nativeSearch.resolve(link.attributes['href']!);
          if (_allowed(uri, host) &&
              !uri.hasQuery &&
              labelMatchesTopic('${link.text} ${uri.path}', topic)) {
            urls.add(uri.replace(fragment: ''));
          }
        }
      } catch (_) {
        /* The public search index may still provide articles. */
      }
    }
    final pending = urls
        .where((u) => !collected.any((a) => a.url == u.toString()))
        .take(maxArticlesPerSource - collected.length)
        .toList();
    // Bound requests per publisher instead of starting every download at once.
    for (var offset = 0; offset < pending.length; offset += 3) {
      final results = await Future.wait(
        pending.skip(offset).take(3).map((uri) async {
          try {
            if (!_refreshNetwork) {
              try {
                final savedPage =
                    await cache?.load('url:$uri') ?? <WebArticle>[];
                if (savedPage.isNotEmpty) {
                  final first = savedPage.first;
                  return articleMatchesTopic(first, topic) ? first : null;
                }
              } catch (_) {
                /* A missing snapshot does not block the source. */
              }
            }
            final article = parsePublisherArticle(
              await read(uri),
              uri,
              source: source,
            );
            if (article != null && articleMatchesTopic(article, topic)) {
              // Persist each successful page before continuing the rest of the search.
              try {
                await cache?.save('url:${article.url}', [article]);
              } catch (_) {
                /* Search snapshot retries persistence. */
              }
              return article;
            }
            return null;
          } catch (_) {
            return null;
          }
        }),
      );
      collected.addAll(results.whereType<WebArticle>());
    }
    return collected;
  }

  static bool _allowed(Uri uri, String host) {
    if (uri.scheme != 'https' || uri.path == '/' || uri.path.isEmpty) {
      return false;
    }
    final cleanHost = host.replaceFirst('www.', '');
    final uriHost = uri.host.replaceFirst('www.', '');
    final hostMatches = uriHost == cleanHost || uriHost.endsWith('.$cleanHost');
    if (!hostMatches) return false;
    if (_blockedExtRegex.hasMatch(uri.path)) {
      return false;
    }
    if (_blockedPathRegex.hasMatch(uri.path)) {
      return false;
    }
    return true;
  }

  static WebArticle? parsePublisherArticle(
    String body,
    Uri uri, {
    required String source,
  }) {
    final document = html.parse(body);
    final selectors = switch (source) {
      'Mundo Educação' || 'Brasil Escola' => [
        '.texto-conteudo',
        '.ler-texto',
        '[itemprop="articleBody"]',
        'article',
      ],
      'Só Matemática' => [
        '#conteudo',
        '.conteudo',
        '#content',
        'article',
        'main',
      ],
      'InfoEscola' => [
        '.article-content',
        '.entry-content',
        '#content article',
        'article',
      ],
      'MIT OpenCourseWare' => [
        '#course-content-section',
        '.course-description',
        'main',
      ],
      _ => [
        '#article',
        '.entry-content',
        '.post-content',
        '.article-content',
        '.texto-conteudo',
        '[itemprop="articleBody"]',
        'article',
        'main',
        '#content',
        '.content',
      ],
    };
    final root = selectors
        .map(document.querySelector)
        .whereType<Element>()
        .firstOrNull;
    if (root == null) return null;

    // Remove botões/links de interface como "Ver Resposta", "Ocultar Resposta", "Publicidade"
    for (final el in root.querySelectorAll(
      'a, span, div, p, strong, label, summary',
    )) {
      final t = el.text.replaceAll(_whitespaceRegex, ' ').trim().toLowerCase();
      if (const {
        'ver resposta',
        'mostrar resposta',
        'ocultar resposta',
        'esconder resposta',
        'confira a resposta',
        'ver gabarito',
        'publicidade',
        'continua após a publicidade',
      }.contains(t)) {
        el.remove();
      }
    }

    // Preserva e demarca blocos de gabarito/resolução sem destruir as quebras de linha internas
    for (final ans in root.querySelectorAll(
      '.exercise__answer, .resposta-exercicio, .box-resposta, .accordion-content, .gabarito, .resolucao, .resolution, [class*="resposta"], [class*="gabarito"]',
    )) {
      final text = ans.text.trim();
      if (text.isNotEmpty && !text.contains('[Gabarito/Resposta]')) {
        ans.nodes.insert(0, Text('\n[Gabarito/Resposta]:\n'));
      }
    }

    // Identifica e marca blocos de exercícios para que sejam extraídos fielmente
    for (final ex in root.querySelectorAll(
      '.exercise, .bloco-exercicios, .exercicio-conteudo, [class*="exercicio-item"], .question',
    )) {
      final heading = ex.querySelector(
        'h3, h4, strong, .enunciado, .exercise__question',
      );
      if (heading != null &&
          !heading.text.toLowerCase().startsWith('exercício') &&
          !heading.text.toLowerCase().startsWith('questão')) {
        heading.text = '\nExercício: ${heading.text}\n';
      }
    }

    for (final mathScript in root.querySelectorAll(
      'script[type^="math/tex"]',
    )) {
      mathScript.replaceWith(Text(' ${mathScript.text} '));
    }
    root
        .querySelectorAll(
          'script, style, nav, aside, form, button, footer, header, noscript, iframe, '
          '.advertisement, .ads, .ad-unit, [class*="ad-"], [id*="ad-"], [class*="anuncio"], [id*="anuncio"], '
          '.pub_insert_content, .pub_insert_content_titulo, [class*="banner"], '
          '.author-article, .byline, [class*="autor-box"], [class*="author-box"], '
          '.toolstrip, .related-posts, [class*="relacionad"], [class*="veja-tambem"], [class*="leia-tambem"], '
          '.social-share, .share, [class*="share"], [class*="social"], [class*="compartilh"], '
          '.comments, #comments, [class*="comentario"], '
          '.navigation, .breadcrumb, .breadcrumbs, [class*="menu"], [class*="sidebar"], [class*="widget"], '
          '[class*="cookie"], [id*="cookie"], [class*="modal"], [class*="popup"], [class*="consent"], '
          '[class*="newsletter"], [class*="inscreva"], [class*="assine"]',
        )
        .forEach((e) => e.remove());
    // MathML text repeats hidden accessibility layers. Keep a single TeX or alt representation.
    for (final formula in root.querySelectorAll(
      'math, .katex, .mwe-math-element',
    )) {
      final value =
          formula.querySelector('annotation')?.text ??
          formula.querySelector('img')?.attributes['alt'] ??
          formula.attributes['alttext'];
      formula.replaceWith(
        Text(value == null ? '[Fórmula disponível na fonte]' : ' $value '),
      );
    }
    for (final image in root.querySelectorAll('img[alt]')) {
      image.replaceWith(Text(' ${image.attributes['alt']} '));
    }
    // Walk the body once: legacy pages also use div/br instead of paragraphs.
    final blocks = <String>[];
    final buffer = StringBuffer();
    void flush() {
      var value = buffer
          .toString()
          .replaceAll(_whitespaceRegex, ' ')
          .replaceAllMapped(RegExp(r'\s+([,.;:!?])'), (m) => m.group(1)!)
          .trim();
      buffer.clear();
      if (value.isNotEmpty &&
          !_crossLinkPrefixRegex.hasMatch(value) &&
          !_noiseLineRegex.hasMatch(value)) {
        blocks.add(value);
      }
    }

    void visit(Node node) {
      if (node is Text) {
        buffer.write(node.text);
        return;
      }
      if (node is! Element) return;
      if (node.localName == 'br') {
        flush();
        return;
      }
      if (node.localName == 'tr') {
        flush();
        blocks.add(
          node.children
              .map((cell) => cell.text.replaceAll(_whitespaceRegex, ' ').trim())
              .join(' | '),
        );
        return;
      }
      const blockTags = {
        'p',
        'div',
        'section',
        'article',
        'main',
        'h1',
        'h2',
        'h3',
        'h4',
        'h5',
        'li',
        'ul',
        'ol',
        'pre',
        'table',
        'figcaption',
        'blockquote',
      };
      final block = blockTags.contains(node.localName);
      if (block) flush();
      for (final child in node.nodes) {
        visit(child);
      }
      if (block) flush();
    }

    visit(root);
    flush();
    final text = blocks.join('\n\n');
    if (text.length < 180) return null;
    final author = document
        .querySelector('meta[name="author"]')
        ?.attributes['content'];
    final rawTitle =
        document.querySelector('h1')?.text.trim() ??
        document.querySelector('title')?.text.split(RegExp(r'\s+[-|–]\s+')).first.trim() ??
        uri.path;
    return WebArticle(
      title: rawTitle,
      text: text,
      url: uri.toString(),
      source: author == null || author.isEmpty ? source : '$source · $author',
    );
  }

  Future<List<WebArticle>> _publisher(
    String topic, {
    required bool brasil,
  }) async {
    final host = brasil ? 'brasilescola.uol.com.br' : 'www.todamateria.com.br';
    final search = Uri.https(host, brasil ? '/busca' : '/', {
      brasil ? 'q' : 's': normalize(topic),
    });
    final document = html.parse(await read(search));
    final links = document.querySelectorAll(
      brasil ? '.busca-item a[href]' : 'a.sr-hit[href]',
    );
    final candidates = <({Uri uri, int score})>[];
    final queryTerms = coreTerms(topic);
    final specTerms = specificTerms(topic);
    for (final link in links) {
      final uri = search.resolve(link.attributes['href']!);
      if (uri.scheme != 'https' ||
          uri.host != host ||
          uri.hasQuery ||
          uri.fragment.isNotEmpty) {
        continue;
      }
      final label = normalize(
        '${link.attributes['title'] ?? link.text} ${uri.path}',
      );
      if (!labelMatchesTopic(label, topic)) continue;
      final matches = queryTerms.where((term) => label.contains(term)).length;
      final specMatches = specTerms.where((term) => label.contains(term)).length;
      final title = normalize(link.attributes['title'] ?? link.text);
      final score =
          specMatches * 20 +
          matches * 10 +
          (title == normalize(topic) ? 100 : 0) -
          title.length ~/ 20;
      if (matches > 0 &&
          specMatches > 0 &&
          !candidates.any((c) => c.uri == uri)) {
        candidates.add((uri: uri, score: score));
      }
    }
    candidates.sort((a, b) => b.score.compareTo(a.score));
    final results = await Future.wait(
      candidates.take(maxArticlesPerSource).map((candidate) async {
        try {
          final parsed = parseArticle(
            await read(candidate.uri),
            candidate.uri,
            brasil: brasil,
          );
          if (parsed != null && articleMatchesTopic(parsed, topic)) {
            return parsed;
          }
          return null;
        } catch (_) {
          return null;
        }
      }),
    );
    final articles = results.whereType<WebArticle>().toList();
    if (candidates.isNotEmpty && articles.isEmpty) {
      throw StateError('Artigos indisponíveis');
    }
    return articles;
  }

  static WebArticle? parseArticle(
    String body,
    Uri uri, {
    required bool brasil,
  }) {
    return parsePublisherArticle(
      body,
      uri,
      source: brasil ? 'Brasil Escola' : 'Toda Matéria',
    );
  }
}
