import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../utils/video_location.dart';
import 'widgets/library_widgets.dart';
import 'widgets/youtube_embed.dart';

class VideoPlayerPage extends StatefulWidget {
  const VideoPlayerPage({super.key, required this.title, required this.url});
  final String title, url;
  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  String? _error;
  bool _ready = false, _fullscreen = false;
  int _generation = 0;
  GlobalKey _youtubeKey = GlobalKey();
  bool get _youtube => VideoLocation.isYoutube(widget.url);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  Future<void> _initialize() async {
    final generation = ++_generation;
    final old = _controller;
    _controller = null;
    if (old != null) await old.dispose();
    if (!mounted || generation != _generation) return;
    setState(() {
      _error = null;
      _ready = false;
      _youtubeKey = GlobalKey();
    });
    final uri = VideoLocation.networkUri(widget.url);
    if (uri == null ||
        (_youtube && VideoLocation.youtubeId(widget.url) == null)) {
      setState(() => _error = 'Informe um endereço de vídeo válido.');
      return;
    }
    if (_youtube) {
      if (defaultTargetPlatform == TargetPlatform.linux)
        setState(
          () => _error = 'Assista a este vídeo no YouTube pelo botão abaixo.',
        );
      return;
    }
    try {
      final controller = VideoPlayerController.networkUrl(uri);
      _controller = controller;
      await controller.initialize().timeout(const Duration(seconds: 20));
      if (!mounted || generation != _generation) return;
      setState(() => _ready = true);
    } catch (_) {
      if (mounted && generation == _generation)
        setState(
          () => _error =
              'Não foi possível abrir este vídeo. Confira a conexão e se o endereço aponta para um arquivo de mídia compatível.',
        );
    }
  }

  Future<void> _openExternal() async {
    final uri = VideoLocation.networkUri(widget.url);
    try {
      if (uri == null ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication))
        throw StateError('link');
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível abrir o link.')),
        );
    }
  }

  void _fullscreenChanged(bool value) {
    if (!mounted || _fullscreen == value) return;
    setState(() => _fullscreen = value);
    SystemChrome.setEnabledSystemUIMode(
      value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _controller?.pause();
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    if (_fullscreen)
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Widget _failure(String message) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.play_disabled_rounded,
            size: 40,
            color: Colors.white70,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _initialize,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
              FilledButton.icon(
                onPressed: _openExternal,
                icon: const Icon(Icons.open_in_new),
                label: Text(_youtube ? 'Abrir no YouTube' : 'Abrir vídeo'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  Widget _player() {
    if (_error != null) return _failure(_error!);
    if (_youtube)
      return Stack(
        children: [
          Positioned.fill(
            child: YoutubeEmbed(
              key: _youtubeKey,
              videoId: VideoLocation.youtubeId(widget.url)!,
              onError: (e) {
                if (mounted) setState(() => _error = e);
              },
              onReady: () {
                if (mounted) setState(() => _ready = true);
              },
              onFullscreen: _fullscreenChanged,
            ),
          ),
          if (!_ready)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(minHeight: 3),
            ),
        ],
      );
    final controller = _controller;
    if (!_ready || controller == null)
      return const Center(child: CircularProgressIndicator());
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        if (value.hasError)
          return _failure(
            'A reprodução foi interrompida. Tente novamente ou abra o vídeo no navegador.',
          );
        return Center(
          child: AspectRatio(
            aspectRatio: value.aspectRatio > 0 ? value.aspectRatio : 16 / 9,
            child: Stack(
              alignment: Alignment.center,
              children: [
                VideoPlayer(controller),
                if (value.isBuffering) const CircularProgressIndicator(),
              ],
            ),
          ),
        );
      },
    );
  }

  String _time(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return duration.inHours > 0
        ? '${duration.inHours}:$minutes:$seconds'
        : '$minutes:$seconds';
  }

  Future<void> _seek(int seconds) async {
    final controller = _controller!;
    final milliseconds =
        (controller.value.position.inMilliseconds + seconds * 1000).clamp(
          0,
          controller.value.duration.inMilliseconds,
        );
    await controller.seekTo(Duration(milliseconds: milliseconds));
  }

  Widget _controls() {
    final controller = _controller;
    if (_youtube || controller == null || !_ready || _error != null)
      return const SizedBox.shrink();
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) => Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            VideoProgressIndicator(
              controller,
              allowScrubbing: true,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                  tooltip: value.isPlaying ? 'Pausar' : 'Reproduzir',
                  onPressed: () async {
                    if (value.isPlaying) {
                      await controller.pause();
                    } else {
                      if (value.position >= value.duration)
                        await controller.seekTo(Duration.zero);
                      await controller.play();
                    }
                  },
                  icon: Icon(
                    value.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                ),
                IconButton(
                  tooltip: 'Voltar 10 segundos',
                  onPressed: () => _seek(-10),
                  icon: const Icon(Icons.replay_10),
                ),
                IconButton(
                  tooltip: 'Avançar 10 segundos',
                  onPressed: () => _seek(10),
                  icon: const Icon(Icons.forward_10),
                ),
                Text('${_time(value.position)} / ${_time(value.duration)}'),
                IconButton(
                  tooltip: value.volume == 0 ? 'Ativar som' : 'Silenciar',
                  onPressed: () =>
                      controller.setVolume(value.volume == 0 ? 1 : 0),
                  icon: Icon(
                    value.volume == 0
                        ? Icons.volume_off_outlined
                        : Icons.volume_up_outlined,
                  ),
                ),
                PopupMenuButton<double>(
                  tooltip: 'Velocidade',
                  initialValue: value.playbackSpeed,
                  onSelected: controller.setPlaybackSpeed,
                  itemBuilder: (_) => [
                    for (final speed in [.5, .75, 1.0, 1.25, 1.5, 2.0])
                      PopupMenuItem(value: speed, child: Text('${speed}x')),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('${value.playbackSpeed}x'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_fullscreen,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _fullscreenChanged(false);
    },
    child: Scaffold(
      appBar: _fullscreen
          ? null
          : AppBar(
              title: const Text('Sala de vídeo'),
              actions: [
                IconButton(
                  tooltip: 'Abrir original',
                  onPressed: _openExternal,
                  icon: const Icon(Icons.open_in_new),
                ),
              ],
            ),
      body: SafeArea(
        child: _fullscreen
            ? Column(
                children: [
                  Expanded(
                    child: ColoredBox(
                      color: const Color(0xFF080F1D),
                      child: _player(),
                    ),
                  ),
                  _controls(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: 'Sair da tela cheia',
                      onPressed: () => _fullscreenChanged(false),
                      icon: const Icon(Icons.fullscreen_exit),
                    ),
                  ),
                ],
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          LibraryTag(
                            _youtube ? 'YouTube' : 'Vídeo',
                            icon: Icons.play_circle_outline,
                          ),
                          const LibraryTag(
                            'Momento de aprender',
                            icon: Icons.auto_awesome_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 20),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: ColoredBox(
                          color: const Color(0xFF080F1D),
                          child: LayoutBuilder(
                            builder: (context, c) => SizedBox(
                              height: (c.maxWidth * 9 / 16).clamp(240, 650),
                              child: _player(),
                            ),
                          ),
                        ),
                      ),
                      _controls(),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          Text(
                            _youtube
                                ? 'Controles, legendas e qualidade no player do YouTube.'
                                : 'Use os controles para estudar no seu ritmo.',
                          ),
                          TextButton.icon(
                            onPressed: () => _fullscreenChanged(true),
                            icon: const Icon(Icons.fullscreen),
                            label: const Text('Tela cheia'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: _openExternal,
                        icon: const Icon(Icons.open_in_new),
                        label: Text(
                          _youtube
                              ? 'Continuar no YouTube'
                              : 'Abrir vídeo original',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    ),
  );
}
