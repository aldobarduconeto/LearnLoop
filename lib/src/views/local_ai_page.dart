import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/category.dart';
import '../providers.dart';
import '../services/app_settings.dart';
import '../services/local_ai_service.dart';
import '../services/tutor_results.dart';
// ignore: unused_import
import 'settings.dart';
import 'local_ai_settings_page.dart';
import 'widgets/library_widgets.dart';

Future<void> offerLocalAi(BuildContext context) async {
  final settings = await AppSettings.getInstance();
  if (!context.mounted || settings.getBool('local_ai_offer_seen') == true)
    return;
  await settings.setBool('local_ai_offer_seen', true);
  if (!context.mounted) return;
  final open = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Uma IA local para estudar'),
      content: const Text(
        'O Gemma 4 E2B pode revisar materiais e responder dúvidas neste dispositivo. O modelo é opcional e precisa de um download grande. Nenhum download começa sem sua autorização. Deseja ver a instalação?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Agora não'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Conhecer a IA local'),
        ),
      ],
    ),
  );
  if (open == true && context.mounted)
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const LocalAiPage()));
}

enum _StudyTool {
  conceptMap(
    'Mapa conceitual',
    'Crie um mapa conceitual textual do estudo. Use uma árvore curta com '
        'os conceitos principais e explique as relações entre eles.',
    Icons.account_tree_outlined,
  ),
  interactiveQuiz(
    'Simulado interativo',
    'Inicie um simulado interativo sobre o estudo. Faça uma pergunta por vez e '
        'aguarde minha resposta antes de dar feedback ou avançar. '
        'Comece com uma pergunta que exija explicar um conceito.',
    Icons.quiz_outlined,
  ),
  teachBack(
    'Explique com suas palavras',
    'Conduza uma atividade de autoexplicação. Escolha um conceito central '
        'do estudo e peça que eu o ensine a uma pessoa iniciante, com um '
        'exemplo próprio. Aguarde minha resposta. Depois, diga o que '
        'expliquei bem, aponte uma lacuna específica e peça que eu reformule '
        'esse trecho antes de mostrar uma explicação de referência.',
    Icons.school_outlined,
  ),
  workedExample(
    'Exemplo guiado',
    'Escolha um conceito do estudo e apresente um exemplo resolvido em '
        'etapas. Em cada etapa, explique por que ela funciona. Em seguida, '
        'dê um problema parecido com uma condição diferente e aguarde '
        'minha tentativa antes de revelar a solução.',
    Icons.lightbulb_outline,
  ),
  spotTheError(
    'Encontre o erro',
    'Apresente um raciocínio curto e plausível sobre o estudo com '
        'exatamente um erro intencional. Identifique o texto como um '
        'raciocínio a ser conferido. Peça que eu encontre, justifique e '
        'corrija o erro. Aguarde minha tentativa antes de explicar a correção.',
    Icons.fact_check_outlined,
  ),
  compareConcepts(
    'Compare dois conceitos',
    'Escolha dois conceitos próximos deste estudo. Explique o que têm em '
        'comum e a diferença decisiva entre eles. Dê um caso curto para eu '
        'classificar e aguarde minha justificativa antes de corrigir.',
    Icons.compare_arrows_rounded,
  ),
  practicalCase(
    'Resolva um caso prático',
    'Crie um caso realista que possa ser resolvido aplicando um conceito '
        'deste estudo. Dê os dados necessários e peça que eu escolha uma '
        'abordagem e justifique a decisão. Aguarde minha tentativa antes '
        'de dar feedback ou revelar a solução.',
    Icons.work_outline,
  ),
  revisionPlan(
    'Plano de revisão',
    'Monte um plano de revisão de 3 sessões para este estudo. Para cada '
        'sessão, indique uma duração estimada, os tópicos, uma atividade '
        'prática e como verificar se aprendi.',
    Icons.event_note_outlined,
  );

  const _StudyTool(this.label, this.request, this.icon);

  final String label;
  final String request;
  final IconData icon;

  bool get asksForAnswer => this != conceptMap && this != revisionPlan;
}

class LocalAiPage extends ConsumerStatefulWidget {
  const LocalAiPage({super.key, this.showAppBar = true});
  final bool showAppBar;
  @override
  ConsumerState<LocalAiPage> createState() => _LocalAiPageState();
}

class _LocalAiPageState extends ConsumerState<LocalAiPage> {
  final _ai = LocalAiService.instance;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, String>> _messages = [];
  bool _sending = false, _loadingHistory = true;
  String? _error;
  int? _scope;
  bool _picked = false;
  String _key(int? id) => 'local_ai_chat:${id ?? 'all'}';

  @override
  void initState() {
    super.initState();
    _ai.initialize();
    _loadingHistory = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final currentFlowId = ref.read(selectedStudyFlowProvider);
      final flows = ref.read(studyFlowsProvider).asData?.value ?? [];
      if (currentFlowId != null && flows.any((f) => f.id == currentFlowId)) {
        _selectFlow(currentFlowId);
      } else if (flows.isNotEmpty && flows.first.id != null) {
        _selectFlow(flows.first.id!);
      }
    });
  }

  void _selectFlow(int id) {
    ref.read(selectedStudyFlowProvider.notifier).state = id;
    setState(() {
      _picked = true;
      _loadingHistory = true;
      _error = null;
    });
    _loadHistory(id);
  }

  void _changeFlow() => setState(() {
    _picked = false;
    _messages = [];
    _scope = null;
    _error = null;
  });

  Future<void> _confirmClearConversation() async {
    if (_sending || !_picked) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Limpar conversa deste workspace?'),
        content: const Text(
          'Apenas o histórico de conversa deste workspace será apagado. Seus materiais, resumos e exercícios não serão afetados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Limpar'),
          ),
        ],
      ),
    );
    if (yes == true) {
      try {
        await _save(_scope, []);
        if (mounted) setState(() => _messages = []);
      } catch (_) {
        if (mounted) {
          setState(() => _error = 'Não foi possível limpar a conversa.');
        }
      }
    }
  }

  List<Widget> _flowSection(ColorScheme colors) {
    final flows = ref.watch(studyFlowsProvider).asData?.value ?? [];
    if (_picked) {
      final chosen = flows.where((f) => f.id == _scope).firstOrNull;
      final topicTag = [
        if (chosen?.categoryId != null) chosen!.categoryId!,
        if (chosen?.subcategory != null && chosen!.subcategory != chosen?.categoryId)
          chosen!.subcategory!,
        if (chosen?.topic != null && chosen!.topic!.trim().isNotEmpty)
          chosen!.topic!.trim(),
      ].join(' • ');

      return [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.folder_special_rounded,
                      size: 20,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                chosen?.name ?? 'Workspace de Estudo',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primaryContainer.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 11,
                                    color: colors.onPrimaryContainer,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Workspace Isolado',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: colors.onPrimaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (topicTag.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              topicTag,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                  PopupMenuButton<int>(
                    tooltip: 'Mudar workspace',
                    icon: Icon(Icons.swap_horiz_rounded, color: colors.primary),
                    onSelected: (id) => _selectFlow(id),
                    itemBuilder: (context) => [
                      for (final flow in flows)
                        if (flow.id != null)
                          PopupMenuItem(
                            value: flow.id,
                            child: Row(
                              children: [
                                Icon(
                                  flow.id == _scope
                                      ? Icons.check_circle_rounded
                                      : Icons.folder_outlined,
                                  size: 18,
                                  color: flow.id == _scope
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    flow.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: flow.id == _scope
                                          ? FontWeight.w700
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                  IconButton(
                    tooltip: 'Limpar conversa deste workspace',
                    icon: Icon(
                      Icons.delete_sweep_outlined,
                      size: 20,
                      color: colors.outline,
                    ),
                    onPressed: _sending ? null : _confirmClearConversation,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 13,
                    color: colors.primary.withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'IA calibrada exclusivamente com os resumos e exercícios deste tema.',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurfaceVariant.withValues(alpha: 0.9),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ];
    }
    return [
      LiquidGlassCard(
        accent: colors.primary,
        borderRadius: 18,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.hub_outlined, color: colors.primary, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selecione o Workspace de Estudo',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'A IA isola o contexto e usa apenas os materiais do tema selecionado para evitar contaminação.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (flows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'Você ainda não tem workspaces de estudo. Crie um para conversar com o tutor.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),
              )
            else
              for (final flow in flows)
                if (flow.id != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      leading: Icon(Icons.folder_outlined, color: colors.primary),
                      title: Text(
                        flow.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        flow.subcategory ?? flow.categoryId ?? flow.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                      onTap: () => _selectFlow(flow.id!),
                    ),
                  ),
          ],
        ),
      ),
      const SizedBox(height: 12),
    ];
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadHistory(int? id) async {
    _scope = id;
    final prefs = await AppSettings.getInstance();
    if (!mounted || _scope != id) return;
    try {
      final raw = prefs.getString(_key(id));
      final messages = raw == null
          ? <Map<String, String>>[]
          : (jsonDecode(raw) as List)
                .map((r) => Map<String, String>.from(r as Map))
                .toList();
      setState(() {
        _messages = messages;
        _loadingHistory = false;
      });
    } catch (_) {
      setState(() {
        _messages = [];
        _loadingHistory = false;
        _error = 'Não foi possível ler esta conversa.';
      });
    }
  }

  Future<void> _save(int? id, List<Map<String, String>> messages) async {
    final recent = messages
        .skip((messages.length - 40).clamp(0, messages.length))
        .map(
          (m) => {
            ...m,
            'text': m['text']!.characters.take(8000).toString(),
          },
        )
        .toList();
    await (await AppSettings.getInstance()).setString(
      _key(id),
      jsonEncode(recent),
    );
  }

  bool get _canSend =>
      _ai.installed && _ai.enabled && _picked && !_sending && !_loadingHistory;

  Future<void> _send({_StudyTool? tool}) async {
    if (!_canSend) return;
    final draft = _input.text.trim();
    final question = tool == null
        ? draft
        : [
            tool.request,
            if (draft.isNotEmpty) 'Tópico ou objetivo: $draft',
          ].join('\n');
    if (question.isEmpty) return;
    final id = _scope;
    final history = _messages.map((m) => Map<String, String>.from(m)).toList();
    final flow = ref
        .read(studyFlowsProvider)
        .asData
        ?.value
        .where((f) => f.id == id)
        .firstOrNull;
    if (id != null && flow == null) {
      setState(() => _error = 'O estudo selecionado não está disponível.');
      return;
    }
    final pendingActivity = tool == null && history.isNotEmpty
        ? history.last['pendingActivity']
        : null;
    setState(() {
      _sending = true;
      _error = null;
      _messages = [
        ...history,
        {'role': 'user', 'text': question},
        {'role': 'assistant', 'text': ''},
      ];
    });
    final conversation = _messages;
    _input.clear();
    var lastPaint = DateTime.now();
    try {
      final answer = await _ai.ask(
        question,
        flow: flow,
        history: history,
        assessAnswer: pendingActivity != null,
        onText: pendingActivity != null ? null : (text) {
          conversation.last = {'role': 'assistant', 'text': text};
          if (!mounted ||
              DateTime.now().difference(lastPaint).inMilliseconds < 80)
            return;
          lastPaint = DateTime.now();
          setState(() {});
          _scrollToEnd();
        },
      );
      final scorePattern = RegExp(
        r'^\s*\[NOTA: (10|[0-9]|NA)(, CONTINUA)?\]\s*$',
        multiLine: true,
      );
      final assessment = pendingActivity == null
          ? null
          : scorePattern.firstMatch(answer);
      final scoreText = assessment?.group(1);
      final score = scoreText == null ? null : int.tryParse(scoreText);
      conversation.last = {
        'role': 'assistant',
        'text': assessment == null
            ? answer
            : answer.replaceAll(scorePattern, '').trim(),
        if (score != null) 'score': score.toString(),
        if (tool?.asksForAnswer == true) 'pendingActivity': tool!.label,
        if (pendingActivity != null &&
            (scoreText == 'NA' || assessment?.group(2) != null))
          'pendingActivity': pendingActivity,
      };
      if (id != null &&
          flow != null &&
          (tool != null || (pendingActivity != null && scoreText != 'NA'))) {
        await saveTutorResult((
          at: DateTime.now(),
          flowId: id,
          theme: flow.statisticsTheme,
          activity: tool?.label ?? pendingActivity!,
          score: pendingActivity == null ? null : score,
          submitted: pendingActivity != null,
        ));
        if (mounted) ref.invalidate(tutorResultsProvider);
      }
      await _save(id, conversation);
    } catch (e) {
      if (conversation.last['role'] == 'assistant') {
        if (conversation.last['text']!.isEmpty)
          conversation.removeLast();
        else
          conversation.last = {
            ...conversation.last,
            'text':
                '${conversation.last['text']}\n\nResposta interrompida ou incompleta.',
          };
      }
      if (mounted) setState(() => _error = '$e');
      try {
        await _save(id, conversation);
      } catch (_) {
        if (mounted) setState(() => _error = 'A conversa não pôde ser salva.');
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        final selected = ref.read(selectedStudyFlowProvider);
        if (_picked && selected != null && selected != id) {
          await _loadHistory(selected);
        }
        _scrollToEnd();
      }
    }
  }

  Future<void> _copyAnswer(String answer) async {
    final messenger = ScaffoldMessenger.of(context);
    var feedback = 'Resposta copiada.';
    try {
      await Clipboard.setData(ClipboardData(text: answer));
    } on PlatformException {
      feedback = 'Não foi possível copiar a resposta.';
    }
    if (mounted && messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(feedback)));
    }
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _scroll.hasClients)
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
      );
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(selectedStudyFlowProvider, (_, next) {
      if (!_sending && next != null && next != _scope) {
        _selectFlow(next);
      }
    });
    ref.listen(studyFlowsProvider, (_, next) {
      if (!_picked && next.asData?.value != null && next.asData!.value.isNotEmpty) {
        final currentFlowId = ref.read(selectedStudyFlowProvider);
        final flows = next.asData!.value;
        if (currentFlowId != null && flows.any((f) => f.id == currentFlowId)) {
          _selectFlow(currentFlowId);
        } else if (flows.isNotEmpty && flows.first.id != null) {
          _selectFlow(flows.first.id!);
        }
      }
    });
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: !widget.showAppBar
          ? null
          : AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tutor de Estudos'),
            Text(
              !_ai.installed
                  ? 'IA local não configurada'
                  : !_ai.enabled
                      ? 'IA local desativada · Ative nas configurações'
                      : 'IA local pronta · Processamento offline',
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Configurações da IA',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LocalAiSettingsPage()),
            ),
          ),
          IconButton(
            tooltip: 'Limpar conversa',
            onPressed: _sending || !_picked ? null : _confirmClearConversation,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: LibraryViewport(
        maxWidth: 960,
        child: ListenableBuilder(
          listenable: _ai,
          builder: (context, _) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (!_ai.installed || !_ai.enabled)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: LiquidGlassCard(
                          accent: colors.primary,
                          borderRadius: 18,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: colors.primary.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.psychology_outlined,
                                      color: colors.primary,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _ai.installed
                                          ? 'Ative a IA local para conversar'
                                          : 'Tutor de Estudos Offline (Gemma 4 E2B)',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _ai.installed
                                    ? 'A IA local está desativada. Ative-a nas Configurações para continuar a conversa.'
                                    : 'O modelo neural ainda não está ativo. O LearnLoop pode escanear o seu computador para vincular o modelo já baixado ou fazer o download oficial com acompanhamento detalhado.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colors.onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Painel de Download Ativo em Tempo Real com Progress Bar e Métricas
                              if (_ai.downloading) ...[
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHighest.withValues(alpha: dark ? 0.35 : 0.45),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: colors.primary.withValues(alpha: 0.30),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(Icons.cloud_download_rounded, color: colors.primary, size: 18),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Baixando Modelo Oficial (Gemma 4 E2B)',
                                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: colors.onSurface),
                                              ),
                                            ],
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: colors.primaryContainer,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              '${_ai.progress}%',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: colors.onPrimaryContainer,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: _ai.progress > 0 ? _ai.progress / 100.0 : null,
                                          minHeight: 10,
                                          backgroundColor: colors.surfaceContainerHighest,
                                          valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '💾 ${_ai.formattedDownloadSize}',
                                            style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant, fontWeight: FontWeight.w600),
                                          ),
                                          Text(
                                            '⚡ ${_ai.formattedDownloadSpeed}',
                                            style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant, fontWeight: FontWeight.w600),
                                          ),
                                          Text(
                                            '⏱️ ${_ai.formattedDownloadEta}',
                                            style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant, fontWeight: FontWeight.w600),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              _ai.status,
                                              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          OutlinedButton.icon(
                                            onPressed: _ai.cancelDownload,
                                            icon: const Icon(Icons.cancel_outlined, size: 14),
                                            label: const Text('Cancelar', style: TextStyle(fontSize: 11)),
                                            style: OutlinedButton.styleFrom(
                                              visualDensity: VisualDensity.compact,
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ] else if (_ai.isLinking) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHighest.withValues(alpha: dark ? 0.35 : 0.45),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: colors.primary.withValues(alpha: 0.30)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(strokeWidth: 2, color: colors.primary),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _ai.linkProgressMessage.isNotEmpty
                                                  ? _ai.linkProgressMessage
                                                  : 'Vinculando arquivo local do modelo…',
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colors.onSurface),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (_ai.linkProgress > 0) ...[
                                        const SizedBox(height: 8),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            value: _ai.linkProgress / 100.0,
                                            minHeight: 6,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ] else ...[
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    if (!_ai.installed) ...[
                                      FilledButton.icon(
                                        onPressed: _ai.isScanning
                                            ? null
                                            : () async {
                                                await _ai.scanForLocalModels(
                                                  autoLinkIfFound: true,
                                                  deepScan: false,
                                                );
                                              },
                                        icon: _ai.isScanning
                                            ? SizedBox(
                                                width: 16,
                                                height: 16,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: colors.onPrimary,
                                                ),
                                              )
                                            : const Icon(Icons.travel_explore_rounded, size: 18),
                                        label: Text(
                                          _ai.isScanning
                                              ? 'Escaneando…'
                                              : 'Escanear Dispositivo',
                                        ),
                                      ),
                                      FilledButton.tonalIcon(
                                        onPressed: _ai.busy || _ai.isScanning
                                            ? null
                                            : () => _ai.install(),
                                        icon: const Icon(Icons.download_rounded, size: 18),
                                        label: const Text('Baixar Modelo Oficial (~2.5 GB)'),
                                      ),
                                    ],
                                    OutlinedButton.icon(
                                      onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const LocalAiSettingsPage(),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.tune_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Configurações da IA'),
                                    ),
                                  ],
                                ),
                              ],
                              if (_ai.isScanning && _ai.scanProgressMessage.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  _ai.scanProgressMessage,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: colors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ..._flowSection(colors),
                    if (_ai.installed && _ai.enabled && _picked)
                      Container(
                        margin: const EdgeInsets.only(top: 8, bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest.withValues(
                            alpha: 0.35,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.school_outlined,
                              size: 16,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '🔒 Tutor de IA local ativo (Gemma 4 E2B). Suas perguntas e respostas são processadas 100% no hardware deste aparelho de forma privada e offline. Nada é enviado para a nuvem.',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 11.5,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_loadingHistory) const LinearProgressIndicator(),
                    if (_picked && _messages.isEmpty && !_loadingHistory)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 48,
                            horizontal: 16,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_outlined,
                                size: 48,
                                color: colors.primary.withValues(alpha: 0.6),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Como posso te ajudar nos estudos hoje?',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Pergunte sobre um conceito, peça uma explicação passo a passo ou tire dúvidas sobre uma matéria.',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: colors.onSurfaceVariant),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (final message in _messages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: LiquidGlassCard(
                          accent: message['role'] == 'user'
                              ? colors.primary
                              : const Color(0xFF06B6D4),
                          borderRadius: 18,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    message['role'] == 'user'
                                        ? Icons.person_outline_rounded
                                        : Icons.auto_awesome_rounded,
                                    size: 16,
                                    color: message['role'] == 'user'
                                        ? colors.primary
                                        : const Color(0xFF06B6D4),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      message['role'] == 'user'
                                          ? 'Você'
                                          : 'Gemma 4 E2B (Tutor Local Offline)',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: message['role'] == 'user'
                                                ? colors.primary
                                                : const Color(0xFF06B6D4),
                                          ),
                                    ),
                                  ),
                                  if (message['role'] == 'assistant' &&
                                      message['text']!.isNotEmpty &&
                                      !(_sending &&
                                          identical(message, _messages.last)))
                                    IconButton(
                                      tooltip: 'Copiar resposta',
                                      icon: const Icon(Icons.copy_outlined),
                                      onPressed: () =>
                                          _copyAnswer(message['text']!),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SelectableText(
                                message['text']!.isEmpty
                                    ? 'Processando resposta 100% localmente no hardware deste aparelho (offline)…'
                                    : message['text']!,
                                style: Theme.of(
                                  context,
                                ).textTheme.bodyLarge?.copyWith(height: 1.6),
                              ),
                              if (message['score'] case final score?)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text('Nota estimada pelo tutor: $score/10'),
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (_error != null)
                      Text(_error!, style: TextStyle(color: colors.error)),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      PopupMenuButton<_StudyTool>(
                        tooltip: 'Ferramentas de estudo com IA local',
                        icon: const Icon(Icons.auto_awesome_outlined),
                        enabled: _canSend && _scope != null,
                        onSelected: (tool) => _send(tool: tool),
                        itemBuilder: (_) => [
                          for (final tool in _StudyTool.values)
                            PopupMenuItem(
                              value: tool,
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(tool.icon),
                                title: Text(tool.label),
                              ),
                            ),
                        ],
                      ),
                      Expanded(
                        child: TextField(
                          controller: _input,
                          enabled: _canSend,
                          maxLength: 1500,
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(
                            labelText: !_ai.installed
                                ? 'Configure o modelo nas Configurações da IA'
                                : !_ai.enabled
                                    ? 'Ative a IA local nas configurações para conversar'
                                : !_picked
                                    ? 'Selecione um estudo acima para liberar o chat'
                                    : 'Sua dúvida sobre o estudo',
                            counterText: '',
                          ),
                          onSubmitted: (_) => _send(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: _sending
                            ? 'Interromper resposta'
                            : 'Enviar pergunta',
                        onPressed: _sending
                            ? _ai.stop
                            : _canSend
                            ? () => _send()
                            : null,
                        icon: Icon(
                          _sending ? Icons.stop_rounded : Icons.send_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }
}
