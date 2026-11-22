import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/achievement_stats.dart';
import '../providers.dart';
import '../services/learning_progress.dart';
import 'statistics_page.dart';

class Levels extends ConsumerWidget {
  const Levels({super.key});
  Widget _card(BuildContext context, Widget child) => Card(
    child: Padding(padding: const EdgeInsets.all(22), child: child),
  );
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(learningProgressProvider);
    if (!progress.ready) {
      return const Center(child: CircularProgressIndicator());
    }
    if (progress.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(progress.error!),
        ),
      );
    }
    final stats = progress.achievements;
    final flows = ref.watch(studyFlowsProvider).asData?.value.length;
    final colors = Theme.of(context).colorScheme;
    final totalLevels = AchievementStats.titles.length;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _card(
                  context,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFFF59E0B).withValues(alpha: 0.25),
                                  colors.primary.withValues(alpha: 0.20),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.workspace_premium_rounded,
                              size: 30,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Nível ${stats.level} · ${stats.title}',
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${stats.xp} XP conquistados · faltam ${stats.remaining} XP para o nível ${stats.level + 1} (${AchievementStats.titleFor(stats.level + 1)})',
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: stats.fraction,
                          minHeight: 8,
                          semanticsLabel: 'Progresso para o próximo nível',
                          semanticsValue: '${(stats.fraction * 100).round()}%',
                          backgroundColor: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar: const Text('🔥', style: TextStyle(fontSize: 14)),
                            label: Text(
                              '${stats.streak} dias seguidos',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Chip(
                            avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                            label: Text(
                              '${stats.studyDays} dias de estudo',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Chip(
                            avatar: const Icon(Icons.folder_outlined, size: 16),
                            label: Text(
                              '${flows ?? '…'} trilhas ativas',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FilledButton.tonalIcon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StatisticsPage(),
                          ),
                        ),
                        icon: const Icon(Icons.insights_rounded, size: 18),
                        label: const Text(
                          'Ver Estatísticas do Período & Diagnóstico IA',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _card(
                  context,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Seu objetivo de hoje',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${stats.todayItems} de ${AchievementStats.dailyGoal} itens distintos praticados',
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: (stats.todayItems / AchievementStats.dailyGoal)
                            .clamp(0, 1),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Uma resposta já conta como dia de estudo e garante o bônus diário. Concluir a meta de cinco itens distintos concede mais 20 XP no dia.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _card(
                  context,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Como ganhar XP',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.fact_check_outlined),
                        title: Text('Primeiro acerto de um exercício'),
                        trailing: Text('+20 XP'),
                      ),
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.style_outlined),
                        title: Text('Primeiro “Lembrei” em um flashcard'),
                        trailing: Text('+10 XP'),
                      ),
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.today_outlined),
                        title: Text(
                          'Primeira resposta do dia, certa ou errada',
                        ),
                        trailing: Text('+10 XP'),
                      ),
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.add_chart_outlined),
                        title: Text(
                          'Salvar um tema novo em um StudyFlow com material',
                        ),
                        trailing: Text('+25 XP'),
                      ),
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.flag_outlined),
                        title: Text('Praticar cinco itens distintos no dia'),
                        trailing: Text('+20 XP'),
                      ),
                      const Text(
                        'O bônus de StudyFlow vale para os três primeiros temas novos de cada dia. O tema considera categoria, subcategoria e foco. Renomear ou recriar o mesmo tema não gera outro bônus. Fluxos vazios não pontuam.',
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Repetir um item já concluído não dá XP extra, mas ajuda na revisão. Você não perde XP ao errar, ao interromper a sequência ou ao excluir um fluxo. Todos os recursos e a criação de StudyFlows ficam disponíveis em qualquer nível.',
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Até agora: ${stats.completedExercises} exercícios concluídos, ${stats.completedFlashcards} flashcards lembrados e ${stats.rewardedFlows} bônus por novos temas.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _card(
                  context,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sua trilha de níveis (Progressão Exponencial)',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'O XP necessário cresce proporcional e exponencialmente até o nível 50 (+15% a cada novo nível: (100 / 0,15) × (1,15^(N − 1) − 1) XP), com 50 patamares de evolução até Lenda Suprema do Conhecimento.',
                      ),
                      const SizedBox(height: 12),
                      for (final level in {
                        ...List.generate(totalLevels, (i) => i + 1),
                        if (stats.level > totalLevels) stats.level,
                        if (stats.level >= totalLevels) stats.level + 1,
                      }.toList()..sort())
                        Builder(
                          builder: (context) {
                            final reqXp = AchievementStats.threshold(level);
                            final prevXp = level > 1
                                ? AchievementStats.threshold(level - 1)
                                : 0;
                            final deltaXp = reqXp - prevXp;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                level <= stats.level
                                    ? Icons.verified
                                    : Icons.radio_button_unchecked,
                                color: level <= stats.level
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                              title: Text(
                                'Nível $level · ${AchievementStats.titleFor(level)}',
                              ),
                              subtitle: Text(
                                level == 1
                                    ? '0 XP inicial'
                                    : '$reqXp XP no total (+$deltaXp XP neste nível)',
                              ),
                              trailing: level == stats.level
                                  ? const Chip(label: Text('Você está aqui'))
                                  : null,
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _card(
                  context,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Conquistas de estudo',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final milestone in [1, 3, 5, 10, 20])
                            Chip(
                              avatar: Icon(
                                stats.exploredTopics >= milestone
                                    ? Icons.check_circle
                                    : Icons.flag_outlined,
                                size: 18,
                              ),
                              label: Text('$milestone temas explorados'),
                            ),
                          for (final daysMilestone in [7, 14, 30])
                            Chip(
                              avatar: Icon(
                                stats.longestStreak >= daysMilestone
                                    ? Icons.check_circle
                                    : Icons.local_fire_department_outlined,
                                size: 18,
                              ),
                              label: Text('$daysMilestone dias seguidos'),
                            ),
                          for (final itemsMilestone in [50, 150, 500])
                            Chip(
                              avatar: Icon(
                                stats.completedExercises +
                                            stats.completedFlashcards >=
                                        itemsMilestone
                                    ? Icons.check_circle
                                    : Icons.school_outlined,
                                size: 18,
                              ),
                              label: Text('$itemsMilestone itens concluídos'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'As conquistas mostram marcos da sua jornada e não adicionam XP ao total.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
