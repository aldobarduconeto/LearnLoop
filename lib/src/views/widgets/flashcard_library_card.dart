import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/flashcard.dart';
import '../../services/learning_progress.dart';
import 'library_widgets.dart';

class FlashcardLibraryCard extends StatelessWidget {
  const FlashcardLibraryCard({
    super.key,
    required this.card,
    required this.record,
    required this.revealed,
    required this.onReveal,
    required this.onDelete,
    this.history = false,
    this.reduceMotion = false,
  });
  final Flashcard card;
  final Map<String, dynamic> record;
  final bool revealed, history, reduceMotion;
  final VoidCallback onReveal, onDelete;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final completed = record['completed'] == true;
    final date = DateTime.tryParse(
      record['lastAt'] as String? ?? '',
    )?.toLocal();
    return LibraryCard(
      accent: revealed ? colors.secondary : colors.primary,
      onTap: history ? null : onReveal,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                LibraryEmblem(
                  icon: Icons.style_outlined,
                  color: colors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Flashcard',
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        completed ? 'Conceito revisado' : 'Treine sua memória',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Excluir flashcard',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                LibraryTag(
                  LearningProgress.labels[card.difficulty.clamp(0, 2)],
                  icon: Icons.signal_cellular_alt_rounded,
                ),
                if (record.isNotEmpty)
                  LibraryTag(
                    completed ? 'Concluído' : 'Em revisão',
                    icon: completed
                        ? Icons.check_circle_outline
                        : Icons.history,
                    color: completed ? colors.secondary : colors.tertiary,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              card.question,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 16),
            AnimatedSize(
              duration: Duration(milliseconds: reduceMotion ? 0 : 220),
              alignment: Alignment.topCenter,
              child: revealed
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: colors.secondary.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colors.secondary.withValues(alpha: .16),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Resposta',
                            style: TextStyle(
                              color: colors.secondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SelectableText(
                            card.answer,
                            style: Theme.of(
                              context,
                            ).textTheme.bodyLarge?.copyWith(height: 1.6),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            if (date != null) ...[
              const SizedBox(height: 14),
              Text(
                '${record['attempts'] ?? 0} revisões · ${record['repetitions'] ?? 0} repetições\nÚltima revisão em ${DateFormat('dd/MM/yyyy · HH:mm').format(date)}',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!history)
                  FilledButton.tonalIcon(
                    onPressed: onReveal,
                    icon: Icon(
                      revealed
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    label: Text(
                      revealed ? 'Ocultar resposta' : 'Revelar resposta',
                    ),
                  )
                else
                  const LibraryTag(
                    'Resposta salva',
                    icon: Icons.bookmark_outline,
                  ),
                if (card.sourceUrl != null)
                  TextButton.icon(
                    onPressed: () async {
                      final uri = Uri.tryParse(card.sourceUrl!);
                      try {
                        if (uri == null ||
                            !const ['https', 'http'].contains(uri.scheme) ||
                            !await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            ))
                          throw StateError('link');
                      } catch (_) {
                        if (context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Não foi possível abrir a fonte.'),
                            ),
                          );
                      }
                    },
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Ver fonte'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
