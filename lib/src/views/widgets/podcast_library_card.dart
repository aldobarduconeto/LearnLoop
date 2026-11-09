import 'package:flutter/material.dart';
import '../../models/podcast_episode.dart';
import 'library_widgets.dart';

class PodcastLibraryCard extends StatelessWidget {
  const PodcastLibraryCard({
    super.key,
    required this.episode,
    required this.saved,
    required this.onPlay,
    required this.onSource,
    required this.onSave,
    required this.onDelete,
    this.busy = false,
  });
  final PodcastEpisode episode;
  final bool saved, busy;
  final VoidCallback onPlay, onSource, onSave, onDelete;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LibraryCard(
      accent: colors.secondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colors.secondary.withValues(alpha: .18),
                  colors.primary.withValues(alpha: .08),
                ],
              ),
            ),
            child: Row(
              children: [
                LibraryEmblem(
                  icon: Icons.graphic_eq_rounded,
                  color: colors.secondary,
                  size: 56,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Podcast',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: .3,
                          fontWeight: FontWeight.w800,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        episode.show,
                        style: Theme.of(context).textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (saved)
                  IconButton(
                    tooltip: 'Remover da biblioteca',
                    onPressed: busy ? null : onDelete,
                    icon: const Icon(Icons.bookmark_remove_outlined),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  episode.title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(height: 1.45),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    LibraryTag(
                      episode.language,
                      icon: Icons.language_rounded,
                      color: colors.secondary,
                    ),
                    LibraryTag(
                      saved ? 'Na sua biblioteca' : 'Descoberta',
                      icon: saved
                          ? Icons.bookmark_outline
                          : Icons.explore_outlined,
                    ),
                  ],
                ),
                if (episode.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      episode.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        height: 1.6,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: onPlay,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Ouvir episódio'),
                    ),
                    if (!saved)
                      OutlinedButton.icon(
                        onPressed: busy ? null : onSave,
                        icon: const Icon(Icons.bookmark_add_outlined),
                        label: const Text('Salvar'),
                      ),
                    TextButton.icon(
                      onPressed: onSource,
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('Ver original'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
