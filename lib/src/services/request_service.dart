import 'dart:async';
import 'dart:collection';
import 'package:http/http.dart' as http;

class _CachedResponse {
  _CachedResponse(this.response, this.until);
  final http.Response response;
  final DateTime until;
}

class _Job {
  _Job(this.uri, this.headers, this.done);
  final Uri uri;
  final Map<String, String> headers;
  final Completer<http.Response> done;
}

/// Shared connection pool, request coalescing and bounded downloads.
class RequestService {
  static final _maxAgeRegex = RegExp(r'max-age=(\d+)');

  RequestService({
    http.Client? client,
    this.maxConcurrent = 6,
    this.perHost = 2,
    this.maxBytes = 5 * 1024 * 1024,
  }) : _client = client ?? http.Client();
  static final shared = RequestService();
  final http.Client _client;
  final int maxConcurrent, perHost, maxBytes;
  final _pending = <_Job>[];
  final _hosts = <String, int>{};
  final _inflight = <String, Future<http.Response>>{};
  final _cache = LinkedHashMap<String, _CachedResponse>();
  final _cooldowns = LinkedHashMap<String, _CachedResponse>();
  int _active = 0;
  bool _closed = false;
  Future<http.Response> get(
    Uri uri, {
    Map<String, String> headers = const {},
    Duration ttl = const Duration(minutes: 5),
    bool refresh = false,
  }) {
    if (_closed) return Future.error(StateError('Serviço encerrado.'));
    final normalizedHeaders = {
      for (final entry in headers.entries) entry.key.toLowerCase(): entry.value,
    };
    final names = normalizedHeaders.keys.toList()..sort();
    final key =
        '$uri|${names.map((k) => '$k:${normalizedHeaders[k]}').join('|')}';
    final saved = _cache[key];
    final blocked = _cooldowns[key];
    if (blocked != null) {
      if (DateTime.now().isBefore(blocked.until))
        return Future.value(blocked.response);
      _cooldowns.remove(key);
    }
    if (!refresh && saved != null && DateTime.now().isBefore(saved.until)) {
      _cache.remove(key);
      _cache[key] = saved;
      return Future.value(saved.response);
    }
    final running = _inflight[key];
    if (running != null) return running;
    if (_pending.length >= 256)
      return Future.error(
        StateError('Fila de consultas cheia. Tente novamente.'),
      );
    final completer = Completer<http.Response>();
    late Future<http.Response> future;
    future = completer.future
        .then((incoming) {
          final response = incoming.statusCode == 304 && saved != null
              ? http.Response.bytes(
                  saved.response.bodyBytes,
                  200,
                  headers: {...saved.response.headers, ...incoming.headers},
                  request: incoming.request,
                )
              : incoming;
          if (response.statusCode == 429 || response.statusCode == 503) {
            final seconds =
                (int.tryParse(response.headers['retry-after'] ?? '') ?? 30)
                    .clamp(1, 300);
            _cooldowns[key] = _CachedResponse(
              response,
              DateTime.now().add(Duration(seconds: seconds)),
            );
            if (_cooldowns.length > 64)
              _cooldowns.remove(_cooldowns.keys.first);
          }
          final control = (response.headers['cache-control'] ?? '')
              .toLowerCase();
          final maxAge = int.tryParse(
            _maxAgeRegex.firstMatch(control)?[1] ?? '',
          );
          final effectiveTtl = control.contains('no-cache')
              ? Duration.zero
              : maxAge == null || Duration(seconds: maxAge) > ttl
              ? ttl
              : Duration(seconds: maxAge);
          if (control.contains('no-store')) _cache.remove(key);
          if (response.statusCode == 200 &&
              ttl > Duration.zero &&
              !control.contains('no-store')) {
            _cache.remove(key);
            // Bound total cached memory as well as the number of entries.
            _cache[key] = _CachedResponse(
              response,
              DateTime.now().add(effectiveTtl),
            );
            var bytes = _cache.values.fold<int>(
              0,
              (n, e) => n + e.response.bodyBytes.length,
            );
            while (_cache.length > 64 || bytes > 16 * 1024 * 1024) {
              bytes -= _cache
                  .remove(_cache.keys.first)!
                  .response
                  .bodyBytes
                  .length;
            }
          }
          return response;
        })
        .whenComplete(() {
          _inflight.remove(key);
        });
    _inflight[key] = future;
    _pending.add(
      _Job(uri, {
        ...normalizedHeaders,
        if (saved?.response.headers['etag'] case final String etag)
          'if-none-match': etag,
        if (saved?.response.headers['last-modified'] case final String modified)
          'if-modified-since': modified,
      }, completer),
    );
    _pump();
    return future;
  }

  void _pump() {
    while (!_closed && _active < maxConcurrent) {
      final index = _pending.indexWhere(
        (j) => (_hosts[j.uri.host] ?? 0) < perHost,
      );
      if (index < 0) return;
      final job = _pending.removeAt(index);
      _active++;
      _hosts.update(job.uri.host, (v) => v + 1, ifAbsent: () => 1);
      _run(job);
    }
  }

  Future<http.Response> _download(_Job job, Future<void> abort) async {
    final request = http.Request('GET', job.uri)
      ..headers.addAll(job.headers);
    final streamed = await _client.send(request);
    if ((streamed.contentLength ?? 0) > maxBytes) {
      await streamed.stream.listen((_) {}).cancel();
      throw StateError('Resposta muito grande: ${job.uri.host}');
    }
    final bytes = <int>[];
    await for (final chunk in streamed.stream) {
      if (bytes.length + chunk.length > maxBytes)
        throw StateError('Resposta muito grande: ${job.uri.host}');
      bytes.addAll(chunk);
    }
    return http.Response.bytes(
      bytes,
      streamed.statusCode,
      headers: streamed.headers,
      request: request,
    );
  }

  Future<void> _run(_Job job) async {
    final abort = Completer<void>();
    try {
      final response = await _download(job, abort.future).timeout(
        const Duration(seconds: 12),
        onTimeout: () {
          abort.complete();
          throw TimeoutException('Tempo limite: ${job.uri.host}');
        },
      );
      job.done.complete(response);
    } catch (e, stack) {
      job.done.completeError(e, stack);
    } finally {
      _active--;
      _hosts.update(job.uri.host, (v) => v - 1);
      _pump();
    }
  }

  void close() {
    _closed = true;
    _client.close();
    _cache.clear();
    _cooldowns.clear();
    for (final job in _pending) {
      job.done.completeError(StateError('Serviço encerrado.'));
    }
    _pending.clear();
  }
}
