import 'dart:convert';

String youtubeEmbedDocument(String videoId, String origin) {
  if (!RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(videoId))
    throw ArgumentError('ID inválido');
  final id = jsonEncode(videoId);
  final site = jsonEncode(origin);
  return """<!doctype html><html><head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>html,body,#player{width:100%;height:100%;margin:0;background:#080f1d;overflow:hidden}</style>
</head><body><div id="player"></div><script>
var player;
function report(kind, value) {
  if (window.flutter_inappwebview) window.flutter_inappwebview.callHandler('playerEvent', kind, value);
}
function onYouTubeIframeAPIReady() {
  player = new YT.Player('player', {width:'100%',height:'100%',videoId:$id,
    playerVars:{playsinline:1,controls:1,fs:1,rel:0,origin:$site},
    events:{onReady:function(){report('ready',0)},onError:function(e){report('error',e.data)}}});
}
</script><script src="https://www.youtube.com/iframe_api"></script></body></html>""";
}

String youtubePlaybackError(int code) => switch (code) {
  100 => 'Este vídeo foi removido ou é privado.',
  101 || 150 => 'O autor permite assistir a este vídeo somente no YouTube.',
  153 => 'O YouTube não conseguiu verificar a identidade deste player.',
  2 => 'O endereço deste vídeo do YouTube é inválido.',
  _ => 'O YouTube não conseguiu reproduzir este vídeo (erro $code).',
};
