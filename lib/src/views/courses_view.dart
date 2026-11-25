import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers.dart';
import 'widgets/library_widgets.dart';
import 'widgets/study_flow_filter.dart';

class CoursesView extends ConsumerStatefulWidget {
  const CoursesView({super.key, this.showFilter = true});
  final bool showFilter;

  @override
  ConsumerState<CoursesView> createState() => _CoursesViewState();
}

class _CoursesViewState extends ConsumerState<CoursesView> {
  final _searchController = TextEditingController();
  int? _lastFlowId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _syncWithFlow(int? flowId) {
    if (flowId != _lastFlowId) {
      _lastFlowId = flowId;
      if (flowId != null) {
        final flows = ref.read(studyFlowsProvider).asData?.value;
        final current = flows?.where((f) => f.id == flowId).firstOrNull;
        if (current != null) {
          final query = current.topic?.trim().isNotEmpty == true
              ? current.topic!.trim()
              : current.subcategory ?? current.name;
          _searchController.text = query;
        }
      }
    }
  }

  Future<void> _openUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('Não foi possível abrir o link');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível abrir a plataforma no navegador.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedFlowId = ref.watch(selectedStudyFlowProvider);
    _syncWithFlow(selectedFlowId);

    final colors = Theme.of(context).colorScheme;
    final currentQuery = _searchController.text.trim();

    return Scaffold(
      body: Column(
        children: [
          if (widget.showFilter) const StudyFlowFilter(),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
                  children: [
                    // Header Banner
                    Row(
                      children: [
                        const LibraryTag(
                          'Provedores Educacionais Recomendados',
                          icon: Icons.verified_outlined,
                        ),
                        const SizedBox(width: 8),
                        if (selectedFlowId != null)
                          LibraryTag(
                            'Sincronizado com a trilha ativa',
                            icon: Icons.sync_rounded,
                            color: colors.secondary,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Cursos Online Integrados',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Acesse o catálogo do Cursa, Coursera e Udemy. Pesquise diretamente o tema dos seus estudos para encontrar videoaulas, certificados e especializações.',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Quick Search Bar
                    Card(
                      elevation: 0,
                      color: colors.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: colors.outlineVariant.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.search_rounded, color: colors.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  hintText:
                                      'Digite um tema de curso (ex: Python, Direito Constitucional, Inglês, Excel)...',
                                  isDense: true,
                                ),
                              ),
                            ),
                            if (currentQuery.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Category suggestions pills
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildTopicChip('Programação e TI'),
                        _buildTopicChip('Direito e OAB'),
                        _buildTopicChip('Idiomas'),
                        _buildTopicChip('Negócios e Finanças'),
                        _buildTopicChip('Inteligência Artificial'),
                        _buildTopicChip('Design e UI/UX'),
                      ],
                    ),
                    const SizedBox(height: 26),

                    // Provider Cards
                    _buildProviderCard(
                      name: 'Cursa',
                      domain: 'cursa.app',
                      badge: '100% Gratuito • Com Certificado',
                      accentColor: Colors.teal,
                      icon: Icons.school_rounded,
                      description:
                          'Plataforma completa de cursos gratuitos em tecnologia, idiomas, administração, concursos e saúde, com emissão de certificado digital e material didático de apoio.',
                      searchUrl: currentQuery.isNotEmpty
                          ? 'https://cursa.app/pt/busca?q=${Uri.encodeComponent(currentQuery)}'
                          : 'https://cursa.app/pt',
                      catalogUrl: 'https://cursa.app/pt',
                      features: const [
                        'Cursos 100% gratuitos',
                        'Certificado de conclusão incluso',
                        'Aulas em vídeo com exercícios práticos',
                      ],
                      currentQuery: currentQuery,
                    ),
                    const SizedBox(height: 18),

                    _buildProviderCard(
                      name: 'Coursera',
                      domain: 'coursera.org',
                      badge: 'Universidades Globais • Especializações',
                      accentColor: Colors.blueAccent,
                      icon: Icons.auto_stories_rounded,
                      description:
                          'Aulas ministradas por professores de instituições de prestígio internacional (USP, Stanford, Google, IBM). Oferece modalidade de acesso gratuito aos conteúdos didáticos (auditar curso).',
                      searchUrl: currentQuery.isNotEmpty
                          ? 'https://www.coursera.org/search?query=${Uri.encodeComponent(currentQuery)}'
                          : 'https://www.coursera.org',
                      catalogUrl: 'https://www.coursera.org/browse',
                      features: const [
                        'Parcerias com universidades de ponta e Big Techs',
                        'Opção de auditar cursos gratuitamente',
                        'Formação profissional e acadêmica avançada',
                      ],
                      currentQuery: currentQuery,
                    ),
                    const SizedBox(height: 18),

                    _buildProviderCard(
                      name: 'Udemy',
                      domain: 'udemy.com',
                      badge: 'Maior Marketplace do Mundo • Prática',
                      accentColor: Colors.deepPurpleAccent,
                      icon: Icons.video_library_rounded,
                      description:
                          'O maior marketplace global de aprendizado, com mais de 200 mil cursos voltados para habilidades práticas de mercado, desenvolvimento de software, finanças e certificações técnicas.',
                      searchUrl: currentQuery.isNotEmpty
                          ? 'https://www.udemy.com/courses/search/?q=${Uri.encodeComponent(currentQuery)}'
                          : 'https://www.udemy.com',
                      catalogUrl: 'https://www.udemy.com',
                      features: const [
                        'Cursos práticos e orientados a projetos',
                        'Acesso vitalício e comunidade de dúvidas',
                        'Ampla cobertura de ferramentas do mercado',
                      ],
                      currentQuery: currentQuery,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicChip(String topic) {
    final isSelected = _searchController.text.trim().toLowerCase() == topic.toLowerCase();
    return ActionChip(
      label: Text(topic),
      avatar: isSelected ? const Icon(Icons.check, size: 14) : null,
      onPressed: () {
        _searchController.text = topic;
        setState(() {});
      },
    );
  }

  Widget _buildProviderCard({
    required String name,
    required String domain,
    required String badge,
    required Color accentColor,
    required IconData icon,
    required String description,
    required String searchUrl,
    required String catalogUrl,
    required List<String> features,
    required String currentQuery,
  }) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return LiquidGlassCard(
      accent: accentColor,
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Platform Header
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: dark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(icon, color: accentColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '($domain)',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      badge,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Description
          Text(
            description,
            style: TextStyle(
              fontSize: 13.5,
              color: colors.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),

          // Feature bullets
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final f in features)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 14,
                      color: accentColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      f,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openUrl(searchUrl),
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: Text(
                    currentQuery.isNotEmpty
                        ? 'Buscar "$currentQuery" no $name'
                        : 'Buscar cursos no $name',
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () => _openUrl(catalogUrl),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Catálogo'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
