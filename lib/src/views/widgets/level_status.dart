import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/learning_progress.dart';

class LevelStatus extends ConsumerWidget {
  const LevelStatus({super.key, required this.onTap, this.compact = false});
  final VoidCallback onTap;
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final status = ref.watch(
      learningProgressProvider.select(
        (p) => (
          ready: p.ready,
          level: p.achievements.level,
          xp: p.achievements.xp,
          fraction: p.achievements.fraction,
          title: p.achievements.title,
          remaining: p.achievements.remaining,
          today: p.achievements.todayItems,
          streak: p.achievements.streak,
          failed: p.error != null,
        ),
      ),
    );
    if (compact) {
      final label = !status.ready
          ? 'Carregando...'
          : status.failed
          ? 'Níveis'
          : 'Nv. ${status.level} · ${status.xp} XP';
      return Tooltip(
        message: status.ready && !status.failed
            ? 'Nível ${status.level} · ${status.xp} XP. Ver níveis e pontuação'
            : '$label. Ver níveis e pontuação',
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(
            Icons.workspace_premium_outlined,
            size: 18,
            color: colors.primary,
          ),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
      );
    }

    // Sidebar / expanded layout.
    final ready = status.ready && !status.failed;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: .4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.workspace_premium_outlined,
                  size: 20,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ready
                        ? 'Nível ${status.level} · ${status.title}'
                        : status.failed
                        ? 'Níveis indisponíveis'
                        : 'Carregando nível',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
            if (ready) ...[
              const SizedBox(height: 6),
              Text(
                'Hoje: ${status.today}/5 itens · Sequência: ${status.streak} dias',
                style: TextStyle(fontSize: 12.5, color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: status.fraction,
                  minHeight: 5,
                  backgroundColor: colors.outlineVariant.withValues(alpha: .25),
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${status.xp} XP · faltam ${status.remaining} XP para o nível ${status.level + 1}',
                style: TextStyle(
                  fontSize: 12,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
