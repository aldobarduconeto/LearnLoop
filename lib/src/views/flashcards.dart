import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/flashcard.dart';
import '../providers.dart';
import '../services/app_preferences.dart';
import '../services/category_catalog_service.dart';
import '../services/learning_progress.dart';
import 'dialogs/import_material_dialog.dart';
import 'flashcard_review.dart';
import 'widgets/flashcard_library_card.dart';
import 'widgets/library_widgets.dart';
import 'widgets/study_flow_filter.dart';

class Flashcards extends ConsumerStatefulWidget {
  const Flashcards({super.key, this.showFilter = true});
  final bool showFilter;

  @override
  ConsumerState<Flashcards> createState() => _FlashcardsState();
}

class _FlashcardsState extends ConsumerState<Flashcards> {
  final _search = TextEditingController();
  String _history = 'Todos';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _showCreateFlashcardDialog(BuildContext context) async {
    final selectedFlowId = ref.read(selectedStudyFlowProvider);
    final flows = await ref.read(studyFlowsProvider.future);
    final flow = flows.where((f) => f.id == selectedFlowId).firstOrNull;
    if (!context.mounted) return;

    final questionCtrl = TextEditingController();
    final answerCtrl = TextEditingController();
    int difficulty = flow?.plan.difficulty ?? 1;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Novo flashcard'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (flow != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: LibraryTag(
                        'Vinculado a: ${flow.plan.label}',
                        icon: Icons.bookmark_border_rounded,
                      ),
                    ),
                  TextField(
                    controller: questionCtrl,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Pergunta ou conceito (Frente)',
                      hintText: 'Ex.: O que estabelece o Teorema de Pitágoras?',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: answerCtrl,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Resposta ou definição (Verso)',
                      hintText:
                          'Ex.: Em todo triângulo retângulo, o quadrado da hipotenusa é igual à soma dos quadrados dos catetos.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: difficulty,
                    decoration: const InputDecoration(labelText: 'Dificuldade'),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Fácil')),
                      DropdownMenuItem(value: 1, child: Text('Médio')),
                      DropdownMenuItem(value: 2, child: Text('Difícil')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => difficulty = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final q = questionCtrl.text.trim();
                final a = answerCtrl.text.trim();
                if (q.isEmpty || a.isEmpty) return;
                final prefix = flow != null ? '${flow.plan.label} / ' : '';
                final db = ref.read(appStoreProvider);
                final id = await db.insert(
                  'flashcards',
                  Flashcard(
                    difficulty: difficulty,
                    question: '$prefix$q',
                    answer: a,
                    categoryId: flow?.categoryId,
                    subcategory: flow?.subcategory,
                    createdAt: DateTime.now(),
                  ).toMap(),
                );
                if (flow != null && flow.id != null) {
                  await ref
                      .read(studyFlowNotifierProvider.notifier)
                      .updateStudyFlow(
                        flow.copyWith(flashcardIds: [...flow.flashcardIds, id]),
                      );
                }
                await refreshLibrary(ref, 'flashcards');
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Salvar flashcard'),
            ),
          ],
        ),
      ),
    );
    questionCtrl.dispose();
    answerCtrl.dispose();
  }

  void _startReview(List<Flashcard> cards, String scope, {bool quick = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            FlashcardReview(cards: cards, scope: scope, shuffle: !quick),
      ),
    );
  }

  List<Flashcard> _quickReviewCards(
    List<Flashcard> cards,
    LearningProgress progress,
  ) {
    final ranked = cards.map((card) {
      final history = progress.recordFor(
        materialKey('flashcards', card.id, card.createdAt),
      );
      return (
        card: card,
        priority: history['lastCorrect'] == false
            ? 0
            : history.isEmpty
            ? 1
            : 2,
        lastAt: DateTime.tryParse(history['lastAt'] as String? ?? ''),
      );
    }).toList();
    ranked.sort((a, b) {
      final priority = a.priority.compareTo(b.priority);
      if (priority != 0) return priority;
      final first = a.lastAt ?? a.card.createdAt;
      final second = b.lastAt ?? b.card.createdAt;
      return first.compareTo(second);
    });
    return ranked.take(5).map((entry) => entry.card).toList();
  }

  @override
  Widget build(BuildContext context) {
    final asyncCards = ref.watch(flashcardsProvider);
    final progress = ref.watch(learningProgressProvider);
    final flowId = ref.watch(selectedStudyFlowProvider);
    final scope = 'flashcards:${flowId ?? 'all'}';
    final selectedFlow = ref
        .watch(studyFlowsProvider)
        .asData
        ?.value
        .where((flow) => flow.id == flowId)
        .firstOrNull;
    final nextDifficulty = progress
        .plan(
          scope,
          topic: selectedFlow?.subcategory ?? '',
          category: selectedFlow?.categoryId,
          baseLevel: selectedFlow?.level,
        )
        .difficulty;

    return Scaffold(
      body: LibraryViewport(
        child: Column(
          children: [
            if (widget.showFilter) const StudyFlowFilter(),
            Expanded(
              child: asyncCards.when(
                skipLoadingOnRefresh: false,
                skipLoadingOnReload: false,
                data: (cards) {
                  final query = CategoryCatalogService.normalize(_search.text);
                  final visible = cards
                      .where(
                        (card) =>
                            query.isEmpty || card.searchIndex.contains(query),
                      )
                      .where((card) {
                        if (_history == 'Todos') return true;
                        final saved = progress.recordFor(
                          materialKey('flashcards', card.id, card.createdAt),
                        );
                        return (_history == 'Concluídos' &&
                                saved['completed'] == true) ||
                            (_history == 'Repetidos' &&
                                (saved['attempts'] as int? ?? 0) > 1) ||
                            (_history == 'Novos' && saved.isEmpty);
                      })
                      .toList();
                  final canReview =
                      visible.isNotEmpty &&
                      progress.ready &&
                      progress.error == null;
                  return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Dê espaço à memória',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.headlineSmall,
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Tente lembrar. Revele a resposta quando precisar.',
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Próximos cartões: ${LearningProgress.labels[nextDifficulty]}.',
                                      ),
                                      if (progress.error != null)
                                        Text(progress.error!),
                                      const SizedBox(height: 16),
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        children: [
                                          FilledButton.icon(
                                            onPressed: canReview
                                                ? () => _startReview(
                                                    visible,
                                                    scope,
                                                  )
                                                : null,
                                            icon: const Icon(
                                              Icons.play_arrow_rounded,
                                            ),
                                            label: Text(
                                              'Revisar ${visible.length} cartões',
                                            ),
                                          ),
                                          if (visible.length > 1)
                                            OutlinedButton.icon(
                                              onPressed: canReview
                                                  ? () => _startReview(
                                                      _quickReviewCards(
                                                        visible,
                                                        progress,
                                                      ),
                                                      scope,
                                                      quick: true,
                                                    )
                                                  : null,
                                              icon: const Icon(
                                                Icons.bolt_outlined,
                                              ),
                                              label: const Text(
                                                'Revisão rápida',
                                              ),
                                            ),
                                          FilledButton.tonalIcon(
                                            onPressed: () =>
                                                _showCreateFlashcardDialog(
                                                  context,
                                                ),
                                            icon: const Icon(
                                              Icons.add_card_rounded,
                                              size: 18,
                                            ),
                                            label: const Text('Novo flashcard'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: _search,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: 'Buscar nos flashcards',
                                  hintText: 'Pergunta ou resposta',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _search.text.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: 'Limpar busca',
                                          onPressed: () =>
                                              setState(_search.clear),
                                          icon: const Icon(Icons.close),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final label in [
                                    'Todos',
                                    'Novos',
                                    'Concluídos',
                                    'Repetidos',
                                  ])
                                    ChoiceChip(
                                      label: Text(label),
                                      selected: _history == label,
                                      onSelected: (_) =>
                                          setState(() => _history = label),
                                    ),
                                ],
                              ),
                              if (_history == 'Concluídos' ||
                                  _history == 'Repetidos')
                                const Text(
                                  'Consulta do histórico: respostas visíveis, sem refazer a revisão.',
                                ),
                              const SizedBox(height: 12),
                              Text(
                                '${visible.length} de ${cards.length} cartões · Toque para revelar a resposta',
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (visible.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              cards.isEmpty
                                  ? 'Nenhum flashcard ainda.\nEnvie uma apostila, texto ou crie um cartão para começar.'
                                  : 'Nenhum cartão encontrado. Tente outra palavra.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 160),
                          sliver: LibrarySliver(
                            maxColumns: 2,
                            itemCount: visible.length,
                            itemBuilder: (_, i) => RepaintBoundary(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _FlashcardTile(
                                  key: ValueKey(visible[i].id),
                                  showSavedAnswer:
                                      _history == 'Concluídos' ||
                                      _history == 'Repetidos',
                                  card: visible[i],
                                  ref: ref,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Não foi possível carregar os flashcards.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => ref.invalidate(allFlashcardsProvider),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: '${runtimeType}_import',
        tooltip: 'Enviar arquivo de estudo',
        onPressed: () => showImportMaterialDialog(context, ref),
        child: const Icon(Icons.upload_file_outlined),
      ),
    );
  }
}

class _FlashcardTile extends StatefulWidget {
  const _FlashcardTile({
    super.key,
    required this.card,
    required this.ref,
    this.showSavedAnswer = false,
  });
  final bool showSavedAnswer;
  final Flashcard card;
  final WidgetRef ref;

  @override
  State<_FlashcardTile> createState() => _FlashcardTileState();
}

class _FlashcardTileState extends State<_FlashcardTile> {
  bool _showAnswer = false;

  @override
  Widget build(BuildContext context) {
    final saved = widget.ref
        .read(learningProgressProvider)
        .recordFor(
          materialKey('flashcards', widget.card.id, widget.card.createdAt),
        );
    final showAnswer = _showAnswer || widget.showSavedAnswer;
    return FlashcardLibraryCard(
      card: widget.card,
      record: saved,
      revealed: showAnswer,
      history: widget.showSavedAnswer,
      reduceMotion: widget.ref.read(appPreferencesProvider).reduceMotion,
      onReveal: () => setState(() => _showAnswer = !_showAnswer),
      onDelete: () async {
        try {
          await widget.ref
              .read(appStoreProvider)
              .delete('flashcards', widget.card.id!);
          await refreshLibrary(widget.ref, 'flashcards');
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Não foi possível excluir o flashcard.'),
              ),
            );
          }
        }
      },
    );
  }
}
