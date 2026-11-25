import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category.dart';
import '../models/study_flow.dart';
import '../providers.dart';
import '../services/app_preferences.dart';
import '../services/app_settings.dart';
import '../services/category_catalog_service.dart';
import 'levels.dart';
import 'study_agenda.dart';
import 'study_flow_editor.dart';
import 'widgets/level_status.dart';
import 'widgets/library_widgets.dart';

class StudyFlows extends ConsumerStatefulWidget {
  const StudyFlows({super.key, this.onShowLevels});
  final VoidCallback? onShowLevels;
  @override
  ConsumerState<StudyFlows> createState() => _StudyFlowsState();
}

class _StudyFlowsState extends ConsumerState<StudyFlows> {
  static const _favoritesKey = 'study_flow_favorites_v1';
  static final _defaultCategoryMap = {
    for (final c in Category.allCategories) c.id: c,
  };
  final _searchController = TextEditingController();
  String _query = '';
  Set<String> _favorites = {};
  AppSettings? _settings;
  bool _favoritesOnly = false;
  bool _savingFavorite = false;
  List<StudyFlow>? _indexedFlows;
  final _searchText = Map<StudyFlow, String>.identity();
  int _totalExercises = 0;
  int _totalFlashcards = 0;

  void _updateFlowIndex(List<StudyFlow> flows) {
    if (identical(_indexedFlows, flows)) return;
    _indexedFlows = flows;
    _searchText.clear();
    _totalExercises = flows.expand((flow) => flow.exerciseIds).toSet().length;
    _totalFlashcards = flows.expand((flow) => flow.flashcardIds).toSet().length;
  }

  bool _matchesQuery(StudyFlow flow) =>
      _query.isEmpty ||
      _searchText
          .putIfAbsent(
            flow,
            () => CategoryCatalogService.normalize(
              '${flow.name} ${flow.description} ${flow.subcategory ?? ''} ${flow.topic ?? ''}',
            ),
          )
          .contains(_query);

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    try {
      final settings = await AppSettings.getInstance();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _favorites = (settings.getString(_favoritesKey) ?? '')
            .split(',')
            .where((key) => key.isNotEmpty)
            .toSet();
      });
    } catch (_) {
      if (mounted) _favoriteError('Não foi possível carregar os favoritos.');
    }
  }

  String _favoriteKey(StudyFlow flow) =>
      '${flow.id}:${flow.createdAt.toIso8601String()}';

  bool _isFavorite(StudyFlow flow) => _favorites.contains(_favoriteKey(flow));

  void _favoriteError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleFavorite(StudyFlow flow) async {
    final settings = _settings;
    if (settings == null || _savingFavorite) return;
    final key = _favoriteKey(flow);
    final next = {..._favorites};
    if (!next.remove(key)) next.add(key);
    setState(() => _savingFavorite = true);
    try {
      await settings.setString(_favoritesKey, next.join(','));
      if (mounted) setState(() => _favorites = next);
    } catch (_) {
      if (mounted) _favoriteError('Não foi possível salvar o favorito.');
    } finally {
      if (mounted) setState(() => _savingFavorite = false);
    }
  }

  Widget _flowMenu(StudyFlow flow) {
    final favorite = _isFavorite(flow);
    return PopupMenuButton<String>(
      tooltip: 'Opções do estudo',
      icon: Icon(favorite ? Icons.star_rounded : Icons.more_horiz_rounded),
      onSelected: (value) {
        switch (value) {
          case 'edit':
            _edit(flow);
          case 'favorite':
            _toggleFavorite(flow);
          case 'delete':
            _delete(flow);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'favorite',
          enabled: flow.id != null && _settings != null && !_savingFavorite,
          child: Text(
            favorite ? 'Remover dos favoritos' : 'Adicionar aos favoritos',
          ),
        ),
        const PopupMenuItem(value: 'edit', child: Text('Editar')),
        const PopupMenuItem(value: 'delete', child: Text('Excluir')),
      ],
    );
  }

  void _edit([StudyFlow? flow]) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => StudyFlowEditor(studyFlow: flow)));

  @override
  Widget build(BuildContext context) {
    final flowsAsync = ref.watch(studyFlowNotifierProvider);
    final viewMode = ref.watch(
      appPreferencesProvider.select((preferences) => preferences.studyFlowsView),
    );
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: flowsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: 40,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              const Text('Não foi possível carregar seus fluxos.'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref
                    .read(studyFlowNotifierProvider.notifier)
                    .loadStudyFlows(),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
        data: (flows) {
          _updateFlowIndex(flows);
          final visible = !_favoritesOnly && _query.isEmpty
              ? flows
              : flows.where((flow) {
                  return (!_favoritesOnly || _isFavorite(flow)) &&
                      _matchesQuery(flow);
                }).toList();
          final customCategories =
              ref.watch(categoryCatalogProvider).asData?.value;
          final categoryMap = customCategories == null
              ? _defaultCategoryMap
              : {for (final c in customCategories) c.id: c};

          return LayoutBuilder(
            builder: (context, constraints) {
              final roomy = constraints.maxWidth > 680;
              final isGrid =
                  viewMode == StudyFlowsViewMode.grid ||
                  (viewMode == StudyFlowsViewMode.auto &&
                      (visible.length >= 4 || (roomy && visible.length >= 2)));
              final sideGutter = roomy ? 32.0 : 18.0;
              final centeredGutter = (constraints.maxWidth - 1080) / 2;
              final padding = centeredGutter > sideGutter
                  ? centeredGutter
                  : sideGutter;
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(padding, 24, padding, 0),
                    sliver: SliverToBoxAdapter(
                      child: LibraryViewport(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LayoutBuilder(
                              builder: (context, c) {
                                final heading = Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Seus estudos',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.headlineLarge,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Escolha um tema e continue de onde parou.',
                                      style: TextStyle(
                                        color: colors.onSurfaceVariant,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                );
                                final actions = Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    LevelStatus(
                                      compact: true,
                                      onTap:
                                          widget.onShowLevels ??
                                          () => Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => const Levels(),
                                            ),
                                          ),
                                    ),
                                    FilledButton.icon(
                                      onPressed: () => _edit(),
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Nova trilha'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const StudyAgenda(),
                                            ),
                                          ),
                                      icon: const Icon(
                                        Icons.event_note_outlined,
                                      ),
                                      label: const Text('Agenda'),
                                    ),
                                  ],
                                );
                                return c.maxWidth >= 760 &&
                                        MediaQuery.textScalerOf(
                                              context,
                                            ).scale(14) <
                                            21
                                    ? Row(
                                        children: [
                                          Expanded(child: heading),
                                          const SizedBox(width: 16),
                                          actions,
                                        ],
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          heading,
                                          const SizedBox(height: 14),
                                          actions,
                                        ],
                                      );
                              },
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: (value) {
                                      final query =
                                          CategoryCatalogService.normalize(value);
                                      if (query != _query) {
                                        setState(() => _query = query);
                                      }
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'Buscar trilhas...',
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        size: 20,
                                      ),
                                      suffixIcon: _query.isNotEmpty
                                          ? IconButton(
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 18,
                                              ),
                                              tooltip: 'Limpar busca',
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() => _query = '');
                                              },
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SegmentedButton<StudyFlowsViewMode>(
                                  showSelectedIcon: false,
                                  segments: const [
                                    ButtonSegment(
                                      value: StudyFlowsViewMode.list,
                                      icon: Icon(
                                        Icons.view_agenda_outlined,
                                        size: 18,
                                      ),
                                      tooltip: 'Visualização em Lista',
                                    ),
                                    ButtonSegment(
                                      value: StudyFlowsViewMode.grid,
                                      icon: Icon(
                                        Icons.grid_view_rounded,
                                        size: 18,
                                      ),
                                      tooltip: 'Visualização em Grade de Cards',
                                    ),
                                  ],
                                  selected: {
                                    isGrid
                                        ? StudyFlowsViewMode.grid
                                        : StudyFlowsViewMode.list,
                                  },
                                  onSelectionChanged: (set) {
                                    ref
                                        .read(appPreferencesProvider)
                                        .update(viewMode: set.first);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilterChip(
                                  avatar: const Icon(Icons.star_outline),
                                  label: const Text('Favoritas'),
                                  selected: _favoritesOnly,
                                  onSelected: _settings == null
                                      ? null
                                      : (value) => setState(
                                          () => _favoritesOnly = value,
                                        ),
                                ),
                                LibraryTag(
                                  '${flows.length} trilhas',
                                  icon: Icons.folder_outlined,
                                ),
                                LibraryTag(
                                  '$_totalExercises exercícios',
                                  icon: Icons.fact_check_outlined,
                                ),
                                LibraryTag(
                                  '$_totalFlashcards flashcards',
                                  icon: Icons.style_outlined,
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (visible.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(padding, 36, padding, 60),
                        child: Center(
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  Icons.auto_stories_outlined,
                                  size: 28,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                flows.isEmpty
                                    ? 'Seu primeiro estudo começa com um tema.'
                                    : 'Nenhum estudo encontrado.',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                flows.isEmpty
                                    ? 'Comece com um tema que desperte sua curiosidade.'
                                    : _favoritesOnly
                                    ? 'Marque uma trilha como favorita ou ajuste os filtros.'
                                    : 'Tente outro nome ou tema.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (isGrid)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(padding, 0, padding, 32),
                      sliver: SliverGrid.builder(
                        itemCount: visible.length,
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 400,
                              mainAxisExtent: 236,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                            ),
                        itemBuilder: (context, index) => _flowGridCard(
                          visible[index],
                          categoryMap[visible[index].categoryId],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(padding, 0, padding, 32),
                      sliver: SliverList.builder(
                        itemCount: visible.length,
                        itemBuilder: (context, index) => LibraryViewport(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _flowCard(
                              visible[index],
                              categoryMap[visible[index].categoryId],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _flowGridCard(StudyFlow flow, Category? category) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final favorite = _isFavorite(flow);

    return RepaintBoundary(
      child: Card(
        clipBehavior: Clip.antiAlias,
        elevation: dark ? 0 : 0.5,
        child: InkWell(
          onTap: () => _edit(flow),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: dark ? .15 : .08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: dark ? .28 : .16),
                        ),
                      ),
                      child: category == null
                          ? Icon(
                              Icons.school_rounded,
                              color: colors.primary,
                              size: 22,
                            )
                          : Text(
                              category.icon,
                              style: const TextStyle(fontSize: 22),
                            ),
                    ),
                    const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  flow.name,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (flow.subcategory != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    flow.subcategory!,
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: favorite ? 'Remover dos favoritos' : 'Favoritar',
                            icon: Icon(
                              favorite ? Icons.star_rounded : Icons.star_outline_rounded,
                              size: 20,
                              color: favorite
                                  ? const Color(0xFFF59E0B)
                                  : colors.onSurfaceVariant.withValues(alpha: 0.5),
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                            onPressed: () => _toggleFavorite(flow),
                          ),
                          _flowMenu(flow),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Text(
                          flow.description.trim().isNotEmpty
                              ? flow.description
                              : 'Toque para gerenciar e praticar este estudo.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _chip(
                            Icons.fact_check_outlined,
                            '${flow.exerciseIds.length} ex',
                            color: const Color(0xFF0284C7),
                          ),
                          _chip(
                            Icons.style_outlined,
                            '${flow.flashcardIds.length} cards',
                            color: const Color(0xFF8B5CF6),
                          ),
                          _chip(
                            Icons.article_outlined,
                            '${flow.summaryIds.length} res',
                            color: const Color(0xFF10B981),
                          ),
                          if (flow.videoIds.isNotEmpty)
                            _chip(
                              Icons.play_circle_outline,
                              '${flow.videoIds.length} vids',
                              color: const Color(0xFFF43F5E),
                            ),
                          if (flow.podcastIds.isNotEmpty)
                            _chip(
                              Icons.podcasts_rounded,
                              '${flow.podcastIds.length} pod',
                              color: const Color(0xFFF59E0B),
                            ),
                          if (flow.level != null)
                            _chip(
                              Icons.stairs_outlined,
                              flow.level!,
                              color: colors.onSurfaceVariant,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _flowCard(StudyFlow flow, Category? category) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final favorite = _isFavorite(flow);

    return RepaintBoundary(
      child: Card(
        clipBehavior: Clip.antiAlias,
        elevation: dark ? 0 : 0.5,
        child: InkWell(
          onTap: () => _edit(flow),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: dark ? .15 : .08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: dark ? .28 : .16),
                        ),
                      ),
                          child: category == null
                              ? Icon(
                                  Icons.school_rounded,
                                  color: colors.primary,
                                  size: 22,
                                )
                              : Text(
                                  category.icon,
                                  style: const TextStyle(fontSize: 22),
                                ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                flow.name,
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              if (flow.subcategory != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  flow.subcategory!,
                                  style: TextStyle(
                                    color: colors.primary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: favorite ? 'Remover dos favoritos' : 'Favoritar',
                          icon: Icon(
                            favorite ? Icons.star_rounded : Icons.star_outline_rounded,
                            size: 22,
                            color: favorite
                                ? const Color(0xFFF59E0B)
                                : colors.onSurfaceVariant.withValues(alpha: 0.5),
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () => _toggleFavorite(flow),
                        ),
                        _flowMenu(flow),
                      ],
                    ),
                    if (flow.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        flow.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _chip(
                          Icons.fact_check_outlined,
                          '${flow.exerciseIds.length} exercícios',
                          color: const Color(0xFF0284C7),
                        ),
                        _chip(
                          Icons.style_outlined,
                          '${flow.flashcardIds.length} flashcards',
                          color: const Color(0xFF8B5CF6),
                        ),
                        _chip(
                          Icons.article_outlined,
                          '${flow.summaryIds.length} resumos',
                          color: const Color(0xFF10B981),
                        ),
                        if (flow.videoIds.isNotEmpty)
                          _chip(
                            Icons.play_circle_outline,
                            '${flow.videoIds.length} vídeos',
                            color: const Color(0xFFF43F5E),
                          ),
                        if (flow.podcastIds.isNotEmpty)
                          _chip(
                            Icons.podcasts_rounded,
                            '${flow.podcastIds.length} podcasts',
                            color: const Color(0xFFF59E0B),
                          ),
                        if (flow.level != null)
                          _chip(
                            Icons.stairs_outlined,
                            flow.level!,
                            color: colors.onSurfaceVariant,
                          ),
                        if (flow.language != null)
                          _chip(
                            Icons.language_rounded,
                            flow.language!,
                            color: colors.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }

  Widget _chip(IconData icon, String label, {Color? color}) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = color ?? colors.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: dark ? .14 : .08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: tint.withValues(alpha: dark ? .30 : .18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: tint),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: tint,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(StudyFlow flow) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir estudo?'),
        content: Text(
          'O fluxo “${flow.name}” e todo o conteúdo gerado (exercícios, flashcards, resumos e aulas vinculados) serão excluídos permanentemente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Excluir tudo'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(studyFlowNotifierProvider.notifier)
          .deleteStudyFlow(flow.id!);
      if (!mounted) return;

      if (ref.read(selectedStudyFlowProvider) == flow.id) {
        ref.read(selectedStudyFlowProvider.notifier).state = null;
      }
      await refreshStudyContent(ref, includeFiles: true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'O estudo “${flow.name}” e seus conteúdos gerados foram excluídos.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Não foi possível excluir: $e')));
    }
  }
}
