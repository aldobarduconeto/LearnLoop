import 'dart:collection';

import 'package:flutter/material.dart';
import '../models/flashcard.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/learning_progress.dart';
import 'widgets/difficulty_badge.dart';

/// A session owns a snapshot so library refreshes cannot change its queue.
class FlashcardReview extends ConsumerStatefulWidget {
  const FlashcardReview({
    super.key,
    required this.cards,
    this.scope = 'flashcards:all',
    this.shuffle = true,
  });
  final String scope;
  final bool shuffle;
  final List<Flashcard> cards;

  @override
  ConsumerState<FlashcardReview> createState() => _FlashcardReviewState();
}

class _FlashcardReviewState extends ConsumerState<FlashcardReview> {
  late final Queue<Flashcard> _pending = _initialQueue();

  Queue<Flashcard> _initialQueue() {
    final cards = List.of(widget.cards);
    if (widget.shuffle) cards.shuffle();
    return Queue.of(cards);
  }

  final _attempt = TextEditingController();
  bool _revealed = false;

  @override
  void dispose() {
    _attempt.dispose();
    super.dispose();
  }

  int _remembered = 0;
  int _repetitions = 0;
  int _rememberedOnFirstTry = 0;
  final _retried = <Flashcard>{};

  bool _saving = false;
  Future<void> _answer(bool remembered) async {
    if (_saving) return;
    setState(() => _saving = true);
    final card = _pending.first;
    try {
      final promoted = await ref
          .read(learningProgressProvider)
          .record(
            key: materialKey('flashcards', card.id, card.createdAt),
            scope: widget.scope,
            correct: remembered,
            difficulty: card.difficulty,
          );
      if (!mounted) return;
      setState(() {
        _pending.removeFirst();
        if (remembered) {
          _remembered++;
          if (!_retried.contains(card)) _rememberedOnFirstTry++;
        } else {
          _retried.add(card);
          _pending.addLast(card);
          _repetitions++;
        }
        _attempt.clear();
        _revealed = false;
      });
      if (promoted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Nível elevado! Os próximos materiais gerados terão maior dificuldade.',
            ),
          ),
        );
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível salvar a revisão. Tente novamente.',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(learningProgressProvider);
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final finished = _pending.isEmpty;
    final total = widget.cards.length;
    final progressFraction = total == 0 ? 1.0 : (_remembered / total).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sessão de revisão'),
        centerTitle: false,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            children: [
              // Progress header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: dark ? 0.3 : 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$_remembered de $total cartões concluídos',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          '${(progressFraction * 100).toInt()}%',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progressFraction,
                        minHeight: 6,
                        backgroundColor:
                            colors.surfaceContainerHighest.withValues(alpha: 0.5),
                        valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Main Flashcard
              Card(
                elevation: dark ? 0 : 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: dark ? 0.35 : 0.6),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            colors.primary,
                            const Color(0xFF8B5CF6),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: finished
                            ? [
                                Container(
                                  width: 64,
                                  height: 64,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: colors.secondary.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.task_alt_rounded,
                                    size: 38,
                                    color: colors.secondary,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'Revisão concluída!',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  '$_remembered cartões revisados · $_repetitions repetições\n'
                                  '$_rememberedOnFirstTry de $total lembrados na primeira tentativa',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    height: 1.5,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Voltar à biblioteca'),
                                ),
                              ]
                            : [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    DifficultyBadge(
                                      difficulty: _pending.first.difficulty,
                                      compact: true,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.primary.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'TENTE LEMBRAR',
                                        style: TextStyle(
                                          color: colors.primary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                SelectableText(
                                  _pending.first.question,
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        height: 1.4,
                                      ),
                                ),
                                const SizedBox(height: 24),
                                if (!_revealed) ...[
                                  TextField(
                                    controller: _attempt,
                                    maxLines: 3,
                                    minLines: 1,
                                    decoration: const InputDecoration(
                                      labelText: 'Sua resposta mental ou escrita (opcional)',
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton.icon(
                                    onPressed: () =>
                                        setState(() => _revealed = true),
                                    icon: const Icon(Icons.visibility_rounded, size: 18),
                                    label: const Text('Revelar resposta do cartão'),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                  ),
                                ] else ...[
                                  if (_attempt.text.trim().isNotEmpty) ...[
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: colors.surfaceContainerLow,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'SUA RESPOSTA:',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          SelectableText(
                                            _attempt.text.trim(),
                                            style: const TextStyle(fontSize: 14),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: colors.secondaryContainer.withValues(
                                        alpha: dark ? 0.20 : 0.35,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: colors.secondary.withValues(
                                          alpha: dark ? 0.4 : 0.3,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.check_circle_outline_rounded,
                                              size: 16,
                                              color: colors.secondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'RESPOSTA OFICIAL',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: colors.secondary,
                                                letterSpacing: 0.6,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        SelectableText(
                                          _pending.first.answer,
                                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.w600,
                                                height: 1.5,
                                              ),
                                        ),
                                        if (_pending.first.sourceUrl != null) ...[
                                          const SizedBox(height: 10),
                                          SelectableText(
                                            'Fonte: ${_pending.first.sourceUrl}',
                                            style: TextStyle(
                                              color: colors.onSurfaceVariant,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _saving ||
                                                  !progress.ready ||
                                                  progress.error != null
                                              ? null
                                              : () => _answer(false),
                                          icon: const Icon(Icons.replay_rounded, size: 18),
                                          label: const Text('Revisar de novo'),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(vertical: 14),
                                            side: BorderSide(
                                              color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                                            ),
                                            foregroundColor: const Color(0xFFF59E0B),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: FilledButton.icon(
                                          onPressed: _saving ||
                                                  !progress.ready ||
                                                  progress.error != null
                                              ? null
                                              : () => _answer(true),
                                          icon: const Icon(Icons.check_rounded, size: 18),
                                          label: const Text('Acertei!'),
                                          style: FilledButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(vertical: 14),
                                            backgroundColor: colors.secondary,
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                      ),
                    ),
                  ],
                ),
              ),
              if (progress.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    progress.error!,
                    style: TextStyle(color: colors.error, fontSize: 12),
                  ),
                ),
              if (!finished) ...[
                const SizedBox(height: 16),
                Text(
                  '💡 Cartões marcados para repetir voltam ao final da fila para reforço espaçado.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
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
