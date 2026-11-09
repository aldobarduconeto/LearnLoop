import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'app_settings.dart';
import 'app_store.dart';
import 'learning_progress.dart';
import 'sync_store.dart';

final lanSyncProvider = ChangeNotifierProvider((ref) {
  final service = LanSyncService(ref.read(learningProgressProvider));
  service.load();
  return service;
});

/// Opt-in, authenticated LAN exchange. No discovery or cloud service is used.
class LanSyncService extends ChangeNotifier {
  LanSyncService(this.progress);
  final LearningProgress progress;
  static const port = 45831;
  static const maxBytes = 8 * 1024 * 1024;
  bool ready = false, enabled = false, busy = false;
  bool _disposed = false;
  String host = '', code = '', status = 'Sincronização desativada.';
  List<String> addresses = [];
  DateTime? lastSync;
  int revision = 0;
  HttpServer? _server;
  HttpClient? _client;
  Timer? _timer;
  Future<void> _requests = Future.value();

  static bool isPrivateAddress(String value) {
    final address = InternetAddress.tryParse(value);
    if (address == null || address.type != InternetAddressType.IPv4)
      return false;
    final b = address.rawAddress;
    return b[0] == 10 ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    try {
      final prefs = await AppSettings.getInstance();
      host = prefs.getString('lan_sync_host') ?? '';
      code = prefs.getString('lan_sync_code') ?? '';
      if (prefs.getBool('lan_sync_enabled') ?? false) {
        await configure(true, host, code);
      }
    } catch (_) {
      status =
          'Não foi possível iniciar a sincronização. Verifique a rede e tente ativar novamente.';
    }
    ready = true;
    _notify();
  }

  Future<void> configure(bool active, String peer, String secret) async {
    if (busy) throw StateError('Aguarde a sincronização atual.');
    peer = peer.trim();
    secret = secret.trim();
    if (active && peer.isNotEmpty && !isPrivateAddress(peer)) {
      throw const FormatException(
        'Use um endereço IPv4 privado da mesma rede, como 192.168.1.10.',
      );
    }
    if (active &&
        peer.isNotEmpty &&
        !RegExp(r'^[a-fA-F0-9]{32}$').hasMatch(secret)) {
      throw const FormatException(
        'Cole o código de 32 caracteres exibido no dispositivo principal.',
      );
    }
    await _stop();
    if (_disposed) return;
    enabled = false;
    host = peer;
    code = secret;
    try {
      if (active) {
        if (host.isEmpty) {
          if (!RegExp(r'^[a-fA-F0-9]{32}$').hasMatch(code)) {
            final random = Random.secure();
            code = List.generate(
              16,
              (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
            ).join();
          }
          final interfaces = await NetworkInterface.list(
            type: InternetAddressType.IPv4,
          );
          addresses = interfaces
              .expand((i) => i.addresses)
              .map((a) => a.address)
              .where(isPrivateAddress)
              .toList();
          if (addresses.isEmpty)
            throw StateError('Conecte este dispositivo a uma rede local.');
          _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
          _server!.listen((request) {
            _requests = _requests
                .then((_) => _handle(request))
                .catchError((Object _) {});
          });
          status = 'Aguardando outro dispositivo na mesma rede.';
        } else {
          status = 'Conectando ao dispositivo principal…';
          _timer = Timer.periodic(const Duration(seconds: 10), (_) => sync());
        }
      } else {
        status =
            'Sincronização desativada. Os estudos permanecem neste dispositivo.';
      }
      final prefs = await AppSettings.getInstance();
      if (!await prefs.setString('lan_sync_host', host) ||
          !await prefs.setString('lan_sync_code', code) ||
          !await prefs.setBool('lan_sync_enabled', active)) {
        throw StateError('Não foi possível salvar a configuração.');
      }
      enabled = active;
      _notify();
      if (enabled && host.isNotEmpty) await sync();
    } catch (_) {
      await _stop();
      status = 'Não foi possível ativar. Verifique a rede e a porta $port.';
      _notify();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _snapshot() async {
    final data = await SyncStore.snapshot(await AppStore.instance.records);
    data['progress'] = await progress.syncSnapshot();
    return data;
  }

  Future<void> _merge(Map<String, dynamic> data) async {
    if (await SyncStore.merge(await AppStore.instance.records, data))
      revision++;
    await progress.mergeSync(
      Map<String, dynamic>.from(data['progress'] as Map),
    );
  }

  static Future<Map<String, dynamic>> readPayload(
    Stream<List<int>> stream,
  ) async {
    final bytes = <int>[];
    await for (final chunk in stream.timeout(const Duration(seconds: 15))) {
      if (bytes.length + chunk.length > maxBytes)
        throw const FormatException('Dados excedem o limite de 8 MB.');
      bytes.addAll(chunk);
    }
    return Map<String, dynamic>.from(jsonDecode(utf8.decode(bytes)) as Map);
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      if (!enabled ||
          !isPrivateAddress(
            request.connectionInfo?.remoteAddress.address ?? '',
          ) ||
          request.headers.value('X-LearnLoop-Code') != code) {
        request.response.statusCode = HttpStatus.forbidden;
        return;
      }
      if (request.method != 'POST' || request.uri.path != '/learnloop/sync') {
        request.response.statusCode = HttpStatus.notFound;
        return;
      }
      busy = true;
      _notify();
      await _merge(await readPayload(request));
      final body = utf8.encode(jsonEncode(await _snapshot()));
      if (body.length > maxBytes)
        throw const FormatException('Biblioteca excede 8 MB.');
      request.response.headers.contentType = ContentType.json;
      request.response.add(body);
      lastSync = DateTime.now();
      status = 'StudyFlows, materiais e progresso sincronizados.';
    } catch (_) {
      request.response.statusCode = HttpStatus.badRequest;
      status = 'Falha na troca de dados. Tente sincronizar novamente.';
    } finally {
      await request.response.close();
      busy = false;
      _notify();
    }
  }

  Future<void> sync() async {
    if (!enabled || host.isEmpty || busy || _disposed) return;
    busy = true;
    _notify();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    _client = client;
    try {
      final body = utf8.encode(jsonEncode(await _snapshot()));
      if (body.length > maxBytes)
        throw const FormatException('Biblioteca excede 8 MB.');
      final request = await client.postUrl(
        Uri(scheme: 'http', host: host, port: port, path: '/learnloop/sync'),
      );
      request.followRedirects = false;
      request.headers.set('X-LearnLoop-Code', code);
      request.headers.contentType = ContentType.json;
      request.add(body);
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      if (response.statusCode != HttpStatus.ok)
        throw StateError('Falha no pareamento.');
      await _merge(await readPayload(response));
      lastSync = DateTime.now();
      status = 'StudyFlows, materiais e progresso sincronizados.';
    } catch (_) {
      status =
          'Sem conexão. Confira o IP, o código e a rede. Nova tentativa em 10 segundos; seus dados locais estão disponíveis.';
    } finally {
      client.close(force: true);
      if (identical(_client, client)) _client = null;
      busy = false;
      _notify();
    }
  }

  Future<void> _stop() async {
    _timer?.cancel();
    _timer = null;
    _client?.close(force: true);
    _client = null;
    await _server?.close(force: true);
    _server = null;
    await _requests;
  }

  @override
  void dispose() {
    _disposed = true;
    enabled = false;
    unawaited(_stop());
    super.dispose();
  }
}
