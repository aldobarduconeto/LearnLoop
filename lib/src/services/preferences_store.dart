import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';

class _WhereClause {
  final String column;
  final String operator;
  final String? likePrefix;
  final Object? expected;

  const _WhereClause({
    required this.column,
    required this.operator,
    this.likePrefix,
    this.expected,
  });

  bool matches(Map<String, Object?> row) {
    final actual = row[column];
    if (operator == 'LIKE') {
      if (likePrefix == null) return false;
      return '$actual'.startsWith(likePrefix!);
    }
    return operator == '!=' ? actual != expected : actual == expected;
  }
}

class _ClauseTemplate {
  final String column;
  final String op;
  const _ClauseTemplate({required this.column, required this.op});
}

/// Compatibility repository: structured records persisted exclusively with
/// SharedPreferencesAsync. Transactions publish one snapshot after success.
class PreferencesStore {
  PreferencesStore(
    this.preferences, [
    Map<String, dynamic>? initial,
    this.isDraft = false,
  ]) : _state = initial ?? {};
  static const storageKey = 'learnloop.data.v1';
  static final _andClauseRegex = RegExp(r'\s+AND\s+', caseSensitive: false);
  static final _whereExprRegex = RegExp(
    r'^(\w+)\s*(!=|=|LIKE)\s*\?$',
    caseSensitive: false,
  );
  static final _templateCache = <String, List<_ClauseTemplate>>{};
  List<Map<String, Object?>>? _lastSerializedFiles;
  List<Map<String, Object?>>? _encodedFiles;

  final SharedPreferencesAsync preferences;
  final bool isDraft;
  Map<String, dynamic> _state;
  final Set<String> _clonedTables = <String>{};
  Future<void> _writes = Future.value();
  bool _dirty = false;
  final _orderedTables = <String, Future<List<Map<String, Object?>>>>{};

  Future<List<Map<String, Object?>>> readOrderedTable(String table) {
    final order = table == 'settings' ? 'key ASC' : 'id DESC';
    if (isDraft) return query(table, orderBy: order);
    return _orderedTables.putIfAbsent(
      table,
      () => query(table, orderBy: order),
    );
  }

  bool get isOpen => true;
  Future<void> verifyPersisted() async {
    if (await preferences.getString(storageKey) != _serialize(_state)) {
      throw StateError(
        'Não foi possível confirmar a migração. Os arquivos anteriores foram preservados.',
      );
    }
  }

  static const synced = [
    'summaries',
    'videos',
    'exercises',
    'flashcards',
    'podcasts',
    'studyflows',
  ];
  static const schema = {
    'summaries': 'id title content createdAt syncId syncVersion',
    'videos': 'id title url createdAt syncId syncVersion',
    'exercises':
        'id question options correctIndex createdAt difficulty categoryId subcategory sourceUrl explanation syncId syncVersion',
    'flashcards':
        'id question answer createdAt difficulty categoryId subcategory sourceUrl syncId syncVersion',
    'podcasts':
        'id title show audioUrl sourceUrl feedUrl language description createdAt syncId syncVersion',
    'studyflows':
        'id name description categoryId subcategory language videoIds exerciseIds flashcardIds createdAt updatedAt level topic summaryIds podcastIds syncId syncVersion',
    'settings': 'key value',
    'user_files': 'id name extension size content original createdAt',
    'web_articles': 'url title content source',
    'web_article_sets': 'cacheKey articleUrl position',
    'sync_deleted': 'tableName syncId syncVersion',
  };
  List<Map<String, Object?>> _rows(String table) {
    if (!schema.containsKey(table))
      throw ArgumentError('Tabela desconhecida: $table');
    return _state[table] as List<Map<String, Object?>>? ?? const [];
  }

  List<Map<String, Object?>> _mutableRows(String table) {
    final current = _rows(table);
    if (isDraft && _clonedTables.add(table)) {
      final cloned = current
          .map((row) => Map<String, Object?>.from(row))
          .toList();
      _state[table] = cloned;
      return cloned;
    }
    return current;
  }

  static Object? encodeValue(Object? value) =>
      value is Uint8List ? {'__bytes': base64Encode(value)} : value;
  static Map<String, dynamic> decode(String text) {
    final raw = jsonDecode(text) as Map;
    return {
      for (final entry in raw.entries)
        entry.key as String: entry.key == 'user_files'
            ? (entry.value as List)
                  .map(
                    (r) => Map<String, Object?>.from(
                      (r as Map).map(
                        (k, v) => MapEntry(
                          k as String,
                          v is Map && v.containsKey('__bytes')
                              ? base64Decode(v['__bytes'] as String)
                              : v,
                        ),
                      ),
                    ),
                  )
                  .toList()
            : (entry.value as List)
                  .map((r) => Map<String, Object?>.from(r as Map))
                  .toList(),
    };
  }

  String _serialize(Map<String, dynamic> state) {
    final files = state['user_files'] as List<Map<String, Object?>>?;
    // Copy-on-write keeps this list stable across unrelated transactions.
    if (!identical(files, _lastSerializedFiles)) {
      _encodedFiles = files
          ?.map(
            (row) => row.map((key, value) => MapEntry(key, encodeValue(value))),
          )
          .toList();
      _lastSerializedFiles = files;
    }
    return jsonEncode({
      ...state,
      if (files != null) 'user_files': _encodedFiles,
    });
  }

  Future<T> transaction<T>(Future<T> Function(PreferencesStore) action) {
    final result = _writes.then((_) async {
      final draft = PreferencesStore(
        preferences,
        Map<String, dynamic>.from(_state),
        true,
      );
      final result = await action(draft);
      if (draft._dirty) {
        await preferences.setString(storageKey, _serialize(draft._state));
        _state = draft._state;
        for (final table in draft._clonedTables) {
          _orderedTables.remove(table);
        }
      }
      return result;
    });
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  static List<_WhereClause> _parseWhere(String where, List<Object?>? args) {
    var templates = _templateCache[where];
    if (templates == null) {
      final clauses = where.split(_andClauseRegex);
      final parsedTemplates = <_ClauseTemplate>[];
      for (var i = 0; i < clauses.length; i++) {
        final match = _whereExprRegex.firstMatch(clauses[i].trim());
        if (match == null) throw ArgumentError('Filtro não suportado: $where');
        final col = match[1]!;
        final op = match[2]!.toUpperCase();
        parsedTemplates.add(_ClauseTemplate(column: col, op: op));
      }
      if (_templateCache.length >= 128) _templateCache.clear();
      _templateCache[where] = templates = parsedTemplates;
    }

    if (templates.length != (args?.length ?? 0)) {
      throw ArgumentError('Filtro não suportado: $where');
    }

    final parsed = <_WhereClause>[];
    for (var i = 0; i < templates.length; i++) {
      final t = templates[i];
      if (t.op == 'LIKE') {
        final pattern = args![i] as String;
        final prefix = pattern.endsWith('%')
            ? pattern.substring(0, pattern.length - 1)
            : null;
        parsed.add(
          _WhereClause(column: t.column, operator: t.op, likePrefix: prefix),
        );
      } else {
        parsed.add(
          _WhereClause(column: t.column, operator: t.op, expected: args![i]),
        );
      }
    }
    return parsed;
  }

  Future<List<Map<String, Object?>>> query(
    String table, {
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
    int? offset,
    bool? distinct,
    String? groupBy,
    String? having,
  }) async {
    if (groupBy != null || having != null)
      throw UnsupportedError('Agrupamento não suportado');
    final sourceRows = _rows(table);

    // Fast-path para consultas diretas por ID ou KEY única (evita cópia de lista e ordenação desnecessária)
    if (where == 'id = ?' && whereArgs != null && whereArgs.length == 1) {
      final targetId = whereArgs[0];
      for (final r in sourceRows) {
        if (r['id'] == targetId) {
          final row = columns == null
              ? Map<String, Object?>.from(r)
              : {for (final c in columns) c: r[c]};
          return [row];
        }
      }
      return const [];
    }

    if (where == 'key = ?' &&
        whereArgs != null &&
        whereArgs.length == 1 &&
        table == 'settings') {
      final targetKey = whereArgs[0];
      for (final r in sourceRows) {
        if (r['key'] == targetKey) {
          final row = columns == null
              ? Map<String, Object?>.from(r)
              : {for (final c in columns) c: r[c]};
          return [row];
        }
      }
      return const [];
    }

    if (where == null && orderBy == null && offset == null && limit == null) {
      return columns == null
          ? sourceRows.map((r) => Map<String, Object?>.from(r)).toList()
          : sourceRows.map((r) => {for (final c in columns) c: r[c]}).toList();
    }

    final List<Map<String, Object?>> matched;
    if (where == null) {
      matched = List<Map<String, Object?>>.of(sourceRows);
    } else {
      final parsed = _parseWhere(where, whereArgs);
      matched = sourceRows
          .where((r) => parsed.every((c) => c.matches(r)))
          .toList();
    }
    if (orderBy != null && matched.length > 1) {
      final parts = orderBy.split(' ');
      final column = parts.first;
      final desc = parts.last.toUpperCase() == 'DESC';
      matched.sort((a, b) {
        final x = a[column], y = b[column];
        if (x is num && y is num) {
          return desc ? y.compareTo(x) : x.compareTo(y);
        }
        if (x is String && y is String) {
          return desc ? y.compareTo(x) : x.compareTo(y);
        }
        if (x == null && y == null) return 0;
        if (x == null) return desc ? 1 : -1;
        if (y == null) return desc ? -1 : 1;
        final n = '$x'.compareTo('$y');
        return desc ? -n : n;
      });
    }
    Iterable<Map<String, Object?>> slice = matched;
    if (offset != null) slice = slice.skip(offset);
    if (limit != null) slice = slice.take(limit);
    return columns == null
        ? slice.map((r) => Map<String, Object?>.from(r)).toList()
        : slice.map((r) => {for (final c in columns) c: r[c]}).toList();
  }

  Set<String> columns(String table) => schema[table]!.split(' ').toSet();
  static final _random = Random.secure();
  static String _identity() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  static String version() =>
      '${DateTime.fromMillisecondsSinceEpoch(DateTime.now().millisecondsSinceEpoch, isUtc: true).toIso8601String()}-${_identity()}';
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    Object? conflictAlgorithm,
  }) async {
    if (!isDraft)
      return transaction(
        (tx) => tx.insert(table, values, conflictAlgorithm: conflictAlgorithm),
      );
    final rows = _mutableRows(table);
    final keys = switch (table) {
      'settings' => const ['key'],
      'web_articles' => const ['url'],
      'web_article_sets' => const ['cacheKey', 'articleUrl'],
      'sync_deleted' => const ['tableName', 'syncId'],
      _ => const ['id'],
    };
    final old = rows.indexWhere(
      (r) => keys.every((k) => values[k] != null && r[k] == values[k]),
    );
    if (old >= 0) {
      if ('$conflictAlgorithm'.endsWith('ignore'))
        return rows[old]['id'] as int? ?? 0;
      if (!'$conflictAlgorithm'.endsWith('replace'))
        throw StateError('Registro duplicado');
      rows.removeAt(old);
    }
    final row = Map<String, Object?>.from(values);
    if (keys.first == 'id') {
      final counters = _mutableRows('settings');
      final key = '__sequence:$table';
      final previous = counters.where((r) => r['key'] == key).firstOrNull;
      final highest = rows.fold<int>(0, (n, r) => max(n, r['id'] as int? ?? 0));
      row['id'] ??=
          max(highest, int.tryParse('${previous?['value']}') ?? 0) + 1;
      if (previous != null) counters.remove(previous);
      counters.add({
        'key': key,
        'value':
            '${max(max(highest, int.tryParse('${previous?['value']}') ?? 0), row['id'] as int)}',
      });
    }
    if (synced.contains(table)) {
      row['syncId'] ??= _identity();
      row['syncVersion'] ??= version();
    }
    rows.add(row);
    _dirty = true;
    return row['id'] as int? ?? 0;
  }

  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    if (!isDraft)
      return transaction(
        (tx) => tx.update(table, values, where: where, whereArgs: whereArgs),
      );
    final clauses = where == null
        ? const <_WhereClause>[]
        : _parseWhere(where, whereArgs);
    var count = 0;
    for (final row in _mutableRows(table)) {
      if (!clauses.every((clause) => clause.matches(row))) continue;
      final before = row['syncVersion'];
      row.addAll(values);
      if (synced.contains(table) && before == row['syncVersion'])
        row['syncVersion'] = version();
      _dirty = true;
      count++;
    }
    return count;
  }

  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    if (!isDraft)
      return transaction(
        (tx) => tx.delete(table, where: where, whereArgs: whereArgs),
      );
    final rows = _mutableRows(table);
    final clauses = where == null
        ? const <_WhereClause>[]
        : _parseWhere(where, whereArgs);
    final removed = rows
        .where((row) => clauses.every((clause) => clause.matches(row)))
        .toList();
    for (final row in removed) {
      rows.remove(row);
      _dirty = true;
      if (synced.contains(table))
        await insert('sync_deleted', {
          'tableName': table,
          'syncId': row['syncId'],
          'syncVersion': version(),
        }, conflictAlgorithm: 'replace');
    }
    return removed.length;
  }
}
