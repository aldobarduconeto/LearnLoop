import 'widgets/podcast_library_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/podcast_episode.dart';
import '../providers.dart';
import '../services/app_preferences.dart';
import '../services/podcast_service.dart';
import '../services/web_content_service.dart';
import 'widgets/study_flow_filter.dart';

class Podcasts extends ConsumerStatefulWidget {
  const Podcasts({super.key, this.showFilter = true});
  final bool showFilter;
  @override
  ConsumerState<Podcasts> createState() => _PodcastsState();
}

class _PodcastsState extends ConsumerState<Podcasts> {
  final _query = TextEditingController();
  String _language = 'Português';
  bool _busy = false;
  String? _message;
  List<PodcastEpisode> _results = [];
  int? _resultFlowId;

  @override
  void initState() {
    super.initState();
    _language = ref.read(appPreferencesProvider).language;
  }

  Future<void> _search() async {
    if (_busy) return;
    final id = ref.read(selectedStudyFlowProvider);
    final flow = (ref.read(studyFlowsProvider).asData?.value ?? [])
        .where((f) => f.id == id)
        .firstOrNull;
    final query = _query.text.trim().isNotEmpty
        ? _query.text.trim()
        : [
            flow?.subcategory ?? flow?.name ?? '',
            flow?.topic ?? '',
          ].join(' ').trim();
    if (query.isEmpty) {
      setState(
        () => _message = 'Informe um assunto ou selecione um StudyFlow.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
      _results = [];
      _resultFlowId = id;
    });
    try {
      final result = await ref
          .read(podcastServiceProvider)
          .search(
            query,
            language: flow?.language ?? _language,
            plan: flow?.plan,
          );
      if (!mounted) return;
      setState(() {
        _results = result.episodes;
        _message = result.episodes.isEmpty
            ? 'Nenhum episódio com assunto e idioma confirmados foi encontrado. ${result.warnings.join(' ')}'
            : '${result.episodes.length} episódios encontrados. Idioma conferido no feed RSS. ${result.warnings.join(' ')}';
      });
    } catch (_) {
      if (mounted)
        setState(
          () => _message = 'Não foi possível buscar podcasts. Tente novamente.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(String value) async {
    try {
      if (!PodcastService.isPublicHttps(value) ||
          !await launchUrl(
            Uri.parse(value),
            mode: LaunchMode.externalApplication,
          )) {
        throw StateError('Não foi possível abrir o link.');
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível abrir o episódio.')),
        );
    }
  }

  Future<void> _save(PodcastEpisode episode) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final db = await ref.read(appStoreProvider).records;
      await db.transaction((tx) async {
        final previous = await tx.query(
          'podcasts',
          where: 'audioUrl = ?',
          whereArgs: [episode.audioUrl],
        );
        final id = previous.isNotEmpty
            ? previous.first['id'] as int
            : await tx.insert('podcasts', episode.toMap());
        if (_resultFlowId != null) {
          final flows = await tx.query(
            'studyflows',
            where: 'id = ?',
            whereArgs: [_resultFlowId],
          );
          if (flows.isNotEmpty) {
            final ids =
                (flows.single['podcastIds'] as String)
                    .split(',')
                    .where((v) => v.isNotEmpty)
                    .toSet()
                  ..add('$id');
            await tx.update(
              'studyflows',
              {
                'podcastIds': ids.join(','),
                'updatedAt': DateTime.now().toIso8601String(),
              },
              where: 'id = ?',
              whereArgs: [_resultFlowId],
            );
          }
        }
      });
      await refreshLibrary(ref, 'podcasts');
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Podcast salvo na biblioteca.')),
        );
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível salvar o podcast.')),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _episode(PodcastEpisode episode, {required bool saved}) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: PodcastLibraryCard(
      episode: episode,
      saved: saved,
      busy: _busy,
      onPlay: () => _open(episode.audioUrl),
      onSource: () => _open(episode.sourceUrl),
      onSave: () => _save(episode),
      onDelete: () async {
        try {
          await ref.read(appStoreProvider).delete('podcasts', episode.id!);
          await refreshLibrary(ref, 'podcasts');
        } catch (_) {
          if (mounted)
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Não foi possível remover o podcast.'),
              ),
            );
        }
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(podcastsProvider);
    return Column(
      children: [
        if (widget.showFilter) const StudyFlowFilter(),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Aprenda ouvindo',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Busque episódios sobre seu assunto. Em StudyFlows de idiomas, a busca usa o idioma estudado. O áudio abre no navegador ou aplicativo de áudio.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _query,
                    enabled: !_busy,
                    decoration: const InputDecoration(
                      labelText: 'Assunto (opcional se houver um StudyFlow)',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue:
                        WebContentService.languageCodes.containsKey(_language)
                        ? _language
                        : 'Português',
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Idioma para buscas sem StudyFlow',
                    ),
                    items: WebContentService.languageCodes.keys
                        .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                        .toList(),
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _language = value!),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _search,
                      icon: const Icon(Icons.podcasts),
                      label: const Text('Buscar podcasts'),
                    ),
                  ),
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: LinearProgressIndicator(),
                    ),
                  if (_message != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(_message!),
                    ),
                  ..._results.map((e) => _episode(e, saved: false)),
                  const SizedBox(height: 20),
                  Text(
                    'Podcasts salvos',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  saved.when(
                    data: (episodes) => episodes.isEmpty
                        ? const Text('Nenhum podcast salvo neste filtro.')
                        : Column(
                            children: episodes
                                .map((e) => _episode(e, saved: true))
                                .toList(),
                          ),
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => TextButton(
                      onPressed: () => ref.invalidate(allPodcastsProvider),
                      child: const Text('Tentar carregar novamente'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }
}
