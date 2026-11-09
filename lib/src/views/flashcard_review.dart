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
    final finished = _pending.isEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Sessão de revisão')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                '$_remembered de ${widget.cards.length} cartões concluídos',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: widget.cards.isEmpty
                    ? 1
                    : _remembered / widget.cards.length,
                semanticsLabel: 'Progresso da revisão',
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: finished
                        ? [
                            Icon(
                              Icons.task_alt,
                              size: 56,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Revisão concluída!',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '$_remembered cartões revisados · $_repetitions repetições\n'
                              '$_rememberedOnFirstTry de ${widget.cards.length} lembrados na primeira tentativa',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Voltar à biblioteca'),
                            ),
                          ]
                        : [
                            DifficultyBadge(
                              difficulty: _pending.first.difficulty,
                            ),
                            Text(
                              'TENTE LEMBRAR',
                              style: TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _pending.first.question,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 24),
                            if (!_revealed) ...[
                              TextField(
                                controller: _attempt,
                                maxLines: 4,
                                minLines: 1,
                                decoration: const InputDecoration(
                                  labelText: 'Sua resposta (opcional)',
                                ),
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () =>
                                    setState(() => _revealed = true),
                                icon: const Icon(Icons.visibility_outlined),
                                label: const Text('Revelar resposta'),
                              ),
                            ] else ...[
                              if (_attempt.text.trim().isNotEmpty) ...[
                                Text(
                                  'Sua resposta',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                SelectableText(_attempt.text.trim()),
                                const SizedBox(height: 12),
                                Text(
                                  'Resposta do cartão',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ],
                              const Divider(),
                              SelectableText(
                                _pending.first.answer,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              if (_pending.first.sourceUrl != null) ...[
                                const SizedBox(height: 12),
                                SelectableText(
                                  'Fonte: ${_pending.first.sourceUrl}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: 24),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed:
                                        _saving ||
                                            !progress.ready ||
                                            progress.error != null
                                        ? null
                                        : () => _answer(false),
                                    icon: const Icon(Icons.replay),
                                    label: const Text('Revisar novamente'),
                                  ),
                                  FilledButton.icon(
                                    onPressed:
                                        _saving ||
                                            !progress.ready ||
                                            progress.error != null
                                        ? null
                                        : () => _answer(true),
                                    icon: const Icon(Icons.check),
                                    label: const Text('Lembrei'),
                                  ),
                                ],
                              ),
                            ],
                          ],
                  ),
                ),
              ),
              if (progress.error != null) Text(progress.error!),
              if (!finished) ...[
                const SizedBox(height: 16),
                const Text(
                  'Os cartões marcados para revisar novamente voltam ao final da fila. Cada resposta é salva no histórico para consulta posterior.',
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
