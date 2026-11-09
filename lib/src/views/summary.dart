import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/study_plan.dart';
import '../models/summary.dart' as model;
import '../providers.dart';
import '../services/study_material_builder.dart';
import '../services/didactic_summary_generator.dart';
import '../utils/text_normalization.dart';
import 'dialogs/import_material_dialog.dart';
import 'widgets/library_widgets.dart';
import 'widgets/study_flow_filter.dart';

enum _SummarySort { newest, readingTime, titleAZ }

/// Parsed parts of a summary title like "Cálculo · Intermediário — Série de Taylor".
class _TitleParts {
  final String topic;
  final String? level;
  final String? articleTitle;

  const _TitleParts({required this.topic, this.level, this.articleTitle});

  static final _knownLevels = {
    ...StudyPlan.generalLevels,
    ...StudyPlan.languageLevels,
  };

  factory _TitleParts.parse(String raw) {
    final dashIndex = raw.indexOf(' — ');
    if (dashIndex < 0) return _TitleParts(topic: raw);

    final label = raw.substring(0, dashIndex);
    final article = raw.substring(dashIndex + 3);
    final segments = label.split(' · ');

    String? level;
    final topicParts = <String>[];
    for (final seg in segments) {
      if (level == null && _knownLevels.contains(seg)) {
        level = seg;
      } else {
        topicParts.add(seg);
      }
    }
    return _TitleParts(
      topic: topicParts.isNotEmpty ? topicParts.join(' · ') : label,
      level: level,
      articleTitle: article.isNotEmpty ? article : null,
    );
  }

  String get displayTitle {
    final art = articleTitle?.trim();
    if (art != null &&
        art.isNotEmpty &&
        !art.toLowerCase().startsWith('revisão local') &&
        !art.toLowerCase().startsWith('gemma 4')) {
      return art;
    }
    return topic;
  }

  String? get displaySubtitle {
    if (displayTitle != topic) {
      return topic;
    }
    return null;
  }
}

class Summary extends ConsumerStatefulWidget {
  const Summary({super.key, this.showFilter = true});
  final bool showFilter;

  @override
  ConsumerState<Summary> createState() => _SummaryState();
}

class _SummaryState extends ConsumerState<Summary> {
  final _searchController = TextEditingController();
  String _query = '';
  _SummarySort _sort = _SummarySort.newest;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showDidacticGeneratorDialog(BuildContext context) async {
    final selectedFlowId = ref.read(selectedStudyFlowProvider);
    final flows = await ref.read(studyFlowsProvider.future);
    final currentFlow = flows.where((f) => f.id == selectedFlowId).firstOrNull;
    if (!context.mounted) return;

    final topicCtrl = TextEditingController(text: currentFlow?.plan.subcategory ?? '');
    final focusCtrl = TextEditingController(text: currentFlow?.topic ?? '');
    final descCtrl = TextEditingController(
      text: currentFlow?.description ?? 'Resumo detalhado com explicação passo a passo de conceitos e fórmulas.',
    );
    bool isGenerating = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.deepPurpleAccent),
              SizedBox(width: 10),
              Text('Gerador Didático com IA Local'),
            ],
          ),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'A IA ajustará e gerará um resumo didático sob medida, dissecando fórmulas passo a passo em exatas e estruturando o conteúdo conforme o seu objetivo.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: topicCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tema / Subcategoria',
                      hintText: 'Ex.: Cálculo, Buracos Negros, Alemão...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: focusCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Foco específico (opcional)',
                      hintText: 'Ex.: Regra da Cadeia, Horizonte de Eventos...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Objetivo e Estilo de Resumo Desejado',
                      hintText: 'Ex.: Explicar fórmulas passo a passo, em tópicos rápidos, para provas...',
                    ),
                  ),
                  if (isGenerating) ...[
                    const SizedBox(height: 20),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    const Center(
                      child: Text(
                        'A IA Local está elaborando o resumo didático...',
                        style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isGenerating ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: isGenerating
                  ? null
                  : () async {
                      final rawTopic = topicCtrl.text.trim();
                      if (rawTopic.isEmpty) return;
                      setDlgState(() => isGenerating = true);
                      try {
                        final content = await DidacticSummaryGenerator.generateOrAdjustSummary(
                          topic: rawTopic,
                          subcategory: rawTopic,
                          categoryId: currentFlow?.categoryId,
                          focus: focusCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                        );
                        final db = ref.read(appStoreProvider);
                        final title = focusCtrl.text.trim().isNotEmpty
                            ? 'Resumo Didático IA · $rawTopic (${focusCtrl.text.trim()})'
                            : 'Resumo Didático IA · $rawTopic';
                        final id = await db.insert(
                          'summaries',
                          model.Summary(
                            title: title,
                            content: content,
                            createdAt: DateTime.now(),
                          ).toMap(),
                        );
                        if (currentFlow != null && currentFlow.id != null) {
                          await ref
                              .read(studyFlowNotifierProvider.notifier)
                              .updateStudyFlow(
                                currentFlow.copyWith(
                                  summaryIds: [...currentFlow.summaryIds, id],
                                ),
                              );
                        }
                        await refreshLibrary(ref, 'summaries');
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Resumo didático gerado com sucesso pela IA Local!')),
                          );
                        }
                      } catch (e) {
                        if (dialogCtx.mounted) {
                          setDlgState(() => isGenerating = false);
                          ScaffoldMessenger.of(dialogCtx).showSnackBar(
                            SnackBar(content: Text('Erro ao gerar resumo: $e')),
                          );
                        }
                      }
                    },
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: const Text('Gerar com IA'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateNoteDialog(BuildContext context) async {
    final selectedFlowId = ref.read(selectedStudyFlowProvider);
    final flows = await ref.read(studyFlowsProvider.future);
    final flow = flows.where((f) => f.id == selectedFlowId).firstOrNull;
    if (!context.mounted) return;

    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nova nota de estudo'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (flow != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: LibraryTag(
                      'Vinculada a: ${flow.plan.label}',
                      icon: Icons.bookmark_border_rounded,
                    ),
                  ),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Título da nota ou resumo',
                    hintText: 'Ex.: Principais fórmulas e conceitos',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contentCtrl,
                  minLines: 6,
                  maxLines: 12,
                  decoration: const InputDecoration(
                    labelText: 'Conteúdo',
                    hintText:
                        'Escreva suas anotações, definições (ex.: "Termo: definição...") ou resumo…',
                    alignLabelWithHint: true,
                  ),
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
              final rawTitle = titleCtrl.text.trim();
              final rawBody = contentCtrl.text.trim();
              if (rawTitle.isEmpty || rawBody.isEmpty) return;
              final prefix = flow != null
                  ? 'Nota de estudo · ${flow.plan.label} — '
                  : 'Nota de estudo — ';
              final db = ref.read(appStoreProvider);
              final id = await db.insert(
                'summaries',
                model.Summary(
                  title: '$prefix$rawTitle',
                  content: rawBody,
                  createdAt: DateTime.now(),
                ).toMap(),
              );
              if (flow != null && flow.id != null) {
                await ref
                    .read(studyFlowNotifierProvider.notifier)
                    .updateStudyFlow(
                      flow.copyWith(summaryIds: [...flow.summaryIds, id]),
                    );
              }
              await refreshLibrary(ref, 'summaries');
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            icon: const Icon(Icons.save_outlined, size: 18),
            label: const Text('Salvar nota'),
          ),
        ],
      ),
    );
    titleCtrl.dispose();
    contentCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncSummaries = ref.watch(summariesProvider);

    return Scaffold(
      body: Column(
        children: [
          if (widget.showFilter) const StudyFlowFilter(),
          Expanded(
            child: asyncSummaries.when(
              data: (list) {
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Nenhum texto ainda.\nEnvie um arquivo de estudo ou crie uma nota para começar.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.tonalIcon(
                            onPressed: () => _showCreateNoteDialog(context),
                            icon: const Icon(Icons.edit_note_rounded),
                            label: const Text('Criar nota de estudo'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final normQuery = normalizeText(_query.trim());
                final filtered = list.where((s) {
                  if (normQuery.isEmpty) return true;
                  return s.searchIndex.contains(normQuery);
                }).toList();

                switch (_sort) {
                  case _SummarySort.newest:
                    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
                  case _SummarySort.readingTime:
                    filtered.sort(
                      (a, b) => a.readingMinutes.compareTo(b.readingMinutes),
                    );
                  case _SummarySort.titleAZ:
                    filtered.sort(
                      (a, b) => a.sortTitle.compareTo(b.sortTitle),
                    );
                }

                return LibraryViewport(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: (v) => setState(() => _query = v),
                                decoration: InputDecoration(
                                  hintText: 'Buscar nos resumos e textos…',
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
                            const SizedBox(width: 10),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<_SummarySort>(
                                value: _sort,
                                borderRadius: BorderRadius.circular(12),
                                onChanged: (v) {
                                  if (v != null) setState(() => _sort = v);
                                },
                                items: const [
                                  DropdownMenuItem(
                                    value: _SummarySort.newest,
                                    child: Text('Mais recentes'),
                                  ),
                                  DropdownMenuItem(
                                    value: _SummarySort.readingTime,
                                    child: Text('Tempo de leitura'),
                                  ),
                                  DropdownMenuItem(
                                    value: _SummarySort.titleAZ,
                                    child: Text('Título A–Z'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: () => _showDidacticGeneratorDialog(context),
                              icon: const Icon(Icons.auto_awesome, size: 18),
                              label: const Text('Gerador Didático IA'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonalIcon(
                              onPressed: () => _showCreateNoteDialog(context),
                              icon: const Icon(Icons.note_add_outlined, size: 18),
                              label: const Text('Nova nota'),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Text(
                                  'Nenhum texto encontrado para esta busca.',
                                ),
                              )
                            : CustomScrollView(
                                slivers: [
                                  SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      12,
                                      16,
                                      100,
                                    ),
                                    sliver: LibrarySliver(
                                      itemCount: filtered.length,
                                      itemBuilder: (_, i) => RepaintBoundary(
                                        child: _SummaryCard(
                                          key: ValueKey(filtered[i].id),
                                          summary: filtered[i],
                                          ref: ref,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erro: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'summary_import',
        tooltip: 'Enviar arquivo de estudo',
        child: const Icon(Icons.upload_file_outlined),
        onPressed: () => showImportMaterialDialog(context, ref),
      ),
    );
  }
}

class _SummaryCard extends StatefulWidget {
  const _SummaryCard({super.key, required this.summary, required this.ref});
  final model.Summary summary;
  final WidgetRef ref;

  @override
  State<_SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends State<_SummaryCard> {
  static final _urlRegex = RegExp(r'https?://[^\s]+');

  Future<void> _adjustSummaryWithAi(BuildContext dialogContext) async {
    final s = widget.summary;
    final parts = _TitleParts.parse(s.title);
    final selectedFlowId = widget.ref.read(selectedStudyFlowProvider);
    final flows = await widget.ref.read(studyFlowsProvider.future);
    final flow = flows.where((f) => f.id == selectedFlowId).firstOrNull;

    if (dialogContext.mounted) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(
        const SnackBar(
          content: Text('A IA Local está ajustando este resumo para o tema...'),
          duration: Duration(seconds: 3),
        ),
      );
    }

    try {
      final adjusted = await DidacticSummaryGenerator.generateOrAdjustSummary(
        topic: parts.topic,
        subcategory: flow?.subcategory ?? parts.topic,
        categoryId: flow?.categoryId,
        focus: flow?.topic ?? parts.articleTitle,
        description: flow?.description ?? 'Resumo didático aprofundado com explicação passo a passo.',
        existingContent: s.content,
      );

      final db = widget.ref.read(appStoreProvider);
      final updatedTitle = s.title.startsWith('Resumo Didático IA')
          ? s.title
          : 'Resumo Didático IA · ${s.title}';
      final updatedSummary = model.Summary(
        id: s.id,
        title: updatedTitle,
        content: adjusted,
        createdAt: DateTime.now(),
      );
      if (s.id != null) {
        await db.update('summaries', s.id!, updatedSummary.toMap());
      }
      await refreshLibrary(widget.ref, 'summaries');

      if (dialogContext.mounted) {
        Navigator.pop(dialogContext);
        ScaffoldMessenger.of(dialogContext).showSnackBar(
          const SnackBar(
            content: Text('Resumo ajustado didaticamente com sucesso para o tema pela IA Local!'),
          ),
        );
      }
    } catch (e) {
      if (dialogContext.mounted) {
        ScaffoldMessenger.of(dialogContext).showSnackBar(
          SnackBar(content: Text('Erro ao ajustar resumo com IA: $e')),
        );
      }
    }
  }

  Future<void> _extractStudyItems(BuildContext dialogContext) async {
    final s = widget.summary;
    final parts = _TitleParts.parse(s.title);
    final selectedFlowId = widget.ref.read(selectedStudyFlowProvider);
    final flows = await widget.ref.read(studyFlowsProvider.future);
    final flow = flows.where((f) => f.id == selectedFlowId).firstOrNull;

    final extracted = StudyMaterialBuilder.fromText(
      s.content,
      parts.articleTitle ?? parts.topic,
      plan: flow?.plan,
    );
    if (extracted.cards.isEmpty && extracted.exercises.isEmpty) {
      if (dialogContext.mounted) {
        ScaffoldMessenger.of(dialogContext).showSnackBar(
          const SnackBar(
            content: Text(
              'Nenhuma nova definição ou questão adicional detectada neste texto.',
            ),
          ),
        );
      }
      return;
    }

    final db = widget.ref.read(appStoreProvider);
    final newCardIds = <int>[];
    final newExIds = <int>[];
    for (final c in extracted.cards) {
      newCardIds.add(await db.insert('flashcards', c.toMap()));
    }
    for (final e in extracted.exercises) {
      newExIds.add(await db.insert('exercises', e.toMap()));
    }
    if (flow != null && flow.id != null) {
      await widget.ref
          .read(studyFlowNotifierProvider.notifier)
          .updateStudyFlow(
            flow.copyWith(
              flashcardIds: [...flow.flashcardIds, ...newCardIds],
              exerciseIds: [...flow.exerciseIds, ...newExIds],
            ),
          );
    }
    await refreshStudyContent(widget.ref);
    if (dialogContext.mounted) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: Text(
            'Extraídos ${newCardIds.length} flashcard(s) e ${newExIds.length} exercício(s).',
          ),
        ),
      );
    }
  }

  void _read() {
    final content = widget.summary.content;
    final cleanReadable = readableSummary(content);
    final urls = _urlRegex
        .allMatches(content)
        .map((m) => m.group(0)!)
        .toSet();
    double fontSize = 16.5;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.all(16),
          child: SizedBox(
            width: 840,
            height: MediaQuery.sizeOf(context).height * .85,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 12, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.summary.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Diminuir fonte',
                        onPressed: fontSize > 13
                            ? () => setDialogState(() => fontSize -= 1.5)
                            : null,
                        icon: const Icon(Icons.text_decrease_rounded, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Aumentar fonte',
                        onPressed: fontSize < 24
                            ? () => setDialogState(() => fontSize += 1.5)
                            : null,
                        icon: const Icon(Icons.text_increase_rounded, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Ajustar este resumo para o tema com IA Local',
                        onPressed: () => _adjustSummaryWithAi(dialogContext),
                        icon: const Icon(Icons.auto_awesome, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Extrair flashcards/questões deste texto',
                        onPressed: () => _extractStudyItems(dialogContext),
                        icon: const Icon(Icons.auto_awesome_motion_rounded, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Copiar texto',
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(
                              text: '${widget.summary.title}\n\n$cleanReadable',
                            ),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Texto copiado para a área de transferência.',
                                ),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                      ),
                      IconButton(
                        tooltip: 'Fechar leitura',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: SelectionArea(
                              child: Text(
                                cleanReadable,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      fontSize: fontSize,
                                      height: 1.75,
                                    ),
                              ),
                            ),
                          ),
                        ),
                        if (urls.isNotEmpty) ...[
                          const SizedBox(height: 28),
                          const Divider(),
                          Text(
                            'Fontes do conteúdo',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          for (final url in urls)
                            TextButton.icon(
                              onPressed: () async {
                                try {
                                  if (!await launchUrl(
                                    Uri.parse(url),
                                    mode: LaunchMode.externalApplication,
                                  )) {
                                    throw StateError('link');
                                  }
                                } catch (_) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Não foi possível abrir a fonte.',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                              icon: const Icon(Icons.open_in_new, size: 16),
                              label: Text(
                                Uri.tryParse(url)?.host ?? 'Fonte original',
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final ref = widget.ref;
    final parts = _TitleParts.parse(s.title);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return LibraryCard(
      accent: colors.primary,
      child: InkWell(
        onTap: _read,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.article_outlined,
                      size: 22,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          parts.displayTitle,
                          style: textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (parts.displaySubtitle != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              parts.displaySubtitle!,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    tooltip: 'Excluir resumo',
                    onPressed: () async {
                      final db = ref.read(appStoreProvider);
                      await db.delete('summaries', s.id!);
                      await refreshLibrary(ref, 'summaries');
                    },
                  ),
                ],
              ),
              if (parts.level != null) ...[
                const SizedBox(height: 10),
                _LevelBadge(level: parts.level!),
              ],
              const SizedBox(height: 10),
              Text(
                readableSummary(s.content),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LibraryTag(
                    '${s.readingMinutes} min de leitura',
                    icon: Icons.schedule_outlined,
                  ),
                  TextButton.icon(
                    onPressed: _read,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Ler conteúdo'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final _legacyFormulaLineRegex = RegExp(
  r'(?:[^\S\n]*[^\n]{1,3}\n){4,}[^\n]{0,3}',
);
final _anySpaceCollapseRegex = RegExp(r'\s+');

// Repair legacy extracts containing one formula token per line.
String readableSummary(String text) => text.replaceAllMapped(
  _legacyFormulaLineRegex,
  (m) => m.group(0)!.replaceAll(_anySpaceCollapseRegex, ' ').trim(),
);

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});
  final String level;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _appearance(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              level,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static (IconData, Color) _appearance(String level) {
    final lower = level.toLowerCase();
    if (lower.contains('avançad') ||
        lower.startsWith('c1') ||
        lower.startsWith('c2')) {
      return (Icons.signal_cellular_alt, const Color(0xFFFF6B6B));
    }
    if (lower.contains('intermediário') ||
        lower.startsWith('b1') ||
        lower.startsWith('b2')) {
      return (Icons.signal_cellular_alt_2_bar, const Color(0xFFFFA62B));
    }
    return (Icons.signal_cellular_alt_1_bar, const Color(0xFF24C995));
  }
}
