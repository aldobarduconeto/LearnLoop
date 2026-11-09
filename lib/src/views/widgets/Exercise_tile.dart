// ignore_for_file: file_names
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/exercise.dart';
import '../../providers.dart';
import '../../services/learning_progress.dart';
import '../../services/app_preferences.dart';
import '../../services/local_ai_service.dart';
import 'library_widgets.dart';

class ExerciseTile extends StatefulWidget {
  const ExerciseTile({
    super.key,
    required this.exercise,
    required this.ref,
    required this.scope,
  });

  final Exercise exercise;
  final WidgetRef ref;
  final String scope;

  @override
  State<ExerciseTile> createState() => _ExerciseTileState();
}

class _ExerciseTileState extends State<ExerciseTile> {
  late Exercise _sanitized;
  int? _selectedIndex;
  bool _answered = false;
  bool _showOpenAnswer = false;
  bool _saving = false;
  bool _solvingWithAi = false;
  String? _hydratedKey;

  Future<void> _solveWithAi() async {
    if (_solvingWithAi) return;
    setState(() => _solvingWithAi = true);
    try {
      final solution = await LocalAiService.instance.solveExercise(
        question: _sanitized.question,
        options: _sanitized.options,
        subcategory: _sanitized.subcategory,
        categoryId: _sanitized.categoryId,
      );
      if (!mounted) return;
      final updated = Exercise(
        id: _sanitized.id,
        difficulty: _sanitized.difficulty,
        question: _sanitized.question,
        options: _sanitized.options,
        correctIndex: solution.correctIndex,
        explanation: solution.explanation,
        createdAt: _sanitized.createdAt,
        sourceUrl: _sanitized.sourceUrl,
        categoryId: _sanitized.categoryId,
        subcategory: _sanitized.subcategory,
      );
      if (_sanitized.id != null) {
        await widget.ref.read(appStoreProvider).update(
              'exercises',
              _sanitized.id!,
              updated.toMap(),
            );
        await refreshLibrary(widget.ref, 'exercises');
      }
      setState(() {
        _sanitized = updated;
        _solvingWithAi = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '🔒 Gabarito e resolução técnica processados 100% localmente no aparelho pela IA local instalada!',
            ),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _solvingWithAi = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível resolver com IA: $e')),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _sanitized = Exercise.sanitize(widget.exercise);
  }

  @override
  void didUpdateWidget(covariant ExerciseTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise != widget.exercise) {
      _sanitized = Exercise.sanitize(widget.exercise);
    }
  }

  Future<void> _delete() async {
    final id = widget.exercise.id;
    if (id == null) return;
    await widget.ref.read(appStoreProvider).delete('exercises', id);
    await refreshLibrary(widget.ref, 'exercises');
  }

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: _sanitized.toClipboardText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Questão copiada para a área de transferência.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ex = _sanitized;
    final isOpen = ex.options.isEmpty;
    final key = materialKey('exercise', ex.id, ex.createdAt);
    final isReady = widget.ref.watch(learningProgressProvider.select((p) => p.ready));
    final stats = widget.ref.watch(learningProgressProvider.select((p) => p.exerciseStats(key)));
    final muscleMemory = widget.ref.watch(appPreferencesProvider.select((p) => p.muscleMemory));

    if (isReady && _hydratedKey != key) {
      _hydratedKey = key;
      if (stats.selectedIndex is int && ex.hasAnswer) {
        _selectedIndex = stats.selectedIndex;
        _answered = true;
      } else {
        _selectedIndex = null;
        _answered = false;
      }
    }

    final colors = Theme.of(context).colorScheme;
    final difficultyLabel =
        LearningProgress.labels[ex.difficulty.clamp(0, 2)];

    return RepaintBoundary(
      child: LibraryCard(
        child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            LibraryTag(
                              difficultyLabel,
                              icon: Icons.signal_cellular_alt_rounded,
                            ),
                            if (ex.subcategory != null &&
                                ex.subcategory!.trim().isNotEmpty)
                              LibraryTag(
                                ex.subcategory!,
                                color: colors.secondary,
                              ),
                            if (muscleMemory && stats.attempts > 0) ...[
                              LibraryTag(
                                '${stats.correctCount} acertos · ${stats.wrongCount} erros',
                                icon: Icons.history_rounded,
                                color: stats.lastCorrect == true
                                    ? colors.secondary
                                    : colors.tertiary,
                              ),
                              if (stats.lastCorrect == true)
                                LibraryTag(
                                  '🎯 Dominado',
                                  color: colors.secondary,
                                )
                              else
                                LibraryTag(
                                  '🔄 Resetado para novo treino',
                                  color: colors.tertiary,
                                ),
                            ],
                          ],
                        ),
                      ),
                      SelectionArea(
                        child: Text(
                          ex.question,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                height: 1.45,
                              ),
                        ),
                      ),
                      if (!isOpen && !ex.hasAnswer) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: .07),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: colors.primary.withValues(alpha: .28),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 18,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Gabarito não fornecido pela fonte original.',
                                      style: TextStyle(
                                        color: colors.onSurface,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'A IA local instalada analisa os conceitos da questão para formular a resposta correta e a explicação técnica, com processamento 100% no hardware deste aparelho (offline, sem internet).',
                                style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 10),
                              FilledButton.tonalIcon(
                                onPressed: _solvingWithAi ? null : _solveWithAi,
                                icon: _solvingWithAi
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.psychology_rounded,
                                        size: 18,
                                      ),
                                label: Text(
                                  _solvingWithAi
                                      ? 'IA formulando resolução técnica…'
                                      : 'Resolver com IA (gerar gabarito e explicação técnica)',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copiar questão',
                  icon: Icon(
                    Icons.copy_rounded,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  onPressed: _copyToClipboard,
                ),
                IconButton(
                  tooltip: 'Excluir exercício',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: colors.onSurfaceVariant,
                  ),
                  onPressed: _delete,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (isOpen) ...[
              if (ex.explanation != null && ex.explanation!.trim().isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => setState(
                        () => _showOpenAnswer = !_showOpenAnswer,
                      ),
                      icon: Icon(
                        _showOpenAnswer
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                      ),
                      label: Text(
                        _showOpenAnswer
                            ? 'Ocultar resolução'
                            : 'Ver resolução da fonte',
                      ),
                    ),
                    if (_showOpenAnswer) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(alpha: .4),
                          ),
                        ),
                        child: SelectionArea(
                          child: Text(
                            ex.explanation!,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(height: 1.5),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
            ] else ...[
              for (var idx = 0; idx < ex.options.length; idx++)
                AnswerOption(
                  index: idx,
                  text: ex.options[idx],
                  selected: _selectedIndex == idx,
                  answered: _answered,
                  correct: ex.hasAnswer
                      ? idx == ex.correctIndex
                      : _selectedIndex == idx,
                  onTap: _saving || (_answered && ex.hasAnswer)
                      ? null
                      : () async {
                          if (!ex.hasAnswer) {
                            setState(() {
                              _selectedIndex = idx;
                              _answered = true;
                            });
                            return;
                          }
                          final isCorrect = idx == ex.correctIndex;
                          setState(() {
                            _selectedIndex = idx;
                            _answered = true;
                            _saving = true;
                          });
                          try {
                            final prog = widget.ref.read(learningProgressProvider);
                            if (prog.ready && prog.error == null) {
                              final promoted = await prog.record(
                                key: key,
                                scope: widget.scope,
                                correct: isCorrect,
                                difficulty: ex.difficulty,
                                selectedIndex: idx,
                                muscleMemory: muscleMemory,
                              );
                              if (promoted && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Parabéns! Você avançou o nível de prática neste tema.',
                                    ),
                                  ),
                                );
                              }
                            }
                          } catch (_) {
                            // Keep UI selection active even if local persistence fails.
                          } finally {
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                ),
              if (_answered) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ex.hasAnswer
                          ? Text(
                              _selectedIndex == ex.correctIndex
                                  ? (muscleMemory
                                      ? 'Correto! Alternativa ${ex.correctIndex + 1} fixada na memória muscular.'
                                      : 'Correto! Alternativa ${ex.correctIndex + 1} confirmada.')
                                  : (muscleMemory
                                      ? 'Incorreto. A correta é a opção ${ex.correctIndex + 1}. Questão resetada para novo treino!'
                                      : 'Incorreto. A alternativa correta é a opção ${ex.correctIndex + 1}.'),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _selectedIndex == ex.correctIndex
                                    ? colors.secondary
                                    : colors.error,
                              ),
                            )
                          : Text(
                              'Alternativa ${(_selectedIndex ?? 0) + 1} selecionada.',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: colors.secondary,
                              ),
                            ),
                    ),
                    TextButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              setState(() {
                                _selectedIndex = null;
                                _answered = false;
                              });
                              await widget.ref.read(learningProgressProvider).resetExerciseSelection(key);
                            },
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Tentar novamente'),
                    ),
                  ],
                ),
                if (!muscleMemory)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () async {
                        await widget.ref.read(appPreferencesProvider).update(muscleMemory: true);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                '🧠 Memória Muscular ativada! Suas respostas agora ficam salvas entre sessões.',
                              ),
                            ),
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest.withValues(alpha: .5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(alpha: .3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.psychology_outlined, size: 15, color: colors.primary),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Opção temporária (será desmarcada ao fechar o app). Toque para ativar a Memória Muscular.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: colors.primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (ex.explanation != null &&
                    ex.explanation!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.outlineVariant.withValues(alpha: .4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Resolução / Comentário',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.primary,
                              ),
                        ),
                        const SizedBox(height: 6),
                        SelectionArea(
                          child: Text(
                            ex.explanation!,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
            if (ex.sourceUrl != null && ex.sourceUrl!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    final uri = Uri.tryParse(ex.sourceUrl!);
                    if (uri != null) {
                      launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text(
                    'Fonte original',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ],
          ),
        ),
      ),
    );
  }
}
