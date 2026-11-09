import 'dart:convert';
import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import '../models/podcast_episode.dart';
import '../models/study_plan.dart';
import 'web_content_service.dart';

class PodcastSearchResult {
  const PodcastSearchResult(this.episodes, this.warnings);
  final List<PodcastEpisode> episodes;
  final List<String> warnings;
}

class PodcastService {
  PodcastService({http.Client? client})
    : _web = WebContentService(client: client);
  final WebContentService _web;
  static const _countries = {
    'pt': 'BR',
    'en': 'US',
    'es': 'ES',
    'fr': 'FR',
    'de': 'DE',
    'it': 'IT',
    'ja': 'JP',
    'zh': 'CN',
    'ko': 'KR',
    'ru': 'RU',
    'ar': 'SA',
    'hi': 'IN',
    'el': 'GR',
    'nl': 'NL',
    'sv': 'SE',
    'tr': 'TR',
    'la': 'US',
  };
  static const _languageQueries = {
    'pt': 'português aprender',
    'en': 'English learning',
    'es': 'español aprender',
    'fr': 'français apprendre',
    'de': 'Deutsch lernen',
    'it': 'italiano imparare',
    'ja': '日本語',
    'zh': '中文',
    'ko': '한국어',
    'ru': 'русский язык',
    'ar': 'العربية',
    'hi': 'हिन्दी',
    'el': 'ελληνικά',
    'nl': 'Nederlands leren',
    'sv': 'svenska',
    'tr': 'Türkçe',
    'la': 'lingua latina',
  };

  static final _ipv4Regex = RegExp(r'^\d+(\.\d+){3}$');

  static bool isPublicHttps(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.contains('.') &&
        uri.userInfo.isEmpty &&
        !uri.host.endsWith('.local') &&
        !_ipv4Regex.hasMatch(uri.host) &&
        uri.host != 'localhost';
  }

  Future<PodcastSearchResult> search(
    String topic, {
    String? language,
    StudyPlan? plan,
  }) async {
    final forLanguage = plan?.categoryId == 'languages';
    if (!forLanguage) {
      return const PodcastSearchResult([], []);
    }
    final code =
        WebContentService.languageCodes[forLanguage
            ? plan!.subcategory
            : (language ?? 'Português')];
    if (code == null)
      return const PodcastSearchResult([], [
        'Não há busca de áudio para este idioma.',
      ]);
    final focus = plan?.focus.trim() ?? '';
    final query = forLanguage
        ? '${_languageQueries[code]!} $focus'.trim()
        : topic.trim();
    if (query.isEmpty) return const PodcastSearchResult([], []);
    final warnings = <String>[];
    try {
      final feeds = <String, Map<String, dynamic>>{};
      final lookedUp = <String>{};
      // Episode search can find a specific subject inside a more general show.
      final entities = forLanguage
          ? ['podcast']
          : ['podcastEpisode', 'podcast'];
      for (final entity in entities) {
        try {
          final data =
              jsonDecode(
                    await _web.read(
                      Uri.https('itunes.apple.com', '/search', {
                        'term': query,
                        'media': 'podcast',
                        'entity': entity,
                        'country': _countries[code] ?? 'US',
                        'limit': '8',
                        'explicit': 'No',
                      }),
                    ),
                  )
                  as Map<String, dynamic>;
          for (final raw in data['results'] as List? ?? []) {
            final row = Map<String, dynamic>.from(raw as Map);
            var feed = row['feedUrl'] as String?;
            if (feed == null &&
                row['collectionId'] != null &&
                feeds.length < 4 &&
                lookedUp.add('${row['collectionId']}')) {
              final lookup =
                  jsonDecode(
                        await _web.read(
                          Uri.https('itunes.apple.com', '/lookup', {
                            'id': '${row['collectionId']}',
                            'entity': 'podcast',
                          }),
                        ),
                      )
                      as Map<String, dynamic>;
              final found = (lookup['results'] as List? ?? [])
                  .whereType<Map>()
                  .firstOrNull;
              feed = found?['feedUrl'] as String?;
            }
            if (feed != null && isPublicHttps(feed))
              feeds.putIfAbsent(feed, () => row);
            if (feeds.length >= 4) break;
          }
        } catch (_) {
          warnings.add('Uma consulta ao catálogo de podcasts falhou.');
        }
        if (feeds.length >= 4) break;
      }
      final groups = await Future.wait(
        feeds.entries.take(4).map((entry) async {
          try {
            return parseFeed(
              await _web.read(Uri.parse(entry.key)),
              feedUrl: entry.key,
              expectedLanguage: code,
              topic: forLanguage ? (focus.isEmpty ? null : focus) : topic,
              sourceUrl:
                  entry.value['collectionViewUrl'] as String? ??
                  entry.value['trackViewUrl'] as String?,
            );
          } catch (_) {
            warnings.add('Um feed de podcast ficou indisponível.');
            return <PodcastEpisode>[];
          }
        }),
      );
      final episodes = <PodcastEpisode>[];
      final seen = <String>{};
      for (var i = 0; i < 3; i++) {
        for (final group in groups) {
          if (i < group.length && seen.add(group[i].audioUrl))
            episodes.add(group[i]);
        }
      }
      return PodcastSearchResult(
        episodes.take(8).toList(),
        warnings.toSet().toList(),
      );
    } catch (_) {
      return const PodcastSearchResult([], [
        'Não foi possível consultar podcasts agora.',
      ]);
    }
  }

  static List<PodcastEpisode> parseFeed(
    String body, {
    required String feedUrl,
    required String expectedLanguage,
    String? topic,
    String? sourceUrl,
  }) {
    final document = XmlDocument.parse(body);
    final channel = document.findAllElements('channel').firstOrNull;
    if (channel == null) return [];
    String text(XmlElement root, String name) =>
        root.findElements(name).firstOrNull?.innerText.trim() ?? '';
    final language = text(
      channel,
      'language',
    ).toLowerCase().replaceAll('_', '-');
    // Country and search keywords are insufficient evidence of spoken language.
    if (language.split('-').first != expectedLanguage) return [];
    final show = text(channel, 'title');
    final result = <PodcastEpisode>[];
    for (final item in channel.findElements('item')) {
      final title = html.parseFragment(text(item, 'title')).text ?? '';
      final description =
          html
              .parseFragment(text(item, 'description'))
              .text
              ?.replaceAll(RegExp(r'\s+'), ' ')
              .trim() ??
          '';
      if (topic != null) {
        final terms = WebContentService.terms(topic);
        final searchable = WebContentService.normalize('$title $description');
        if (terms.isNotEmpty && !terms.any(searchable.contains)) continue;
      }
      final enclosure = item
          .findElements('enclosure')
          .where((e) => (e.getAttribute('type') ?? '').startsWith('audio/'))
          .firstOrNull;
      final audio = enclosure?.getAttribute('url');
      if (title.isEmpty || audio == null || !isPublicHttps(audio)) continue;
      final link = text(item, 'link');
      final page = isPublicHttps(link) ? link : (sourceUrl ?? feedUrl);
      result.add(
        PodcastEpisode(
          title: title,
          show: show,
          audioUrl: audio,
          sourceUrl: isPublicHttps(page) ? page : feedUrl,
          feedUrl: feedUrl,
          language: language,
          description: description.length > 600
              ? '${description.substring(0, 600)}…'
              : description,
          createdAt: DateTime.now(),
        ),
      );
      if (result.length >= 3) break;
    }
    return result;
  }
}
