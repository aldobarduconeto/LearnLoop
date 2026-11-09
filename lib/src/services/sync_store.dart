import 'preferences_store.dart';

/// Stable identities survive different auto-increment IDs on each device.
class SyncStore {
  static const tables = [
    'summaries',
    'videos',
    'exercises',
    'flashcards',
    'podcasts',
    'studyflows',
  ];
  static const links = {
    'summaryIds': 'summaries',
    'videoIds': 'videos',
    'exerciseIds': 'exercises',
    'flashcardIds': 'flashcards',
    'podcastIds': 'podcasts',
  };
  static Future<Map<String, dynamic>> snapshot(PreferencesStore db) =>
      db.transaction((tx) async {
        final data = <String, dynamic>{};
        final identities = <String, Map<int, String>>{};
        for (final table in tables) {
          final rows = await tx.query(table);
          identities[table] = {
            for (final r in rows) r['id'] as int: r['syncId'] as String,
          };
          data[table] = rows
              .map((r) => Map<String, Object?>.from(r)..remove('id'))
              .toList();
          if (table == 'studyflows') {
            for (final row in data[table] as List) {
              for (final link in links.entries) {
                row[link.key] = (row[link.key] as String)
                    .split(',')
                    .map((id) => identities[link.value]![int.tryParse(id)])
                    .whereType<String>()
                    .toList();
              }
            }
          }
        }
        return {
          'schema': 2,
          'tables': data,
          'deleted': await tx.query('sync_deleted'),
        };
      });

  static Future<bool> merge(
    PreferencesStore db,
    Map<String, dynamic> payload,
  ) async {
    if (payload['schema'] != 2)
      throw const FormatException('Versão de sincronização incompatível.');
    return db.transaction((tx) async {
      var changed = false;
      final data = payload['tables'] as Map;
      // Validate the complete bundle before committing any changes.
      for (final table in tables) {
        final columns = tx.columns(table);
        for (final raw in data[table] as List) {
          final row = Map<String, Object?>.from(raw as Map);
          if (row.containsKey('id') ||
              row.keys.any((k) => !columns.contains(k)) ||
              row['syncId'] is! String ||
              row['syncVersion'] is! String) {
            throw const FormatException('Dados de sincronização inválidos.');
          }
        }
      }
      for (final raw in payload['deleted'] as List) {
        final tomb = Map<String, Object?>.from(raw as Map);
        final table = tomb['tableName'];
        if (!tables.contains(table) ||
            tomb['syncId'] is! String ||
            tomb['syncVersion'] is! String) {
          throw const FormatException('Exclusão inválida.');
        }
        final old = await tx.query(
          'sync_deleted',
          where: 'tableName = ? AND syncId = ?',
          whereArgs: [table, tomb['syncId']],
        );
        if (old.isNotEmpty &&
            (old.single['syncVersion'] as String).compareTo(
                  tomb['syncVersion'] as String,
                ) >=
                0)
          continue;
        await tx.delete(
          table as String,
          where: 'syncId = ?',
          whereArgs: [tomb['syncId']],
        );
        await tx.insert('sync_deleted', tomb, conflictAlgorithm: 'replace');
        changed = true;
      }
      for (final table in tables) {
        final columns = tx.columns(table);
        for (final raw in data[table] as List) {
          final row = Map<String, Object?>.from(raw as Map);
          final deleted = await tx.query(
            'sync_deleted',
            where: 'tableName = ? AND syncId = ?',
            whereArgs: [table, row['syncId']],
          );
          // Deletions win, so an offline copy cannot resurrect removed content.
          if (deleted.isNotEmpty) continue;
          final old = await tx.query(
            table,
            where: 'syncId = ?',
            whereArgs: [row['syncId']],
          );
          if (old.isNotEmpty &&
              (old.single['syncVersion'] as String).compareTo(
                    row['syncVersion'] as String,
                  ) >=
                  0)
            continue;
          if (table == 'studyflows') {
            for (final link in links.entries) {
              final ids = <int>[];
              for (final identity in row[link.key] as List) {
                final matches = await tx.query(
                  link.value,
                  columns: ['id'],
                  where: 'syncId = ?',
                  whereArgs: [identity],
                );
                if (matches.isNotEmpty) ids.add(matches.single['id'] as int);
              }
              row[link.key] = ids.join(',');
            }
          }
          if (row.keys.any((key) => !columns.contains(key)))
            throw const FormatException('Coluna inválida.');
          if (old.isEmpty) {
            await tx.insert(table, row);
          } else {
            await tx.update(
              table,
              row,
              where: 'id = ?',
              whereArgs: [old.single['id']],
            );
          }
          changed = true;
        }
      }
      // A deletion also removes dangling links in a newer local flow.
      final flows = await tx.query('studyflows');
      for (final flow in flows) {
        final updates = <String, Object?>{};
        for (final link in links.entries) {
          final existing = (await tx.query(
            link.value,
            columns: ['id'],
          )).map((row) => '${row['id']}').toSet();
          final before = flow[link.key] as String;
          final after = before.split(',').where(existing.contains).join(',');
          if (before != after) updates[link.key] = after;
        }
        if (updates.isNotEmpty) {
          await tx.update(
            'studyflows',
            updates,
            where: 'id = ?',
            whereArgs: [flow['id']],
          );
          changed = true;
        }
      }
      return changed;
    });
  }
}
