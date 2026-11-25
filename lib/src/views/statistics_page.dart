import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/period_stats.dart';
import '../models/study_flow.dart';
import '../providers.dart';
import '../services/tutor_results.dart';
import '../services/app_settings.dart';
import '../services/learning_progress.dart';
import '../services/local_ai_service.dart';
import 'settings.dart';
import 'widgets/library_widgets.dart';

class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key, this.showAppBar = true});
  final bool showAppBar;

  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  static const _weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
  PeriodRange _selectedRange = PeriodRange.week;
  String _scope = 'all';
  String _scopeLabel = 'Tudo';

  String get _reportKey => 'ai_perf_report_${_selectedRange.name}'
      '${_scope == 'all' ? '' : '_${Uri.encodeComponent(_scope)}'}';

  bool _generatingAiReport = false;
  String? _savedAiReport;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSavedReport();
  }

  Future<void> _loadSavedReport() async {
    try {
      final key = _reportKey;
      final prefs = await AppSettings.getInstance();
      final report = prefs.getString(key);
      if (mounted && key == _reportKey) {
        setState(() => _savedAiReport = report);
      }
    } catch (_) {}
  }

  Future<void> _changeRange(PeriodRange range) async {
    setState(() {
      _selectedRange = range;
      _error = null;
      _savedAiReport = null;
    });
    await _loadSavedReport();
  }

  Future<void> _generateAiReport(PeriodStats stats, String tutorSummary) async {
    if (_generatingAiReport) return;
    final key = _reportKey;
    final label = _scopeLabel;
    setState(() {
      _generatingAiReport = true;
      _error = null;
    });

    try {
      // ignore: unused_local_variable
    final ai = LocalAiService.instance;
      final analysis = await ai.generatePerformanceReport(
        periodLabel: '${stats.range.label} · $label',
        tutorSummary: tutorSummary,
        periodDays: stats.totalPeriodDays,
        totalExercises: stats.exercisesAnswered,
        correctExercises: stats.exercisesCorrect,
        wrongExercises: stats.exercisesWrong,
        accuracy: stats.accuracy,
        flashcardsReviewed: stats.flashcardsReviewed,
        activeStudyDays: stats.activeStudyDays,
        totalXp: stats.totalXp,
        topStrengths: stats.topStrengths,
        needsImprovement: stats.needsImprovement,
      );

      final prefs = await AppSettings.getInstance();
      final report = '## Atividades do tutor\n\n$tutorSummary\n\n$analysis';
      await prefs.setString(key, report);

      if (mounted) {
        setState(() {
          if (key == _reportKey) _savedAiReport = report;
          _generatingAiReport = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✨ Diagnóstico pedagógico gerado e salvo no dispositivo!'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _generatingAiReport = false;
          if (key == _reportKey) {
            _error = 'Não foi possível gerar o diagnóstico da IA: $e';
          }
        });
      }
    }
  }

  String _tutorSummary(List<TutorResult> results) {
    final graded = results.where((result) => result.score != null).toList();
    final submitted = results.where((result) => result.submitted).length;
    final average = graded.isEmpty
        ? 'sem notas'
        : '${(graded.fold(0, (sum, result) => sum + result.score!) / graded.length).toStringAsFixed(1)}/10';
    return '${results.length - submitted} atividades geradas · '
        '$submitted respostas enviadas · ${graded.length} avaliadas · '
        'média $average';
  }

  Future<void> _copyReport() async {
    if (_savedAiReport == null) return;
    await Clipboard.setData(ClipboardData(text: _savedAiReport!));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Relatório copiado para a área de transferência.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _metricCard({
    required BuildContext context,
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: dark ? .35 : .6),
        ),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: dark ? .18 : .12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: color.withValues(alpha: dark ? .35 : .25),
                  ),
                ),
                child: Icon(icon, size: 19, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11.5, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityChart(PeriodStats stats, BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final activity = stats.dailyActivity;
    final daysCount = math.min(stats.totalPeriodDays, 14);

    // Gera os últimos dias para a visualização
    final now = DateTime.now();
    final recentDays = List.generate(daysCount, (i) {
      final d = now.subtract(Duration(days: (daysCount - 1) - i));
      final key = '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      return (date: d, key: key, count: activity[key] ?? 0);
    });

    final maxCount = recentDays.fold<int>(1, (max, e) => math.max(max, e.count));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Atividade Diária Recente (${recentDays.length} dias)',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              LibraryTag(
                '${stats.activeStudyDays} dias com prática',
                icon: Icons.calendar_today_rounded,
                color: colors.primary,
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 110,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: recentDays.map((item) {
                final heightFactor = (item.count / maxCount).clamp(0.08, 1.0);
                final hasActivity = item.count > 0;
                final weekday = _weekdays[item.date.weekday - 1];

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (hasActivity)
                          Text(
                            '${item.count}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: colors.primary,
                            ),
                          ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              height: 70 * heightFactor,
                              decoration: BoxDecoration(
                                gradient: hasActivity
                                    ? LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          colors.primary,
                                          colors.primary.withValues(alpha: 0.7),
                                        ],
                                      )
                                    : null,
                                color: hasActivity
                                    ? null
                                    : colors.outlineVariant.withValues(alpha: .25),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          weekday,
                          style: TextStyle(
                            fontSize: 10,
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiSection(
    PeriodStats stats,
    BuildContext context,
    String? tutorSummary,
  ) {
    final generate = tutorSummary == null
        ? null
        : () => _generateAiReport(stats, tutorSummary);
    final colors = Theme.of(context).colorScheme;
    // ignore: unused_local_variable
    final ai = LocalAiService.instance;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.primary.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colors.primary.withValues(alpha: .14),
                  colors.tertiary.withValues(alpha: .06),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: .2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: colors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Diagnóstico Pedagógico com IA Local Já Instalada (Gemma 4 E2B)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Processamento 100% local no hardware deste aparelho (offline, privacidade total, sem internet).',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_generatingAiReport) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        const SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'A IA local já instalada (Gemma 4 E2B) está processando seu diagnóstico 100% localmente no hardware deste aparelho (offline, sem internet)…',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (_savedAiReport != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      LibraryTag(
                        'Processado 100% Localmente no Aparelho · IA Instalada',
                        icon: Icons.check_circle_outline_rounded,
                        color: colors.secondary,
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          IconButton(
                            tooltip: 'Copiar relatório',
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            onPressed: _copyReport,
                          ),
                          IconButton(
                            tooltip: 'Regerar diagnóstico',
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            onPressed: generate,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.outlineVariant.withValues(alpha: .3),
                      ),
                    ),
                    child: SelectionArea(
                      child: Text(
                        _savedAiReport!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              height: 1.6,
                              fontSize: 13.5,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: generate,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text('Atualizar com IA Local Já Instalada (Processado 100% no Aparelho)'),
                  ),
                ] else ...[
                  Text(
                    'Ao solicitar a análise, a IA local (Gemma 4 E2B) já instalada no seu aparelho processará seus dados deste período de ${_selectedRange.label} diretamente no hardware deste dispositivo, de forma 100% privada e offline, sem transmitir nenhuma informação para a nuvem.',
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: generate,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(
                      'Gerar Relatório com IA Local Já Instalada (Processado 100% no Aparelho)',
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: TextStyle(color: colors.error, fontSize: 12)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(learningProgressProvider);
    final colors = Theme.of(context).colorScheme;

    if (!progress.ready) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final flows = ref.watch(studyFlowsProvider).asData?.value ??
        const <StudyFlow>[];
    final tutorResults = ref.watch(tutorResultsProvider);
    final results = tutorResults.asData?.value ?? const <TutorResult>[];
    final options = {
      'all': 'Tudo',
      for (final flow in flows) 'theme:${flow.statisticsTheme}':
        'Tema · ${flow.statisticsTheme}',
      for (final result in results) 'theme:${result.theme}':
        'Tema · ${result.theme}',
      for (final flow in flows.where((flow) => flow.id != null))
        'flow:${flow.id}': 'StudyFlow · ${flow.name}',
      for (final result in results)
        if (!flows.any((flow) => flow.id == result.flowId))
          'flow:${result.flowId}': 'StudyFlow removido · ${result.theme} (#${result.flowId})',
    };
    final scope = _scope;
    final scopedFlows = scope == 'all'
        ? null
        : flows.where((flow) =>
            scope == 'theme:${flow.statisticsTheme}' ||
            scope == 'flow:${flow.id}').toList();
    final stats = progress.getPeriodStats(_selectedRange, flows: scopedFlows);
    final tutorEnd = DateTime(
      stats.endDate.year, stats.endDate.month, stats.endDate.day + 1,
    );
    final reportResults = results.where((result) =>
        !result.at.isBefore(stats.startDate) && result.at.isBefore(tutorEnd) &&
        (scope == 'all' || scope == 'theme:${result.theme}' ||
            scope == 'flow:${result.flowId}')).toList();
    final byActivity = <String, List<TutorResult>>{};
    for (final result in reportResults) {
      (byActivity[result.activity] ??= []).add(result);
    }

    final tutorSummary = [
      _tutorSummary(reportResults),
      for (final entry in byActivity.entries)
        '- ${entry.key} — ${_tutorSummary(entry.value)}',
    ].join('\n\n');

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text('Estatísticas & Desempenho'),
              actions: [
                IconButton(
                  tooltip: 'Configurações',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const Settings()),
                  ),
                ),
              ],
            )
          : null,
      body: LibraryViewport(
        maxWidth: 1000,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            DropdownButtonFormField<String>(
              key: ValueKey(scope),
              initialValue: scope,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Dados de estudo'),
              items: [
                if (!options.containsKey(scope))
                  DropdownMenuItem(value: scope, child: Text(_scopeLabel)),
                for (final option in options.entries)
                  DropdownMenuItem(
                    value: option.key,
                    child: Text(option.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                if (value == null || value == scope) return;
                setState(() {
                  _scope = value;
                  _scopeLabel = options[value]!;
                  _savedAiReport = null;
                  _error = null;
                });
                _loadSavedReport();
              },
            ),
            const SizedBox(height: 14),
            // Seletor de Período (1 semana a 1 ano)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: PeriodRange.values.map((range) {
                  final isSelected = _selectedRange == range;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(range.label),
                      selected: isSelected,
                      onSelected: (_) => _changeRange(range),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Atividades do tutor',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    if (tutorResults.isLoading)
                      const LinearProgressIndicator()
                    else if (tutorResults.hasError)
                      const Text('Não foi possível carregar os resultados.')
                    else if (reportResults.isEmpty)
                      const Text('Nenhuma atividade registrada neste recorte.')
                    else ...[
                      Text(_tutorSummary(reportResults)),
                      const SizedBox(height: 8),
                      for (final entry in byActivity.entries)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(entry.key),
                          subtitle: Text(_tutorSummary(entry.value)),
                        ),
                      const Text('Notas estimadas pelo modelo local.'),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Cabeçalho do Período
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.outlineVariant.withValues(alpha: .3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.date_range_rounded, color: colors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${_selectedRange.title} · ${stats.totalPeriodDays} dias analisados (dados 100% locais)',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                  LibraryTag(
                    '${stats.activeStudyDays} dias ativos',
                    icon: Icons.check_circle_rounded,
                    color: colors.secondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Grade de Métricas Centrais
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 580;
                final cards = [
                  _metricCard(
                    context: context,
                    title: 'XP Conquistado',
                    value: '${stats.totalXp} XP',
                    subtitle: 'Pontos ganhos no período',
                    icon: Icons.workspace_premium_rounded,
                    color: colors.primary,
                  ),
                  _metricCard(
                    context: context,
                    title: 'Precisão nos Exercícios',
                    value: '${stats.accuracy.toStringAsFixed(1)}%',
                    subtitle: '${stats.exercisesCorrect} acertos de ${stats.exercisesAnswered} questões',
                    icon: Icons.task_alt_rounded,
                    color: stats.accuracy >= 70 ? colors.secondary : colors.tertiary,
                  ),
                  _metricCard(
                    context: context,
                    title: 'Consistência de Estudo',
                    value: '${stats.consistencyPercentage.toStringAsFixed(0)}%',
                    subtitle: '${stats.activeStudyDays} de ${stats.totalPeriodDays} dias com prática',
                    icon: Icons.local_fire_department_rounded,
                    color: colors.error,
                  ),
                  _metricCard(
                    context: context,
                    title: 'Flashcards Praticados',
                    value: '${stats.flashcardsReviewed}',
                    subtitle: 'Revisões espaçadas no período',
                    icon: Icons.style_outlined,
                    color: colors.tertiary,
                  ),
                ];

                if (isWide) {
                  return GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 2.2,
                    children: cards,
                  );
                } else {
                  return Column(
                    children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 10), child: c)).toList(),
                  );
                }
              },
            ),
            const SizedBox(height: 14),

            // Gráfico de Atividade Diária
            _buildActivityChart(stats, context),
            const SizedBox(height: 16),

            // Tópicos com Destaque e Oportunidades
            if (stats.topStrengths.isNotEmpty || stats.needsImprovement.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.outlineVariant.withValues(alpha: .3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Disciplinas & Matérias no Período',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    if (stats.topStrengths.isNotEmpty) ...[
                      Row(
                        children: [
                          Icon(Icons.thumb_up_alt_outlined, size: 16, color: colors.secondary),
                          const SizedBox(width: 6),
                          const Text(
                            'Maior retenção & acertos:',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: stats.topStrengths
                            .map((t) => Chip(
                                  avatar: const Icon(Icons.check, size: 14),
                                  label: Text(t, style: const TextStyle(fontSize: 12)),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (stats.needsImprovement.isNotEmpty) ...[
                      Row(
                        children: [
                          Icon(Icons.refresh_rounded, size: 16, color: colors.tertiary),
                          const SizedBox(width: 6),
                          const Text(
                            'Tópicos com erros (resetados para novo treino):',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: stats.needsImprovement
                            .map((t) => Chip(
                                  avatar: const Icon(Icons.fitness_center_rounded, size: 14),
                                  label: Text(t, style: const TextStyle(fontSize: 12)),
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Seção de Diagnóstico da IA Local (Gemma 4)
            _buildAiSection(
              stats,
              context,
              tutorResults.hasValue ? tutorSummary : null,
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
