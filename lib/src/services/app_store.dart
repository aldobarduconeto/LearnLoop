import 'preferences_store.dart';
import 'legacy_data_migration.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/study_flow.dart';
import 'app_settings.dart';

class AppStore {
  Future<void> importStudyDocument({
    required Map<String, Object?> file,
    required Map<String, Object?> summary,
    required List<Map<String, Object?>> cards,
    required List<Map<String, Object?>> exercises,
    int? studyFlowId,
  }) async {
    final db = await records;
    await db.transaction((txn) async {
      Map<String, Object?>? flow;
      if (studyFlowId != null) {
        final rows = await txn.query(
          'studyflows',
          where: 'id = ?',
          whereArgs: [studyFlowId],
        );
        if (rows.isEmpty)
          throw StateError('O estudo selecionado não existe mais.');
        flow = rows.single;
      }
      await txn.insert('user_files', file);
      final links = <String, Object?>{};
      for (final entry in {
        'summaryIds': ('summaries', [summary]),
        'flashcardIds': ('flashcards', cards),
        'exerciseIds': ('exercises', exercises),
      }.entries) {
        final ids = <String>[];
        for (final row in entry.value.$2) {
          ids.add('${await txn.insert(entry.value.$1, row)}');
        }
        links[entry.key] = [
          if (flow != null)
            ...('${flow[entry.key] ?? ''}')
                .split(',')
                .where((id) => id.isNotEmpty),
          ...ids,
        ].join(',');
      }
      if (flow != null)
        await txn.update(
          'studyflows',
          {...links, 'updatedAt': DateTime.now().toIso8601String()},
          where: 'id = ?',
          whereArgs: [studyFlowId],
        );
    });
  }

  AppStore._();
  AppStore.withRecords(PreferencesStore database) : _store = database;
  static final AppStore instance = AppStore._();
  PreferencesStore? _store;
  Future<PreferencesStore>? _opening;

  Future<PreferencesStore> get records async {
    if (_store != null) return _store!;
    try {
      return _store = await (_opening ??= _initialize());
    } finally {
      _opening = null;
    }
  }

  Future<PreferencesStore> _initialize() async {
    final preferences = SharedPreferencesAsync();
    final stored = await preferences.getString(PreferencesStore.storageKey);
    if (stored != null) {
      final repository = PreferencesStore(
        preferences,
        PreferencesStore.decode(stored),
      );
      await _removeLegacyFiles(repository);
      return repository;
    }
    final initial = await LegacyDataMigration.read();
    final repository = PreferencesStore(preferences);
    await repository.transaction((tx) async {
      for (final entry in initial.entries) {
        for (final row in entry.value) {
          await tx.insert(entry.key, row, conflictAlgorithm: 'replace');
        }
      }
      await tx.insert('settings', {
        'key': 'storage-migrated-v1',
        'value': 'true',
      });
    });
    // Read back the committed preference value before deleting source files.
    if (await preferences.getString(PreferencesStore.storageKey) == null)
      throw StateError('A migração não foi confirmada.');
    await _removeLegacyFiles(repository);
    return repository;
  }

  Future<void> _removeLegacyFiles(PreferencesStore repository) async {
    final marker = await repository.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['legacy-files-removed-v1'],
    );
    if (marker.isNotEmpty) return;
    await repository.verifyPersisted();
    await LegacyDataMigration.removeFiles();
    await repository.insert('settings', {
      'key': 'legacy-files-removed-v1',
      'value': 'true',
    });
  }

  Future<int> insert(String table, Map<String, Object?> values) async {
    return (await records).insert(table, values);
  }

  Future<List<Map<String, Object?>>> getAll(String table) async =>
      (await records).readOrderedTable(table);

  /// Deletes a study flow and all content generated for it (exercises, flashcards,
  /// summaries, videos, podcasts) that is not referenced by any other study flow.
  Future<void> deleteStudyFlow(int id) async {
    final db = await records;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'studyflows',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) return;
      final flow = StudyFlow.fromMap(rows.single);

      final otherFlowRows = await txn.query(
        'studyflows',
        where: 'id != ?',
        whereArgs: [id],
      );
      final otherFlows = otherFlowRows.map(StudyFlow.fromMap).toList();

      final otherExerciseIds = otherFlows.expand((f) => f.exerciseIds).toSet();
      final otherFlashcardIds = otherFlows
          .expand((f) => f.flashcardIds)
          .toSet();
      final otherSummaryIds = otherFlows.expand((f) => f.summaryIds).toSet();
      final otherVideoIds = otherFlows.expand((f) => f.videoIds).toSet();
      final otherPodcastIds = otherFlows.expand((f) => f.podcastIds).toSet();
      final otherSubcategories = otherFlows
          .map((f) => f.subcategory)
          .whereType<String>()
          .toSet();

      // 1. Delete exercises belonging to this flow or orphaned
      final allExercises = await txn.query('exercises');
      for (final ex in allExercises) {
        final exId = ex['id'] as int?;
        if (exId == null) continue;
        if (otherExerciseIds.contains(exId)) continue;
        if (flow.exerciseIds.contains(exId)) {
          await txn.delete('exercises', where: 'id = ?', whereArgs: [exId]);
        } else if (flow.subcategory != null &&
            flow.subcategory!.isNotEmpty &&
            ex['subcategory'] == flow.subcategory &&
            !otherSubcategories.contains(flow.subcategory)) {
          await txn.delete('exercises', where: 'id = ?', whereArgs: [exId]);
        }
      }

      // 2. Delete flashcards belonging to this flow or orphaned
      final allCards = await txn.query('flashcards');
      for (final card in allCards) {
        final cardId = card['id'] as int?;
        if (cardId == null) continue;
        if (otherFlashcardIds.contains(cardId)) continue;
        if (flow.flashcardIds.contains(cardId)) {
          await txn.delete('flashcards', where: 'id = ?', whereArgs: [cardId]);
        } else if (flow.subcategory != null &&
            flow.subcategory!.isNotEmpty &&
            card['subcategory'] == flow.subcategory &&
            !otherSubcategories.contains(flow.subcategory)) {
          await txn.delete('flashcards', where: 'id = ?', whereArgs: [cardId]);
        }
      }

      // 3. Delete summaries belonging to this flow
      for (final sumId in flow.summaryIds) {
        if (!otherSummaryIds.contains(sumId)) {
          await txn.delete('summaries', where: 'id = ?', whereArgs: [sumId]);
        }
      }

      // 4. Delete videos belonging to this flow
      for (final vidId in flow.videoIds) {
        if (!otherVideoIds.contains(vidId)) {
          await txn.delete('videos', where: 'id = ?', whereArgs: [vidId]);
        }
      }

      // 5. Delete podcasts belonging to this flow
      for (final podId in flow.podcastIds) {
        if (!otherPodcastIds.contains(podId)) {
          await txn.delete('podcasts', where: 'id = ?', whereArgs: [podId]);
        }
      }

      // 6. Delete the study flow record
      await txn.delete('studyflows', where: 'id = ?', whereArgs: [id]);
    });

    try {
      final prefs = await AppSettings.getInstance();
      await prefs.remove('local_ai_chat:$id');
    } catch (_) {}
  }

  Future<int> delete(String table, int id) async {
    if (table == 'studyflows') {
      await deleteStudyFlow(id);
      return 1;
    }
    final db = await records;
    const links = {
      'exercises': 'exerciseIds',
      'flashcards': 'flashcardIds',
      'videos': 'videoIds',
      'summaries': 'summaryIds',
      'podcasts': 'podcastIds',
    };
    final column = links[table];
    if (column == null)
      return db.delete(table, where: 'id = ?', whereArgs: [id]);
    return db.transaction((txn) async {
      final deleted = await txn.delete(table, where: 'id = ?', whereArgs: [id]);
      final flows = await txn.query('studyflows', columns: ['id', column]);
      for (final flow in flows) {
        final raw = flow[column] as String? ?? '';
        final ids = raw.split(',');
        if (ids.remove('$id')) {
          await txn.update(
            'studyflows',
            {
              column: ids.join(','),
              'updatedAt': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [flow['id']],
          );
        }
      }
      return deleted;
    });
  }

  Future<int> update(String table, int id, Map<String, Object?> values) async {
    return (await records).update(
      table,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async => (await records).query(
    table,
    distinct: distinct,
    columns: columns,
    where: where,
    whereArgs: whereArgs,
    groupBy: groupBy,
    having: having,
    orderBy: orderBy,
    limit: limit,
    offset: offset,
  );
}
