import 'local_ai_service.dart';
import 'request_service.dart';
import 'preferences_article_cache.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/exercise.dart';
import '../models/flashcard.dart';
import '../models/summary.dart';
import '../models/video.dart';
import '../models/study_plan.dart';
import 'study_material.dart';
export 'study_material.dart';
import 'study_material_builder.dart';
import 'web_content_service.dart';

enum YouTubeDuration {
  any('Qualquer duração'),
  short('Menos de 4 min'),
  medium('De 4 a 20 min'),
  long('Mais de 20 min');

  const YouTubeDuration(this.label);
  final String label;
}

class ContentApiService {
  final http.Client? client;
  ContentApiService({this.client})
    : _requests = client == null
          ? RequestService.shared
          : RequestService(client: client);
  final RequestService _requests;

  Future<StudyMaterial> fetchStudyMaterial(
    String topic, {
    String? language,
    StudyPlan? plan,
    bool refreshSources = false,
  }) async {
    final topics = plan?.searchTopics ?? [topic];
    final web =
        await WebContentService(
          requests: _requests,
          cache: PreferencesArticleCache(),
        ).search(
          topics,
          refresh: refreshSources,
          language: language ?? 'Português',
        );
    if (web.articles.isEmpty && web.warnings.isNotEmpty) {
      throw StateError(
        'Não foi encontrado conteúdo nas fontes consultadas. Confira a conexão ou tente um tema mais específico.',
      );
    }
    final targetArticles = web.articles
        .where((a) => plan == null || StudyMaterialBuilder.matchesPlan(a, plan))
        .toList();

    final exercises = <Exercise>[];
    final cards = <Flashcard>[];
    final summaries = <Summary>[];
    final warnings = <String>{...web.warnings};
    final usedSources = <String>{};

    final ai = LocalAiService.instance;
    await ai.initialize();
    final isAiActive = ai.installed && ai.enabled;

    if (isAiActive && targetArticles.isNotEmpty) {
      final aiVersion = ai.operationVersion;
      var remodeledCount = 0;
      // Otimização: processa com o Gemma 4 os 2 artigos mais relevantes para manter o app rápido e sem sobrecarregar a memória
      final articlesToRemodel = targetArticles.take(2).toList();
      for (final article in articlesToRemodel) {
        if (aiVersion != ai.operationVersion) {
          warnings.add(
            'Interpretação e remodelagem local interrompidas. Conteúdos originais disponíveis.',
          );
          break;
        }
        try {
          final remodeled = await ai.interpretAndRemodel(
            article.text,
            title: article.title,
            plan: plan,
            sourceUrl: article.url,
            sourceName: article.source,
          );
          if (remodeled.summaries.isNotEmpty) {
            summaries.addAll(remodeled.summaries);
            exercises.addAll(remodeled.exercises);
            cards.addAll(remodeled.flashcards);
            warnings.addAll(remodeled.warnings);
            usedSources.add(article.source);
            remodeledCount++;
          }
        } catch (_) {
          warnings.add(
            'A interpretação e remodelagem de ${article.title} pelo Gemma 4 não pôde ser concluída.',
          );
        }
      }

      // Extrai exercícios reais de todos os artigos encontrados via parsing nativo instantâneo
      final existingNorms = exercises
          .map((e) => WebContentService.normalize(e.question))
          .toSet();
      for (final article in targetArticles) {
        final siteParsed = StudyMaterialBuilder.fromText(
          article.text,
          article.title,
          plan: plan,
        );
        for (final ex in siteParsed.exercises) {
          final norm = WebContentService.normalize(ex.question);
          if (!existingNorms.any(
            (existing) => existing.contains(norm) || norm.contains(existing),
          )) {
            exercises.add(ex);
            existingNorms.add(norm);
          }
        }
      }

      // Se houver exercícios sem gabarito oficial na fonte, a IA formula a resposta e a explicação técnica
      // Limita o lote automático (as demais questões usam o botão "Resolver com IA")
      var autoSolved = 0;
      for (var i = 0; i < exercises.length && autoSolved < 6; i++) {
        final ex = exercises[i];
        if (!ex.hasAnswer && ex.options.length >= 2) {
          autoSolved++;
          try {
            final solution = await ai.solveExercise(
              question: ex.question,
              options: ex.options,
              subcategory: plan?.subcategory,
              categoryId: plan?.categoryId,
              studyGoal: plan?.description,
            );
            exercises[i] = Exercise(
              id: ex.id,
              difficulty: ex.difficulty,
              question: ex.question,
              options: ex.options,
              correctIndex: solution.correctIndex,
              explanation: solution.explanation,
              createdAt: ex.createdAt,
              sourceUrl: ex.sourceUrl,
              categoryId: ex.categoryId,
              subcategory: ex.subcategory,
            );
          } catch (_) {}
        }
      }

      if (remodeledCount > 0) {
        warnings.add(
          'Conteúdo extraído dos sites interpretado e remodelado com sucesso pelo Gemma 4 E2B.',
        );
      }
    }

    if (summaries.isEmpty || exercises.isEmpty || cards.isEmpty) {
      final fallback = StudyMaterialBuilder.build(
        web,
        topic: topic,
        plan: plan,
      );
      if (summaries.isEmpty) summaries.addAll(fallback.summaries);
      if (exercises.isEmpty) exercises.addAll(fallback.exercises);
      if (cards.isEmpty) cards.addAll(fallback.flashcards);
      usedSources.addAll(fallback.sources);
      if (!isAiActive) {
        warnings.add(
          'Gemma 4 E2B inativo: exibindo textos originais dos sites. Ative o Gemma 4 em Configurações para interpretação e remodelagem pedagógica do conteúdo.',
        );
      }
    }

    return StudyMaterial(
      exercises: exercises,
      flashcards: cards,
      summaries: summaries,
      sources: usedSources.isNotEmpty
          ? usedSources.toList()
          : web.articles.map((a) => a.source).toSet().toList(),
      warnings: warnings.toSet().toList(),
    );
  }

  /// Returns null if the public service is unavailable.
  Future<List<Video>?> searchYouTubeVideos(
    String query, {
    String? language,
    YouTubeDuration duration = YouTubeDuration.any,
    bool subtitles = false,
  }) async {
    final term = query.trim();
    if (term.isEmpty) return [];

    // Use a separate client path to keep searches out of the shared cache.
    final httpClient = client ?? http.Client();
    final languageCode = WebContentService.languageCodes[language];
    final videoId = RegExp(r'^[a-zA-Z0-9_-]{11}$');
    try {
      final uri = Uri.https('yt.chocolatemoo53.com', '/api/v1/search', {
        'q': term,
        'type': 'video',
        if (duration != YouTubeDuration.any) 'duration': duration.name,
        if (subtitles) 'features': 'subtitles',
      });
      final response = await httpClient
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Cache-Control': 'no-store',
              if (languageCode != null) 'Accept-Language': languageCode,
            },
          )
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;
      final items = json.decode(utf8.decode(response.bodyBytes));
      if (items is! List) return null;

      final seen = <String>{};
      final now = DateTime.now();
      return items
          .whereType<Map>()
          .where((item) {
            final id = item['videoId'];
            return item['type'] == 'video' &&
                item['liveNow'] != true &&
                id is String &&
                videoId.hasMatch(id) &&
                seen.add(id);
          })
          .take(10)
          .map((item) {
            final title = item['title'];
            return Video(
              title: title is String && title.trim().isNotEmpty
                  ? title.trim()
                  : 'Vídeo',
              createdAt: now,
              url: 'https://www.youtube.com/watch?v=${item['videoId']}',
            );
          })
          .toList();
    } on Exception {
      return null;
    } finally {
      if (client == null) httpClient.close();
    }
  }
}
