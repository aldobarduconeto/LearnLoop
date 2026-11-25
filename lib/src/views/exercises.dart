import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/exercise.dart';
import '../providers.dart';
import '../services/app_preferences.dart';
import '../services/learning_progress.dart';
import '../utils/text_normalization.dart';
import '../services/language_study_generator.dart';
import '../models/study_flow.dart';
import 'dialogs/import_material_dialog.dart';
import 'widgets/Exercise_tile.dart';
import 'widgets/library_widgets.dart';
import 'widgets/study_flow_filter.dart';

enum _ExerciseStatusFilter { all, correct, review, pending }

class Exercises extends ConsumerStatefulWidget {
  const Exercises({super.key, this.showFilter = true});
  final bool showFilter;

  @override
  ConsumerState<Exercises> createState() => _ExercisesState();
}

class _ExercisesState extends ConsumerState<Exercises> {
  final _searchController = TextEditingController();
  String _query = '';
  _ExerciseStatusFilter _statusFilter = _ExerciseStatusFilter.all;
  int? _difficultyFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isGeneratingExercises = false;

  Future<void> _generateExercisesForFlow(BuildContext context, StudyFlow flow) async {
    setState(() => _isGeneratingExercises = true);
    try {
      final db = ref.read(appStoreProvider);
      final pkg = LanguageStudyGenerator.generateCompletePackage(
        language: flow.subcategory ?? flow.name,
        difficulty: flow.plan.difficulty,
        subcategory: flow.subcategory ?? flow.name,
      );

      final newIds = <int>[];
      for (final ex in pkg.exercises) {
        newIds.add(await db.insert('exercises', ex.toMap()));
      }
      final updatedIds = {...flow.exerciseIds, ...newIds}.toList();
      await ref.read(studyFlowNotifierProvider.notifier).updateStudyFlow(
        flow.copyWith(exerciseIds: updatedIds),
      );
      await refreshStudyContent(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✨ \${newIds.length} exercícios de vocabulário, gramática e leitura gerados para \${flow.name}!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível gerar exercícios: \$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingExercises = false);
    }
  }

  bool _matchesSearch(Exercise ex, String normQuery) {
    if (normQuery.isEmpty) return true;
    return ex.searchIndex.contains(normQuery);
  }

  void _startSimulado(
    BuildContext context,
    List<Exercise> pool,
    String scope,
  ) {
    final candidates =
        pool.where((e) => e.options.isNotEmpty && e.hasAnswer).toList()
          ..shuffle();
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nenhuma questão de múltipla escolha com gabarito disponível neste filtro para iniciar o simulado.',
          ),
        ),
      );
      return;
    }
    final questions = candidates.take(10).toList();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SimuladoDialog(
        questions: questions,
        ref: ref,
        scope: scope,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncExercises = ref.watch(exercisesProvider);
    final progress = ref.watch(learningProgressProvider);
    final pref = ref.watch(appPreferencesProvider);
    final muscleMemory = pref.muscleMemory;
    final flowId = ref.watch(selectedStudyFlowProvider);
    final scope = 'exercises:${flowId ?? 'all'}';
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
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: LibraryViewport(
        child: Column(
          children: [
            if (widget.showFilter) const StudyFlowFilter(),
            Expanded(
              child: asyncExercises.when(
                skipLoadingOnRefresh: false,
                skipLoadingOnReload: false,
                data: (list) {
                  if (list.isEmpty) {
                    final flow = selectedFlow;
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.fact_check_outlined, size: 52, color: colors.outline),
                            const SizedBox(height: 16),
                            Text(
                              flow != null
                                  ? 'Nenhum exercício ainda em "${flow.name}".'
                                  : 'Nenhum exercício ainda.',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              flow != null
                                  ? 'Gere agora exercícios pedagógicos de vocabulário, gramática e leitura para este estudo com um toque.'
                                  : 'Envie um arquivo com questões ou crie um estudo para começar.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),
                            if (flow != null) ...[
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                onPressed: _isGeneratingExercises
                                    ? null
                                    : () => _generateExercisesForFlow(context, flow),
                                icon: _isGeneratingExercises
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.auto_awesome),
                                label: Text(
                                  _isGeneratingExercises
                                      ? 'Gerando exercícios...'
                                      : 'Gerar exercícios do estudo',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }

                  // Compute statistics on the current StudyFlow / library list
                  var answeredCount = 0;
                  var correctCount = 0;
                  var reviewCount = 0;
                  final mistakes = <Exercise>[];
                  final recordMap = <int, Map<String, dynamic>>{};

                  for (final ex in list) {
                    final rec = progress.recordFor(ex.progressKey);
                    if (ex.id != null) recordMap[ex.id!] = rec;
                    final attempts = (rec['attempts'] as int?) ?? 0;
                    if (attempts > 0) {
                      answeredCount++;
                      if (rec['lastCorrect'] == true) {
                        correctCount++;
                      } else {
                        reviewCount++;
                        if (rec['lastCorrect'] == false &&
                            ex.options.isNotEmpty && ex.hasAnswer) {
                          mistakes.add(ex);
                        }
                      }
                    }
                  }
                  final accuracy = answeredCount > 0
                      ? ((correctCount / answeredCount) * 100).round()
                      : 0;

                  final normQuery = normalizeText(_query.trim());
                  final filtered = list.where((ex) {
                    if (_difficultyFilter != null &&
                        ex.difficulty.clamp(0, 2) != _difficultyFilter) {
                      return false;
                    }
                    if (_statusFilter != _ExerciseStatusFilter.all) {
                      final rec = ex.id != null ? recordMap[ex.id!] ?? progress.recordFor(ex.progressKey) : progress.recordFor(ex.progressKey);
                      final attempts = (rec['attempts'] as int?) ?? 0;
                      final lastCorrect = rec['lastCorrect'] as bool?;
                      final match = switch (_statusFilter) {
                        _ExerciseStatusFilter.all => true,
                        _ExerciseStatusFilter.correct => attempts > 0 && lastCorrect == true,
                        _ExerciseStatusFilter.review => attempts > 0 && lastCorrect == false,
                        _ExerciseStatusFilter.pending => attempts == 0,
                      };
                      if (!match) return false;
                    }
                    return _matchesSearch(ex, normQuery);
                  }).toList();

                  // Na visualização geral com Memória Muscular, separa colocando os para praticar (resetados) no topo e os dominados agrupados
                  if (muscleMemory && _statusFilter == _ExerciseStatusFilter.all) {
                    filtered.sort((a, b) {
                      final aRec = a.id != null ? recordMap[a.id!] : null;
                      final bRec = b.id != null ? recordMap[b.id!] : null;
                      final aRank = aRec?['lastCorrect'] == true ? 1 : 0;
                      final bRank = bRec?['lastCorrect'] == true ? 1 : 0;
                      return aRank.compareTo(bRank);
                    });
                  }

                  final hasGradable = filtered.any(
                    (e) => e.options.isNotEmpty && e.hasAnswer,
                  );

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Summary & Simulado Action Bar
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: colors.outlineVariant.withValues(
                                    alpha: .35,
                                  ),
                                ),
                              ),
                              child: Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      LibraryTag(
                                        'Nível: ${LearningProgress.labels[nextDifficulty]}',
                                        icon: Icons.trending_up_rounded,
                                      ),
                                      LibraryTag(
                                        '$answeredCount/${list.length} respondidos',
                                        icon: Icons.task_alt_rounded,
                                        color: colors.secondary,
                                      ),
                                      if (answeredCount > 0)
                                        LibraryTag(
                                          '$accuracy% de acerto',
                                          icon: Icons.insights_rounded,
                                          color: accuracy >= 70
                                              ? colors.secondary
                                              : colors.tertiary,
                                        ),
                                    ],
                                  ),
                                  FilledButton.tonalIcon(
                                    onPressed: hasGradable
                                        ? () => _startSimulado(
                                            context,
                                            filtered,
                                            scope,
                                          )
                                        : null,
                                    icon: const Icon(
                                      Icons.quiz_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Iniciar Simulado'),
                                  ),
                                  if (mistakes.isNotEmpty)
                                    OutlinedButton.icon(
                                      onPressed: () => _startSimulado(
                                        context, mistakes, scope,
                                      ),
                                      icon: const Icon(Icons.replay_rounded),
                                      label: const Text('Simulado de erros'),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Search + Filter Row
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: (v) =>
                                        setState(() => _query = v),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Buscar por enunciado, alternativa ou tema…',
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        size: 20,
                                      ),
                                      isDense: true,
                                      suffixIcon: _query.isNotEmpty
                                          ? IconButton(
                                              tooltip: 'Limpar busca',
                                              icon: const Icon(
                                                Icons.clear_rounded,
                                                size: 18,
                                              ),
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() => _query = '');
                                              },
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                DropdownButtonHideUnderline(
                                  child: DropdownButton<int?>(
                                    value: _difficultyFilter,
                                    hint: const Text('Dificuldade'),
                                    borderRadius: BorderRadius.circular(12),
                                    onChanged: (v) => setState(
                                      () => _difficultyFilter = v,
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: null,
                                        child: Text('Todas'),
                                      ),
                                      DropdownMenuItem(
                                        value: 0,
                                        child: Text('Fácil'),
                                      ),
                                      DropdownMenuItem(
                                        value: 1,
                                        child: Text('Médio'),
                                      ),
                                      DropdownMenuItem(
                                        value: 2,
                                        child: Text('Difícil'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Card explicativo e seletor da Memória Muscular
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: muscleMemory
                                    ? colors.primaryContainer.withValues(alpha: .22)
                                    : colors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: muscleMemory
                                      ? colors.primary.withValues(alpha: .35)
                                      : colors.outlineVariant.withValues(alpha: .3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    muscleMemory
                                        ? Icons.fitness_center_rounded
                                        : Icons.psychology_outlined,
                                    color: muscleMemory
                                        ? colors.primary
                                        : colors.onSurfaceVariant,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              'Memória Muscular',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                                color: colors.onSurface,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 1.5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: muscleMemory
                                                    ? colors.primary.withValues(alpha: .15)
                                                    : colors.surfaceContainerHighest,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                muscleMemory
                                                    ? 'ATIVA · HISTÓRICO SALVO'
                                                    : 'DESATIVADA · LIMPA AO FECHAR',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: muscleMemory
                                                      ? colors.primary
                                                      : colors.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          muscleMemory
                                              ? 'Acertos salvos e destacados. Erros são resetados para você praticar de novo mantendo o histórico.'
                                              : 'Ao fechar o aplicativo, as opções marcadas são desfeitas. Ative para salvar seus acertos.',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: muscleMemory,
                                    onChanged: (val) async {
                                      await ref
                                          .read(appPreferencesProvider)
                                          .update(muscleMemory: val);
                                      await ref
                                          .read(learningProgressProvider)
                                          .cleanOrResetExerciseSelections(
                                            muscleMemory: val,
                                          );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              val
                                                  ? '🧠 Memória Muscular ativada! Acertos salvos e erros resetados para treino.'
                                                  : 'Memória Muscular desativada: ao fechar o app, as opções serão desmarcadas.',
                                            ),
                                            duration: const Duration(seconds: 3),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  ChoiceChip(
                                    label: Text('Todos (${list.length})'),
                                    selected:
                                        _statusFilter ==
                                        _ExerciseStatusFilter.all,
                                    onSelected: (_) => setState(
                                      () => _statusFilter =
                                          _ExerciseStatusFilter.all,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    avatar: muscleMemory
                                        ? const Icon(Icons.check_circle_rounded, size: 16)
                                        : null,
                                    label: Text(
                                      muscleMemory
                                          ? '🎯 Acertados / Dominados ($correctCount)'
                                          : 'Acertados ($correctCount)',
                                    ),
                                    selected:
                                        _statusFilter ==
                                        _ExerciseStatusFilter.correct,
                                    onSelected: (_) => setState(
                                      () => _statusFilter =
                                          _ExerciseStatusFilter.correct,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    avatar: muscleMemory
                                        ? const Icon(Icons.refresh_rounded, size: 16)
                                        : null,
                                    label: Text(
                                      muscleMemory
                                          ? '🔄 Para Praticar (Resetados: $reviewCount)'
                                          : 'Para revisar ($reviewCount)',
                                    ),
                                    selected:
                                        _statusFilter ==
                                        _ExerciseStatusFilter.review,
                                    onSelected: (_) => setState(
                                      () => _statusFilter =
                                          _ExerciseStatusFilter.review,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    label: Text(
                                      'Pendentes (${list.length - answeredCount})',
                                    ),
                                    selected:
                                        _statusFilter ==
                                        _ExerciseStatusFilter.pending,
                                    onSelected: (_) => setState(
                                      () => _statusFilter =
                                          _ExerciseStatusFilter.pending,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(
                                        'Nenhum exercício corresponde aos filtros atuais.',
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton.icon(
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {
                                            _query = '';
                                            _statusFilter =
                                                _ExerciseStatusFilter.all;
                                            _difficultyFilter = null;
                                          });
                                        },
                                        icon: const Icon(
                                          Icons.filter_alt_off_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Limpar filtros'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(12),
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, i) => ExerciseTile(
                                  key: ValueKey(filtered[i].id),
                                  exercise: filtered[i],
                                  ref: ref,
                                  scope: scope,
                                ),
                              ),
                      ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erro: $e')),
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

class _SimuladoDialog extends StatefulWidget {
  const _SimuladoDialog({
    required this.questions,
    required this.ref,
    required this.scope,
  });

  final List<Exercise> questions;
  final WidgetRef ref;
  final String scope;

  @override
  State<_SimuladoDialog> createState() => _SimuladoDialogState();
}

class _SimuladoDialogState extends State<_SimuladoDialog> {
  late List<Exercise> _deck;
  int _index = 0;
  int? _selectedOption;
  bool _answered = false;
  int _correctTotal = 0;
  final List<Exercise> _missed = [];
  int _elapsedSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _deck = widget.questions.map(Exercise.sanitize).toList();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _index < _deck.length) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _selectOption(int idx) async {
    if (_answered) return;
    final current = _deck[_index];
    final isCorrect = idx == current.correctIndex;
    setState(() {
      _selectedOption = idx;
      _answered = true;
      if (isCorrect) {
        _correctTotal++;
      } else {
        _missed.add(current);
      }
    });
    final progress = widget.ref.read(learningProgressProvider);
    if (progress.ready && progress.error == null) {
      try {
        await progress.record(
          key: materialKey('exercise', current.id, current.createdAt),
          scope: widget.scope,
          correct: isCorrect,
          difficulty: current.difficulty,
          selectedIndex: idx,
        );
      } catch (_) {}
    }
  }

  void _nextQuestion() {
    setState(() {
      _index++;
      _selectedOption = null;
      _answered = false;
    });
  }

  void _retryMissed() {
    setState(() {
      _deck = [..._missed];
      _missed.clear();
      _index = 0;
      _selectedOption = null;
      _answered = false;
      _correctTotal = 0;
      _elapsedSeconds = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final finished = _index >= _deck.length;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 780,
        height: MediaQuery.sizeOf(context).height * .82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
              child: Row(
                children: [
                  Icon(Icons.quiz_outlined, color: colors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      finished
                          ? 'Resultado do Simulado'
                          : 'Simulado · Questão ${_index + 1} de ${_deck.length}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  LibraryTag(
                    _formatTime(_elapsedSeconds),
                    icon: Icons.timer_outlined,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Encerrar simulado',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            LinearProgressIndicator(
              value: _deck.isEmpty
                  ? 1
                  : ((finished ? _deck.length : _index + 1) / _deck.length),
              minHeight: 3,
            ),
            Expanded(
              child: finished
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _correctTotal >= (_deck.length * 0.7).ceil()
                                  ? Icons.emoji_events_rounded
                                  : Icons.fact_check_outlined,
                              size: 56,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Você acertou $_correctTotal de ${_deck.length} questões (${((_correctTotal / _deck.length) * 100).round()}%)',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tempo total: ${_formatTime(_elapsedSeconds)}',
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),
                            const SizedBox(height: 24),
                            Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              alignment: WrapAlignment.center,
                              children: [
                                if (_missed.isNotEmpty)
                                  FilledButton.tonalIcon(
                                    onPressed: _retryMissed,
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: Text(
                                      'Refazer ${_missed.length} errada(s)',
                                    ),
                                  ),
                                FilledButton.icon(
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(Icons.check_rounded),
                                  label: const Text('Concluir'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Builder(
                        builder: (context) {
                          final current = _deck[_index];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (current.subcategory != null) ...[
                                LibraryTag(
                                  current.subcategory!,
                                  color: colors.secondary,
                                ),
                                const SizedBox(height: 10),
                              ],
                              SelectionArea(
                                child: Text(
                                  current.question,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        height: 1.45,
                                      ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              for (var i = 0; i < current.options.length; i++)
                                AnswerOption(
                                  index: i,
                                  text: current.options[i],
                                  selected: _selectedOption == i,
                                  answered: _answered,
                                  correct: i == current.correctIndex,
                                  onTap: _answered
                                      ? null
                                      : () => _selectOption(i),
                                ),
                              if (_answered) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _selectedOption == current.correctIndex
                                            ? 'Resposta correta!'
                                            : 'Incorreto. A alternativa correta é a opção ${current.correctIndex + 1}.',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color:
                                              _selectedOption ==
                                                  current.correctIndex
                                              ? colors.secondary
                                              : colors.error,
                                        ),
                                      ),
                                    ),
                                    FilledButton.icon(
                                      onPressed: _nextQuestion,
                                      icon: Icon(
                                        _index + 1 >= _deck.length
                                            ? Icons.done_all_rounded
                                            : Icons.arrow_forward_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        _index + 1 >= _deck.length
                                            ? 'Ver resultado'
                                            : 'Próxima questão',
                                      ),
                                    ),
                                  ],
                                ),
                                if (current.explanation != null &&
                                    current.explanation!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: colors.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: colors.outlineVariant.withValues(
                                          alpha: .4,
                                        ),
                                      ),
                                    ),
                                    child: SelectionArea(
                                      child: Text(
                                        current.explanation!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(height: 1.5),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
