import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../../services/app_data_paths.dart';
import '../../services/youtube_embed_document.dart';

class YoutubeEmbed extends StatefulWidget {
  const YoutubeEmbed({
    super.key,
    required this.videoId,
    required this.onError,
    required this.onReady,
    required this.onFullscreen,
  });
  final String videoId;
  final ValueChanged<String> onError;
  final VoidCallback onReady;
  final ValueChanged<bool> onFullscreen;
  @override
  State<YoutubeEmbed> createState() => _YoutubeEmbedState();
}

class _YoutubeEmbedState extends State<YoutubeEmbed>
    with WidgetsBindingObserver {
  InAppWebViewController? _controller;
  WebViewEnvironment? _environment;
  HttpServer? _server;
  Timer? _timeout;
  String? _url;
  bool _prepared = false;
  late String _html;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      var origin = 'https://com.awesome.learnloop';
      if (defaultTargetPlatform == TargetPlatform.windows) {
        if (await WebViewEnvironment.getAvailableVersion() == null) {
          throw StateError(
            'Instale o Microsoft Edge WebView2 Runtime para assistir dentro do aplicativo.',
          );
        }
        final folder = await AppDataPaths.directory;
        _environment = await WebViewEnvironment.create(
          settings: WebViewEnvironmentSettings(
            userDataFolder: '${folder.path}/youtube-webview',
          ),
        );
        if (!mounted) {
          await _environment?.dispose();
          return;
        }
        // Windows loadData ignores baseUrl. A loopback document supplies a real
        // origin/Referer for the iframe instead of using opaque about:blank.
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        if (!mounted) {
          await server.close(force: true);
          return;
        }
        _server = server;
        origin = 'http://127.0.0.1:${server.port}';
        _url = '$origin/player';
        server.listen((request) async {
          if (request.method == 'GET' && request.uri.path == '/player') {
            request.response.headers.contentType = ContentType.html;
            request.response.headers.set(
              'Referrer-Policy',
              'strict-origin-when-cross-origin',
            );
            request.response.write(_html);
          } else {
            request.response.statusCode = HttpStatus.notFound;
          }
          await request.response.close();
        });
      }
      _html = youtubeEmbedDocument(widget.videoId, origin);
      if (!mounted) return;
      _timeout = Timer(const Duration(seconds: 25), () {
        if (mounted)
          widget.onError(
            'O vídeo demorou para carregar. Confira sua conexão e tente novamente.',
          );
      });
      setState(() => _prepared = true);
    } catch (e) {
      if (mounted)
        widget.onError(
          e is StateError
              ? e.message.toString()
              : 'Não foi possível iniciar o player do YouTube.',
        );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _controller
          ?.evaluateJavascript(
            source:
                'if(window.player && player.pauseVideo) player.pauseVideo();',
          )
          .catchError((_) => null);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timeout?.cancel();
    _server?.close(force: true);
    _environment?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_prepared) return const Center(child: CircularProgressIndicator());
    return InAppWebView(
      webViewEnvironment: _environment,
      initialUrlRequest: _url == null ? null : URLRequest(url: WebUri(_url!)),
      initialData: _url != null
          ? null
          : InAppWebViewInitialData(
              data: _html,
              baseUrl: WebUri('https://com.awesome.learnloop/'),
            ),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        allowsInlineMediaPlayback: true,
        mediaPlaybackRequiresUserGesture: true,
        transparentBackground: false,
      ),
      onWebViewCreated: (controller) {
        _controller = controller;
        controller.addJavaScriptHandler(
          handlerName: 'playerEvent',
          callback: (args) {
            if (!mounted || args.isEmpty) return null;
            if (args.first == 'ready') {
              _timeout?.cancel();
              widget.onReady();
            }
            if (args.first == 'error') {
              _timeout?.cancel();
              widget.onError(
                youtubePlaybackError(
                  (args.length > 1 ? args[1] as num? : null)?.toInt() ?? 0,
                ),
              );
            }
            return null;
          },
        );
      },
      onReceivedError: (_, request, error) {
        if (request.isForMainFrame == true && mounted) {
          _timeout?.cancel();
          widget.onError(
            'Não foi possível carregar o YouTube. Confira sua conexão.',
          );
        }
      },
      onEnterFullscreen: (_) => widget.onFullscreen(true),
      onExitFullscreen: (_) => widget.onFullscreen(false),
    );
  }
}
