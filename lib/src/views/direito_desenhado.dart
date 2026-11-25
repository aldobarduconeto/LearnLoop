import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/category.dart';
import '../providers.dart';
import '../utils/text_normalization.dart';
import 'oab_study_tools.dart';

class DireitoDesenhadoStudyPage extends ConsumerWidget {
  const DireitoDesenhadoStudyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedStudyFlowProvider);
    final flows = ref.watch(studyFlowsProvider);
    final flow = flows.asData?.value.where((f) => f.id == selected).firstOrNull;
    if (selected == null || (flow != null && !flow.isLaw)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: flows.isLoading
              ? const CircularProgressIndicator()
              : const Text(
                  'Selecione um estudo de Direito e Cidadania no filtro de estudos.',
                  textAlign: TextAlign.center,
                ),
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DireitoDesenhado(
              key: ValueKey(selected),
              discipline: flow?.subcategory,
              allowDisciplineSelection: flow?.subcategory == null,
            ),
          ],
        ),
      ),
    );
  }
}

class DireitoDesenhado extends StatefulWidget {
  const DireitoDesenhado({
    super.key,
    this.discipline,
    this.allowDisciplineSelection = false,
  });

  final String? discipline;
  final bool allowDisciplineSelection;

  @override
  State<DireitoDesenhado> createState() => _DireitoDesenhadoState();
}

typedef _Resource = ({
  String title,
  String description,
  String path,
  IconData icon,
});

class _DireitoDesenhadoState extends State<DireitoDesenhado> {
  static const _disciplines = {
    Category.oabPreparation: 'preparacao-oab',
    'Direito Administrativo': 'direito-administrativo',
    'Direito Civil': 'direito-civil',
    'Direito Constitucional': 'direito-constitucional',
    'Direito do Consumidor': 'direito-do-consumidor',
    'Direito Trabalhista': 'direito-do-trabalho',
    'Direito Empresarial': 'direito-empresarial',
    'Direito Penal': 'direito-penal',
    'Direito Penal: Legislação Especial': 'direito-penal-legislacao-especial',
    'Direito Previdenciário': 'direito-previdenciario',
    'Direito Tributário': 'direito-tributario',
    'Ética Profissional (OAB)': 'etica-oab',
    'Processo Civil': 'processo-civil',
    'Processo do Trabalho': 'processo-do-trabalho',
    'Processo Penal': 'processo-penal',
    'Súmulas do STJ': 'sumulas-do-stj',
    'Súmulas Vinculantes': 'sumulas-vinculantes',
  };

  static const _visualDisciplines = {
    'direito-administrativo',
    'direito-civil',
    'direito-constitucional',
    'direito-do-trabalho',
    'direito-penal',
    'direito-tributario',
    'etica-oab',
    'processo-penal',
  };

  static const List<_Resource> _resources = [
    (
      title: 'Resumos por disciplina',
      description: 'Leia os resumos públicos de Direito.',
      path: '/resumos',
      icon: Icons.article_outlined,
    ),
    (
      title: 'Mapas mentais',
      description: 'Explore exemplos de mapas para revisão visual.',
      path: '/mapas-mentais-direito',
      icon: Icons.account_tree_outlined,
    ),
    (
      title: 'Questões comentadas',
      description: 'Pratique para a OAB, concursos e faculdade.',
      path: '/questoes-comentadas',
      icon: Icons.fact_check_outlined,
    ),
    (
      title: 'Aulas desenhadas',
      description: 'Explore as videoaulas de Direito por disciplina.',
      path: '/aulas-desenhadas',
      icon: Icons.play_lesson_outlined,
    ),
    (
      title: 'Recursos gratuitos',
      description: 'Crie uma conta para acessar a seleção gratuita.',
      path: '/recursos-gratuitos',
      icon: Icons.school_outlined,
    ),
  ];

  static const List<_Resource> _oabResources = [
    (
      title: 'Editais, provas e gabaritos oficiais',
      description: 'Escolha uma edição do Exame de Ordem no portal da FGV.',
      path: 'https://oab.fgv.br/',
      icon: Icons.assignment_outlined,
    ),
    (
      title: 'Questões comentadas para a prova objetiva',
      description: 'Pratique e use os comentários para revisar suas respostas.',
      path: '/questoes-comentadas',
      icon: Icons.fact_check_outlined,
    ),
    (
      title: 'Aulas desenhadas para a OAB',
      description: 'Revise temas jurídicos com as aulas do Direito Desenhado.',
      path: '/aulas-desenhadas-oab',
      icon: Icons.play_lesson_outlined,
    ),
    (
      title: 'Resumos de Ética Profissional',
      description: 'Revise o Estatuto da Advocacia e as regras de ética.',
      path: '/resumos-etica-oab',
      icon: Icons.article_outlined,
    ),
    (
      title: 'Mapas mentais de Ética Profissional',
      description: 'Use a revisão visual antes de resolver novas questões.',
      path: '/mapas-mentais-etica-oab',
      icon: Icons.account_tree_outlined,
    ),
  ];

  String? _selectedDiscipline;

  List<_Resource> _resourcesFor(String discipline) {
    final normalized = normalizeText(discipline.trim());
    final slug = normalized == 'direito do trabalho'
        ? 'direito-do-trabalho'
        : _disciplines.entries
              .where((entry) => normalizeText(entry.key) == normalized)
              .firstOrNull
              ?.value;
    if (slug == null) return const [];
    if (slug == 'preparacao-oab') return _oabResources;

    return [
      (
        title: 'Resumos',
        description: 'Leia os resumos públicos desta disciplina.',
        path: slug == 'etica-oab' ? '/resumos-etica-oab' : '/resumos/$slug',
        icon: Icons.article_outlined,
      ),
      if (_visualDisciplines.contains(slug)) ...[
        (
          title: 'Mapas mentais',
          description: 'Veja os mapas mentais desta disciplina.',
          path: '/mapas-mentais-$slug',
          icon: Icons.account_tree_outlined,
        ),
        (
          title: 'Aulas desenhadas',
          description: 'Explore as videoaulas desta disciplina.',
          path: '/videoaulas-$slug',
          icon: Icons.play_lesson_outlined,
        ),
      ],
      if (slug == 'processo-penal')
        (
          title: 'Questões comentadas de inquérito policial',
          description: 'Pratique questões sobre inquérito policial.',
          path: '/questoes-comentadas-inquerito-policial',
          icon: Icons.fact_check_outlined,
        ),
    ];
  }

  Future<void> _openResource(BuildContext context, String path) async {
    final uri = Uri.https('direitodesenhado.app').resolve(path);
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // The browser launch can fail on platforms without a URL handler.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Não foi possível abrir o recurso.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final discipline = widget.discipline ?? _selectedDiscipline;
    final resources = discipline == null
        ? _resources
        : _resourcesFor(discipline);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Direito Desenhado', style: textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Os materiais abrem no navegador.', style: textTheme.bodyMedium),
        const SizedBox(height: 12),
        if (widget.allowDisciplineSelection)
          DropdownButtonFormField<String>(
            initialValue: _selectedDiscipline ?? '',
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Disciplina'),
            items: [
              const DropdownMenuItem(
                value: '',
                child: Text('Todas as disciplinas'),
              ),
              for (final name in _disciplines.keys)
                DropdownMenuItem(value: name, child: Text(name)),
            ],
            onChanged: (value) => setState(() {
              _selectedDiscipline = value == '' ? null : value;
            }),
          )
        else if (discipline != null)
          Text(discipline, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        if (discipline != null &&
            normalizeText(discipline) == normalizeText(Category.oabPreparation))
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              icon: const Icon(Icons.checklist),
              label: const Text('Ferramentas de preparação'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const OabStudyTools()),
              ),
            ),
          ),
        if (resources.isEmpty)
          const Text(
            'O catálogo não oferece materiais específicos para esta disciplina.',
          ),
        for (final resource in resources)
          Card(
            child: ListTile(
              leading: Icon(resource.icon),
              title: Text(resource.title),
              subtitle: Text(resource.description),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () => _openResource(context, resource.path),
            ),
          ),
      ],
    );
  }
}
