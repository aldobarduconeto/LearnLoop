import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/video.dart';
import '../providers.dart';
import '../utils/video_location.dart';
import 'video_player_page.dart';
import 'widgets/library_widgets.dart';
import 'widgets/study_flow_filter.dart';

class Videos extends ConsumerWidget {
  const Videos({super.key, this.showFilter = true});
  final bool showFilter;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videos = ref.watch(videosProvider);
    return Scaffold(
      body: Column(
        children: [
          if (showFilter) const StudyFlowFilter(),
          Expanded(
            child: videos.when(
              data: (list) => Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LibraryTag(
                                '${list.length} vídeos na sua biblioteca',
                                icon: Icons.video_library_outlined,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Uma nova perspectiva',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Dê play no conhecimento. Escolha uma aula para continuar seus estudos.',
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (list.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Text(
                              'Sua próxima aula começa aqui.\nToque em + para adicionar um vídeo.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                          sliver: LibrarySliver(
                            itemCount: list.length,
                            itemBuilder: (_, i) => VideoLibraryCard(
                              video: list[i],
                              onPlay: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => VideoPlayerPage(
                                    title: list[i].title,
                                    url: list[i].url,
                                  ),
                                ),
                              ),
                              onDelete: () async {
                                try {
                                  await ref
                                      .read(appStoreProvider)
                                      .delete('videos', list[i].id!);
                                  await refreshLibrary(ref, 'videos');
                                } catch (_) {
                                  if (context.mounted)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Não foi possível excluir o vídeo.',
                                        ),
                                      ),
                                    );
                                }
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(
                child: FilledButton(
                  onPressed: () => ref.invalidate(allVideosProvider),
                  child: const Text('Tentar carregar novamente'),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Adicionar vídeo'),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController(), url = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Adicionar vídeo'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(
                      labelText: 'Título da aula',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Informe um título.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: url,
                    decoration: const InputDecoration(
                      labelText: 'Link do YouTube ou vídeo',
                      hintText: 'https://www.youtube.com/watch?v=…',
                    ),
                    keyboardType: TextInputType.url,
                    validator: (value) {
                      if (VideoLocation.networkUri(value ?? '') == null)
                        return 'Informe um endereço HTTP ou HTTPS válido.';
                      if (VideoLocation.isYoutube(value!) &&
                          VideoLocation.youtubeId(value) == null)
                        return 'Informe o link de um vídeo, Shorts ou transmissão.';
                      return null;
                    },
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      update(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        await ref.read(appStoreProvider).insert('videos', {
                          'title': title.text.trim(),
                          'url': url.text.trim(),
                          'createdAt': DateTime.now().toIso8601String(),
                        });
                        ref.invalidate(allVideosProvider);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      } catch (_) {
                        if (dialogContext.mounted)
                          update(() {
                            saving = false;
                            error = 'Não foi possível salvar. Tente novamente.';
                          });
                      }
                    },
              child: Text(saving ? 'Salvando…' : 'Salvar vídeo'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    url.dispose();
  }
}

class VideoLibraryCard extends StatelessWidget {
  const VideoLibraryCard({
    super.key,
    required this.video,
    required this.onPlay,
    required this.onDelete,
  });
  final Video video;
  final VoidCallback onPlay, onDelete;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final thumbnail = VideoLocation.thumbnail(video.url);
    return LibraryCard(
      onTap: onPlay,
      accent: colors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors.primary.withValues(alpha: .30),
                        colors.secondary.withValues(alpha: .12),
                      ],
                    ),
                  ),
                  child: Icon(
                    Icons.ondemand_video_rounded,
                    size: 64,
                    color: colors.primary.withValues(alpha: .5),
                  ),
                ),
                if (thumbnail != null)
                  Image.network(
                    thumbnail.toString(),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0x99080F1D)],
                    ),
                  ),
                ),
                Center(
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .94),
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, blurRadius: 20),
                      ],
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 34,
                      color: colors.primary,
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  bottom: 12,
                  child: Text(
                    VideoLocation.label(video.url),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  video.title,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Assistir à aula',
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Excluir vídeo',
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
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
