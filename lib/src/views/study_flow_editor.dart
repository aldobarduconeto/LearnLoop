import 'widgets/local_ai_activity.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers.dart';
import '../models/study_flow.dart';
import '../models/category.dart';
import '../models/video.dart';
import '../models/podcast_episode.dart';
import '../services/podcast_service.dart';
import '../services/learning_progress.dart';
import '../models/exercise.dart';
import '../models/flashcard.dart';
import '../models/study_plan.dart';
import '../models/summary.dart' as content;
import '../services/content_api_service.dart';
import '../services/local_ai_service.dart';
import '../services/app_preferences.dart';
import '../services/category_catalog_service.dart';
import '../services/language_study_generator.dart';
import 'direito_desenhado.dart';
import 'widgets/custom_topic_dialog.dart';

class StudyFlowEditor extends ConsumerStatefulWidget {
  final StudyFlow? studyFlow;

  const StudyFlowEditor({super.key, this.studyFlow});

  @override
  ConsumerState<StudyFlowEditor> createState() => _StudyFlowEditorState();
}

class _StudyFlowEditorState extends ConsumerState<StudyFlowEditor> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _topicController = TextEditingController();

  ContentApiService get _apiService => ref.read(contentApiProvider);

  List<Category> _categories = Category.allCategories;
  bool _catalogLoading = true;
  Category? _selectedCategory;

  Future<void> _loadCatalog() async {
    try {
      final categories = await ref.read(categoryCatalogProvider.future);
      if (!mounted) return;
      setState(() {
        _categories = categories;
        final id = _selectedCategory?.id ?? widget.studyFlow?.categoryId;
        _selectedCategory = categories.where((c) => c.id == id).firstOrNull;
      });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível carregar temas personalizados: $e'),
          ),
        );
    } finally {
      if (mounted) setState(() => _catalogLoading = false);
    }
  }

  Future<void> _showCatalogSearch() async {
    final selection = await showDialog<({String? categoryId, String topic})>(
      context: context,
      builder: (_) => CatalogSearchDialog(categories: _categories),
    );
    if (selection == null || !mounted) return;
    if (selection.categoryId == null) {
      await _addCustom(
        newCategory: _selectedCategory == null,
        initialTopic: selection.topic,
      );
      return;
    }
    setState(() {
      _selectedCategory = _categories.firstWhere(
        (c) => c.id == selection.categoryId,
      );
      _selectedSubcategory = selection.topic;
      _selectedLevel = null;
      _topicController.clear();
      _resetMaterial();
    });
  }

  Future<void> _addCustom({
    required bool newCategory,
    String initialTopic = '',
  }) async {
    final current = _selectedCategory;
    if (!newCategory && current == null) return;
    final added = await showDialog<({String category, String topic})>(
      context: context,
      builder: (_) => CustomTopicDialog(
        categoryName: newCategory ? null : current!.name,
        initialTopic: initialTopic,
      ),
    );
    if (added == null || !mounted) return;
    setState(() => _catalogLoading = true);
    var generate = false;
    try {
      final service = CategoryCatalogService();
      final category = newCategory
          ? await service.addCategory(added.category, added.topic)
          : await service.addTopic(current!.id, added.topic);
      ref.invalidate(categoryCatalogProvider);
      final categories = await ref.read(categoryCatalogProvider.future);
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _selectedCategory = categories.firstWhere((c) => c.id == category.id);
        _selectedSubcategory = category.subcategories.firstWhere(
          (s) =>
              CategoryCatalogService.normalize(s) ==
              CategoryCatalogService.normalize(added.topic),
        );
        _selectedLevel = StudyPlan.levelsFor(category.id).isEmpty
            ? null
            : StudyPlan.levelsFor(category.id).first;
        _topicController.clear();
        _resetMaterial();
      });
      generate = true;
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao adicionar tema: $e')));
    } finally {
      if (mounted) setState(() => _catalogLoading = false);
    }
    if (generate && mounted) await _searchContent();
  }

  String? _selectedSubcategory;
  String? _selectedLanguage;
  YouTubeDuration _videoDuration = YouTubeDuration.any;
  bool _videoSubtitles = false;
  String? _selectedLevel;
  List<content.Summary> _selectedSummaries = [];
  List<PodcastEpisode> _availablePodcasts = [];
  List<PodcastEpisode> _selectedPodcasts = [];
  String? _generationStatus;
  bool _generatedWithLocalAi = false;
  bool _refreshSources = false;
  StudyPlan get _plan => StudyPlan(
    categoryId: _selectedCategory?.id,
    subcategory: _selectedSubcategory ?? _nameController.text.trim(),
    level: _selectedLevel,
    focus: _topicController.text.trim(),
    description: _descriptionController.text.trim(),
  );

  void _resetMaterial() {
    _availablePodcasts = [];
    _selectedPodcasts = [];
    _generationStatus = null;
    _availableVideos = [];
    _availableExercises = [];
    _availableFlashcards = [];
    _selectedVideos = [];
    _selectedExercises = [];
    _selectedFlashcards = [];
    _selectedSummaries = [];
    _generatedWithLocalAi = false;
  }

  Future<void> _openReference({required bool books}) async {
    final plan = _plan;
    final query = [
      plan.subcategory.trim(),
      plan.focus,
    ].where((term) => term.isNotEmpty).join(' ');
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um assunto para pesquisar.')),
      );
      return;
    }

    final uri = books
        ? Uri.https('openlibrary.org', '/search', {'q': query})
        : Uri.https('pt.wikipedia.org', '/w/index.php', {
            'title': 'Special:Search',
            'search': query,
          });
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // Use the same feedback if the platform cannot open a browser.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o navegador.')),
      );
    }
  }

  bool _validateSelection() {
    if (_selectedCategory != null && _selectedSubcategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione uma subcategoria para gerar o material.'),
        ),
      );
      return false;
    }
    if (StudyPlan.levelsFor(_selectedCategory?.id).isNotEmpty &&
        _selectedLevel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione o nível de estudo.')),
      );
      return false;
    }
    return true;
  }

  Future<void> _generateMaterial() async {
    final ai = LocalAiService.instance;
    await ai.initialize();
    final localAiWasEnabled = ai.installed && ai.enabled;
    final plan = _plan;
    final isLanguageCategory = plan.categoryId == 'languages';
    final result = await Future.wait([
      _apiService.fetchStudyMaterial(
        plan.subcategory,
        language: _selectedLanguage,
        plan: plan,
        refreshSources: _refreshSources,
      ),
      _apiService.searchYouTubeVideos(
        plan.videoQuery,
        language: _selectedLanguage,
        duration: _videoDuration,
        subtitles: _videoSubtitles,
      ),
      if (isLanguageCategory)
        ref
            .read(podcastServiceProvider)
            .search(
              [
                plan.subcategory,
                plan.focus,
              ].where((s) => s.isNotEmpty).join(' '),
              language: _selectedLanguage,
              plan: plan,
            )
      else
        Future.value(const PodcastSearchResult([], [])),
    ]);
    final material = result[0] as StudyMaterial;
    if (material.summaries.isEmpty &&
        material.exercises.isEmpty &&
        material.flashcards.isEmpty) {
      throw Exception(
        'Não encontramos material suficiente para ${plan.label}. Tente um foco mais específico.',
      );
    }
    if (!mounted) return;
    setState(() {
      final podcasts = result[2] as PodcastSearchResult;
      final videos = result[1] as List<Video>?;
      _availablePodcasts = isLanguageCategory ? podcasts.episodes : [];
      _selectedPodcasts = isLanguageCategory ? [...podcasts.episodes] : [];
      _generationStatus = [
        'Fontes consultadas e usadas: ${material.sources.join(', ')}.',
        ...material.warnings,
        if (videos == null)
          'Busca pública de vídeos indisponível no momento.'
        else if (videos.isEmpty)
          'Nenhum vídeo encontrado com os filtros escolhidos.',
        if (isLanguageCategory && podcasts.episodes.isEmpty)
          'Nenhum podcast com assunto e idioma confirmados nesta busca.',
        if (isLanguageCategory) ...podcasts.warnings,
      ].join(' ');
      if (videos != null && videos.isNotEmpty) _availableVideos = videos;
      _availableExercises = material.exercises;
      _availableFlashcards = material.flashcards;
      if (_availableExercises.isEmpty &&
          (isLanguageCategory ||
              LanguageStudyGenerator.isLanguageTopic(
                _selectedCategory?.id,
                _selectedSubcategory,
                _nameController.text,
              ))) {
        final langPkg = LanguageStudyGenerator.generateCompletePackage(
          language: _selectedSubcategory ?? _nameController.text,
          difficulty: _plan.difficulty,
          subcategory: _selectedSubcategory,
        );
        _availableExercises = langPkg.exercises;
        if (material.flashcards.isEmpty) {
          _availableFlashcards = langPkg.flashcards;
        }
      }
      if (videos != null && videos.isNotEmpty) _selectedVideos = [...videos];
      _selectedExercises = [..._availableExercises];
      _selectedFlashcards = [..._availableFlashcards];
      _selectedSummaries = [...material.summaries];
      _generatedWithLocalAi = _generatedWithLocalAi || localAiWasEnabled;
    });
  }

  List<Video> _availableVideos = [];
  List<Exercise> _availableExercises = [];
  List<Flashcard> _availableFlashcards = [];

  List<Video> _selectedVideos = [];
  List<Exercise> _selectedExercises = [];
  List<Flashcard> _selectedFlashcards = [];

  bool _isLoading = false;
  bool _autoGenerate = true;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
    _selectedLanguage = ref.read(appPreferencesProvider).language;
    if (widget.studyFlow != null) {
      _nameController.text = widget.studyFlow!.name;
      _descriptionController.text = widget.studyFlow!.description;
      if (widget.studyFlow!.categoryId != null) {
        _selectedCategory = Category.getById(widget.studyFlow!.categoryId!);
      }
      _selectedSubcategory = widget.studyFlow!.subcategory;
      _selectedLanguage = widget.studyFlow!.language;
      _selectedLevel = widget.studyFlow!.level;
      _topicController.text = widget.studyFlow!.topic ?? '';
      _isLoading = true;
      _loadSelectedContent();
    }
  }

  Future<void> _loadSelectedContent() async {
    try {
      final db = ref.read(appStoreProvider);
      final flow = widget.studyFlow!;
      // Fetch each content table once instead of one database query per item.
      final rows = await Future.wait([
        db.getAll('videos'),
        db.getAll('exercises'),
        db.getAll('flashcards'),
        db.getAll('summaries'),
        db.getAll('podcasts'),
      ]);
      if (!mounted) return;
      _selectedVideos = rows[0]
          .map(Video.fromMap)
          .where((v) => flow.videoIds.contains(v.id))
          .toList();
      _selectedPodcasts = rows[4]
          .map(PodcastEpisode.fromMap)
          .where((p) => flow.podcastIds.contains(p.id))
          .toList();
      _selectedExercises = rows[1]
          .map(Exercise.fromMap)
          .where(
            (e) =>
                flow.exerciseIds.contains(e.id) &&
                flow.plan.containsMaterial(
                  question: e.question,
                  materialCategory: e.categoryId,
                  materialSubcategory: e.subcategory,
                ),
          )
          .toList();
      _selectedSummaries = rows[3]
          .map(content.Summary.fromMap)
          .where((s) => flow.summaryIds.contains(s.id))
          .toList();
      _selectedFlashcards = rows[2]
          .map(Flashcard.fromMap)
          .where(
            (c) =>
                flow.flashcardIds.contains(c.id) &&
                flow.plan.containsMaterial(
                  question: c.question,
                  materialCategory: c.categoryId,
                  materialSubcategory: c.subcategory,
                ),
          )
          .toList();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar material: $e')),
        );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _searchContent() async {
    if (_isSearching || _isLoading || _catalogLoading || !_validateSelection())
      return;
    if (_plan.subcategory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecione uma subcategoria ou informe um nome para o fluxo.',
          ),
        ),
      );
      return;
    }
    setState(() => _isSearching = true);
    try {
      await _generateMaterial();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao gerar conteúdo: $e')));
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _saveStudyFlow() async {
    if (_isLoading ||
        _isSearching ||
        _catalogLoading ||
        !_formKey.currentState!.validate() ||
        !_validateSelection())
      return;

    setState(() => _isLoading = true);

    try {
      if (_autoGenerate &&
          (_selectedExercises.isEmpty ||
              _selectedFlashcards.isEmpty ||
              _selectedSummaries.isEmpty)) {
        await _generateMaterial();
      }
      if (!mounted) return;
      final db = ref.read(appStoreProvider);
      final database = await db.records;
      StudyFlow? savedFlow;
      var rewardFailed = false;
      await database.transaction((txn) async {
        final savedVideoIds = <int>[];
        final savedPodcastIds = <int>[];
        for (final podcast in _selectedPodcasts) {
          final existing = await txn.query(
            'podcasts',
            columns: ['id'],
            where: 'audioUrl = ?',
            whereArgs: [podcast.audioUrl],
          );
          savedPodcastIds.add(
            podcast.id ??
                (existing.isNotEmpty
                    ? existing.first['id'] as int
                    : await txn.insert('podcasts', podcast.toMap())),
          );
        }
        for (final video in _selectedVideos) {
          savedVideoIds.add(
            video.id ?? await txn.insert('videos', video.toMap()),
          );
        }
        final savedExerciseIds = <int>[];
        for (final exercise in _selectedExercises) {
          savedExerciseIds.add(
            exercise.id ?? await txn.insert('exercises', exercise.toMap()),
          );
        }
        final savedFlashcardIds = <int>[];
        for (final card in _selectedFlashcards) {
          savedFlashcardIds.add(
            card.id ?? await txn.insert('flashcards', card.toMap()),
          );
        }

        final savedSummaryIds = <int>[];
        for (final summary in _selectedSummaries) {
          savedSummaryIds.add(
            summary.id ?? await txn.insert('summaries', summary.toMap()),
          );
        }
        final studyFlow = StudyFlow(
          id: widget.studyFlow?.id,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          categoryId: _selectedCategory?.id,
          subcategory: _selectedSubcategory,
          language: _selectedLanguage,
          level: _selectedLevel,
          topic: _topicController.text.trim(),
          summaryIds: savedSummaryIds,
          podcastIds: savedPodcastIds,
          videoIds: savedVideoIds,
          exerciseIds: savedExerciseIds,
          flashcardIds: savedFlashcardIds,
          createdAt: widget.studyFlow?.createdAt ?? DateTime.now(),
          updatedAt: DateTime.now(),
        );

        savedFlow = studyFlow;
        if (studyFlow.id == null) {
          await txn.insert('studyflows', studyFlow.toMap());
        } else {
          await txn.update(
            'studyflows',
            studyFlow.toMap(),
            where: 'id = ?',
            whereArgs: [studyFlow.id],
          );
        }
      });
      String? aiShutdownError;
      if (_generatedWithLocalAi) {
        try {
          await LocalAiService.instance.disableAfterStudyFlowSave();
        } catch (error) {
          aiShutdownError = error.toString();
        }
      }
      if (!mounted) return;
      try {
        await ref.read(learningProgressProvider).rewardStudyFlow(savedFlow!);
      } catch (_) {
        rewardFailed = true;
      }
      if (!mounted) return;
      await refreshStudyContent(ref);

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              [
                'Estudo salvo com sucesso!',
                if (rewardFailed) 'Não foi possível registrar o bônus de XP.',
                if (aiShutdownError != null)
                  'Não foi possível encerrar completamente a IA local: $aiShutdownError',
              ].join(' '),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.studyFlow == null ? 'Novo estudo' : 'Editar estudo'),
        actions: [
          const LocalAiActivity(compact: true),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              onPressed: _isSearching ? null : _saveStudyFlow,
              icon: const Icon(Icons.save),
              tooltip: 'Salvar',
            ),
        ],
      ),
      body: AbsorbPointer(
        absorbing: _isLoading || _isSearching || _catalogLoading,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Informações Básicas',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Nome do estudo',
                              hintText: 'Ex: Matemática Básica',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Informe um nome';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),
                          // Banner explicativo dos 4 pilares usados pela IA
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.auto_awesome,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Como a IA gera o conteúdo com seus 4 parâmetros',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'A IA do LearnLoop personaliza todo o conteúdo cruzando 4 informações:\n'
                                  '• 1. Tema Geral (Categoria): Define o campo macro do saber (ex: Matemática, Idiomas, Astrofísica).\n'
                                  '• 2. Subcategoria: A disciplina específica a ser explorada.\n'
                                  '• 3. Foco na Subcategoria: O recorte exato (ex: fórmulas de derivadas, horizonte de eventos).\n'
                                  '• 4. Descrição: Onde você define o MOTIVO do estudo E pede o FORMATO DE RESUMO desejado (com fórmulas explicadas passo a passo, em tópicos rápidos, para provas, etc.).',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(fontSize: 12, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _descriptionController,
                            decoration: const InputDecoration(
                              labelText:
                                  'Descrição & Formato de Resumo Desejado (Guia Máximo da IA)',
                              hintText:
                                  'Ex: "Estudo para prova de cálculo com resumos detalhados explicando como as fórmulas funcionam passo a passo e resolução de problemas"',
                              helperText:
                                  'Dica: Diga por que está estudando E peça o tipo de resumo que quer ter (ex: fórmulas passo a passo, tópicos rápidos, casos práticos).',
                              helperMaxLines: 3,
                            ),
                            maxLines: 3,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Informe o objetivo ou o tipo de resumo desejado para orientar a IA.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Atalhos rápidos para orientar a IA (Objetivo & Formato):',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _buildObjectiveChip(
                                '📐 Fórmulas Explicadas Passo a Passo',
                                'Quero resumos detalhados explicando como as fórmulas e conceitos matemáticos funcionam passo a passo, com dedução e exemplos numéricos.',
                              ),
                              _buildObjectiveChip(
                                '📝 Em Tópicos e Esquemas',
                                'Quero resumos objetivos estruturados em tópicos rápidos e esquemas de pontos-chave.',
                              ),
                              _buildObjectiveChip(
                                '📖 Conceitual Aprofundado',
                                'Quero resumos conceituais aprofundados com fundamentação teórica sólida e contexto analítico.',
                              ),
                              _buildObjectiveChip(
                                '💡 Foco em Casos e Prática',
                                'Quero resumos focados em aplicações práticas do cotidiano e resolução de problemas reais.',
                              ),
                              _buildObjectiveChip(
                                '🏛️ Foco para Concurso / OAB',
                                'Preparação intensiva para concurso/exame, com foco em pegadinhas de bancas e resolução rápida.',
                              ),
                              _buildObjectiveChip(
                                '🎓 Prova de Faculdade',
                                'Preparação para prova universitária, focando em rigor formal e exercícios de nível superior.',
                              ),
                              _buildObjectiveChip(
                                '✈️ Viagem e Conversação',
                                'Foco em vocabulário prático, frases cotidianas e situações reais para conversação em viagem.',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tema e nível de estudo',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<Category>(
                            isExpanded: true,
                            key: ValueKey(
                              'category-${_selectedCategory?.id}-${_categories.length}',
                            ),
                            initialValue: _selectedCategory,
                            validator: (value) => value == null
                                ? 'Selecione uma categoria'
                                : null,
                            decoration: const InputDecoration(
                              labelText: 'Categoria',
                            ),
                            items: _categories.map((category) {
                              return DropdownMenuItem(
                                value: category,
                                child: Row(
                                  children: [
                                    Text(
                                      category.icon,
                                      style: const TextStyle(fontSize: 22),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        category.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (category) {
                              setState(() {
                                _selectedCategory = category;
                                _selectedSubcategory = null;
                                _selectedLevel = null;
                                _resetMaterial();
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              TextButton.icon(
                                onPressed: () => _showCatalogSearch(),
                                icon: const Icon(Icons.search, size: 18),
                                label: const Text('Buscar no catálogo'),
                              ),
                              TextButton.icon(
                                onPressed: () => _addCustom(newCategory: true),
                                icon: const Icon(
                                  Icons.create_new_folder_outlined,
                                  size: 18,
                                ),
                                label: const Text('Adicionar categoria e tema'),
                              ),
                            ],
                          ),
                          if (_selectedCategory != null) ...[
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              key: ValueKey(
                                'topic-${_selectedCategory?.id}-${_selectedSubcategory ?? ''}-${_selectedCategory?.subcategories.length}',
                              ),
                              initialValue: _selectedSubcategory,
                              validator: (value) => value == null
                                  ? 'Selecione uma subcategoria'
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Subcategoria',
                              ),
                              items: _selectedCategory!.subcategories.map((
                                subcategory,
                              ) {
                                return DropdownMenuItem(
                                  value: subcategory,
                                  child: Text(subcategory),
                                );
                              }).toList(),
                              onChanged: (subcategory) {
                                setState(() {
                                  _selectedSubcategory = subcategory;
                                  _selectedLevel = null;
                                  _resetMaterial();
                                });
                              },
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (_selectedCategory != null)
                            TextButton.icon(
                              onPressed: () => _addCustom(newCategory: false),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text(
                                'Não encontrou? Adicionar tema nesta categoria',
                              ),
                            ),
                          if (_selectedCategory?.id == 'law') ...[
                            const SizedBox(height: 12),
                            DireitoDesenhado(discipline: _selectedSubcategory),
                            const SizedBox(height: 16),
                          ],
                          if (StudyPlan.levelsFor(
                            _selectedCategory?.id,
                          ).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              key: ValueKey(
                                'level-${_selectedCategory?.id}-${_selectedSubcategory ?? ''}',
                              ),
                              isExpanded: true,
                              initialValue: _selectedLevel,
                              validator: (value) =>
                                  value == null ? 'Selecione um nível' : null,
                              decoration: const InputDecoration(
                                labelText: 'Nível de estudo',
                              ),
                              items: StudyPlan.levelsFor(_selectedCategory?.id)
                                  .map(
                                    (level) => DropdownMenuItem(
                                      value: level,
                                      child: Text(level),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (level) => setState(() {
                                _selectedLevel = level;
                                _resetMaterial();
                              }),
                            ),
                            const SizedBox(height: 14),
                          ],
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _selectedLanguage,
                            decoration: const InputDecoration(
                              labelText: 'Idioma das fontes e explicações',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: null,
                                child: Text('Português (padrão)'),
                              ),
                              DropdownMenuItem(
                                value: 'Inglês',
                                child: Text('Inglês'),
                              ),
                              DropdownMenuItem(
                                value: 'Espanhol',
                                child: Text('Espanhol'),
                              ),
                              DropdownMenuItem(
                                value: 'Francês',
                                child: Text('Francês'),
                              ),
                              DropdownMenuItem(
                                value: 'Alemão',
                                child: Text('Alemão'),
                              ),
                              DropdownMenuItem(
                                value: 'Italiano',
                                child: Text('Italiano'),
                              ),
                              DropdownMenuItem(
                                value: 'Português',
                                child: Text('Português'),
                              ),
                              DropdownMenuItem(
                                value: 'Japonês',
                                child: Text('Japonês'),
                              ),
                              DropdownMenuItem(
                                value: 'Chinês',
                                child: Text('Chinês'),
                              ),
                              DropdownMenuItem(
                                value: 'Coreano',
                                child: Text('Coreano'),
                              ),
                              DropdownMenuItem(
                                value: 'Russo',
                                child: Text('Russo'),
                              ),
                            ],
                            onChanged: (language) {
                              setState(() {
                                _selectedLanguage = language;
                                _resetMaterial();
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Material de estudo',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Atualizar fontes na internet'),
                            subtitle: const Text(
                              'Desativado: reutiliza textos já baixados. Ativado: procura novidades e mantém o conteúdo salvo.',
                            ),
                            value: _refreshSources,
                            onChanged: _isLoading
                                ? null
                                : (value) =>
                                      setState(() => _refreshSources = value),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Gerar todo o material ao salvar',
                            ),
                            subtitle: const Text(
                              'Usa a subcategoria e o nível escolhidos para gerar exercícios, flashcards e resumos. As videoaulas são buscadas com os filtros abaixo.',
                            ),
                            value: _autoGenerate,
                            onChanged: _isLoading
                                ? null
                                : (value) =>
                                      setState(() => _autoGenerate = value),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Referências externas',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Pesquise o assunto e o foco da trilha no navegador.',
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _openReference(books: true),
                                icon: const Icon(Icons.menu_book_outlined),
                                label: const Text('Livros na Open Library'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _openReference(books: false),
                                icon: const Icon(Icons.travel_explore_outlined),
                                label: const Text('Artigos na Wikipédia'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Filtros de videoaulas',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'O termo de busca é enviado à API pública Invidious. '
                            'O LearnLoop não salva o histórico dessas consultas.',
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<YouTubeDuration>(
                            initialValue: _videoDuration,
                            decoration: const InputDecoration(
                              labelText: 'Duração dos vídeos',
                            ),
                            items: [
                              for (final duration in YouTubeDuration.values)
                                DropdownMenuItem(
                                  value: duration,
                                  child: Text(duration.label),
                                ),
                            ],
                            onChanged: _isLoading || _isSearching
                                ? null
                                : (duration) {
                                    if (duration == null) return;
                                    setState(() => _videoDuration = duration);
                                  },
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Apenas vídeos com legendas'),
                            value: _videoSubtitles,
                            onChanged: _isLoading || _isSearching
                                ? null
                                : (value) =>
                                      setState(() => _videoSubtitles = value),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _topicController,
                                  onChanged: (_) => setState(_resetMaterial),
                                  decoration: const InputDecoration(
                                    labelText:
                                        'Foco específico dentro da subcategoria (Recorte para a IA)',
                                    hintText:
                                        'Ex.: regra da cadeia, buracos negros de Kerr, pronomes relativos',
                                    helperText:
                                        'A IA direcionará os resumos e exercícios estritamente para este recorte temático.',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: 48,
                                child: FilledButton(
                                  onPressed: _isSearching
                                      ? null
                                      : _searchContent,
                                  child: _isSearching
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text('Gerar'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_generationStatus != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(alpha: .35),
                          ),
                        ),
                        child: Text(
                          _generationStatus!,
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  if (_availablePodcasts.isNotEmpty)
                    _buildContentSection(
                      'Podcasts disponíveis',
                      _availablePodcasts,
                      _selectedPodcasts,
                      (podcast) =>
                          setState(() => _selectedPodcasts.remove(podcast)),
                      (podcast) =>
                          setState(() => _selectedPodcasts.add(podcast)),
                    ),
                  if (_availableVideos.isNotEmpty) ...[
                    _buildContentSection(
                      'Vídeos Disponíveis',
                      _availableVideos,
                      _selectedVideos,
                      (video) => setState(() {
                        _selectedVideos.remove(video);
                      }),
                      (video) => setState(() {
                        if (!_selectedVideos.contains(video)) {
                          _selectedVideos.add(video);
                        }
                      }),
                    ),
                  ],
                  if (_availableExercises.isNotEmpty) ...[
                    _buildContentSection(
                      'Exercícios Disponíveis',
                      _availableExercises,
                      _selectedExercises,
                      (exercise) => setState(() {
                        _selectedExercises.remove(exercise);
                      }),
                      (exercise) => setState(() {
                        if (!_selectedExercises.contains(exercise)) {
                          _selectedExercises.add(exercise);
                        }
                      }),
                    ),
                  ],
                  if (_availableFlashcards.isNotEmpty) ...[
                    _buildContentSection(
                      'Flashcards Disponíveis',
                      _availableFlashcards,
                      _selectedFlashcards,
                      (flashcard) => setState(() {
                        _selectedFlashcards.remove(flashcard);
                      }),
                      (flashcard) => setState(() {
                        if (!_selectedFlashcards.contains(flashcard)) {
                          _selectedFlashcards.add(flashcard);
                        }
                      }),
                    ),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Conteúdo Selecionado (${_selectedVideos.length + _selectedPodcasts.length + _selectedExercises.length + _selectedFlashcards.length + _selectedSummaries.length})',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          if (_selectedSummaries.isNotEmpty) ...[
                            const Text(
                              'Resumos:',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            ..._selectedSummaries.map(
                              (summary) => _buildSelectedContentCard(
                                title: summary.title,
                                subtitle: summary.content,
                                onRemove: () => setState(
                                  () => _selectedSummaries.remove(summary),
                                ),
                              ),
                            ),
                          ],
                          if (_selectedSummaries.isEmpty &&
                              _selectedPodcasts.isEmpty &&
                              _selectedVideos.isEmpty &&
                              _selectedExercises.isEmpty &&
                              _selectedFlashcards.isEmpty)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.inbox_outlined,
                                      size: 40,
                                      color: colors.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Nenhum conteúdo selecionado',
                                      style: TextStyle(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (_selectedPodcasts.isNotEmpty) ...[
                            const Text(
                              'Podcasts:',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            ..._selectedPodcasts.map(
                              (podcast) => _buildSelectedContentCard(
                                title: podcast.title,
                                subtitle:
                                    '${podcast.show} · ${podcast.language}',
                                onRemove: () => setState(
                                  () => _selectedPodcasts.remove(podcast),
                                ),
                              ),
                            ),
                          ],
                          if (_selectedVideos.isNotEmpty) ...[
                            const Text(
                              'Vídeos:',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            ..._selectedVideos.map(
                              (video) => _buildSelectedContentCard(
                                title: video.title,
                                onRemove: () => setState(
                                  () => _selectedVideos.remove(video),
                                ),
                              ),
                            ),
                          ],
                          if (_selectedExercises.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const Text(
                              'Exercícios:',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            ..._selectedExercises.map(
                              (exercise) => _buildSelectedContentCard(
                                title: exercise.question,
                                onRemove: () => setState(
                                  () => _selectedExercises.remove(exercise),
                                ),
                              ),
                            ),
                          ],
                          if (_selectedFlashcards.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const Text(
                              'Flashcards:',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            ..._selectedFlashcards.map(
                              (flashcard) => _buildSelectedContentCard(
                                title: flashcard.question,
                                subtitle: flashcard.answer,
                                onRemove: () => setState(
                                  () => _selectedFlashcards.remove(flashcard),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedContentCard({
    required String title,
    String? subtitle,
    required VoidCallback onRemove,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .35)),
      ),
      child: ListTile(
        dense: true,
        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: subtitle != null
            ? Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis)
            : null,
        trailing: IconButton(
          icon: Icon(
            Icons.remove_circle_outline_rounded,
            size: 20,
            color: colors.error,
          ),
          onPressed: onRemove,
        ),
      ),
    );
  }

  Widget _buildContentSection<T>(
    String title,
    List<T> available,
    List<T> selected,
    Function(T) onRemove,
    Function(T) onAdd,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...available.map((item) {
          final isSelected = selected.contains(item);
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? colors.primaryContainer.withValues(alpha: 0.45)
                  : colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? colors.primary.withValues(alpha: 0.4)
                    : colors.outlineVariant.withValues(alpha: 0.35),
              ),
            ),
            child: ListTile(
              dense: true,
              title: Text(
                item is PodcastEpisode
                    ? item.title
                    : item is Video
                    ? (item as Video).title
                    : item is Exercise
                    ? (item as Exercise).question
                    : (item as Flashcard).question,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                icon: Icon(
                  isSelected ? Icons.check_circle : Icons.add_circle_outline,
                  size: 20,
                ),
                color: isSelected ? colors.primary : colors.onSurfaceVariant,
                onPressed: () {
                  if (isSelected) {
                    onRemove(item);
                  } else {
                    onAdd(item);
                  }
                },
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildObjectiveChip(String label, String templateText) {
    return ActionChip(
      avatar: const Icon(Icons.add, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      visualDensity: VisualDensity.compact,
      onPressed: () {
        setState(() {
          if (_descriptionController.text.trim().isEmpty) {
            _descriptionController.text = templateText;
          } else {
            _descriptionController.text =
                '${_descriptionController.text.trim()} · $templateText';
          }
        });
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _topicController.dispose();
    super.dispose();
  }
}
