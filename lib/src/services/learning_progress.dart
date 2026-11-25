import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'app_settings.dart';
import '../models/study_plan.dart';
import 'app_store.dart';
import '../models/achievement_stats.dart';
import '../models/period_stats.dart';
import '../models/study_flow.dart';
import '../utils/text_normalization.dart';

final learningProgressProvider = ChangeNotifierProvider(
  (ref) => LearningProgress(),
);

String materialKey(String type, int? id, DateTime createdAt) =>
    '$type:$id:${createdAt.toIso8601String()}';

class LearningProgress extends ChangeNotifier {
  static const storageKey = 'learning_progress_v1';
  static const labels = ['Fácil', 'Médio', 'Difícil'];
  Map<String, dynamic> _records = {};
  Map<String, dynamic> _profiles = {};
  Map<String, dynamic> _flowAwards = {};
  Set<String> _studyDays = {};
  AchievementStats? _achievements;
  Map<String, PeriodStats>? _periodStatsCache;
  String? _achievementDay;
  String? _lastPayload;
  late final Future<void> loaded = _load();
  Future<void> _writes = Future.value();
  bool ready = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  String? error;

  LearningProgress() {
    loaded;
  }

  Future<void> _load() async {
    try {
      final prefs = await AppSettings.getInstance();
      final raw = prefs.getString(storageKey);
      _lastPayload = raw;
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final rawRecords = data['records'] as Map;
        _records = rawRecords.map(
          (k, v) => MapEntry(
            k as String,
            v is Map<String, dynamic>
                ? v
                : Map<String, dynamic>.from(v as Map),
          ),
        );
        _profiles = Map<String, dynamic>.from(data['profiles'] as Map);
        _flowAwards = Map<String, dynamic>.from(
          data['flowAwards'] as Map? ?? {},
        );
        _studyDays = Set<String>.from(
          data['studyDays'] as List? ??
              _records.values
                  .whereType<Map>()
                  .map((r) => (r['lastAt'] as String? ?? '').split('T').first)
                  .where((s) => s.isNotEmpty),
        );
        final muscleMemory = prefs.getBool('exercise_muscle_memory') ?? false;
        var changed = false;
        for (final entry in _records.entries) {
          if (entry.key.startsWith('exercise:')) {
            final rec = Map<String, dynamic>.from(entry.value as Map);
            if (!muscleMemory) {
              if (rec.containsKey('selectedIndex')) {
                rec.remove('selectedIndex');
                _records[entry.key] = rec;
                changed = true;
              }
            } else {
              if (rec['lastCorrect'] == false && rec.containsKey('selectedIndex')) {
                rec.remove('selectedIndex');
                _records[entry.key] = rec;
                changed = true;
              }
            }
          }
        }
        if (changed) {
          await _persist(_records, _profiles, _studyDays, _flowAwards);
        }
      }
    } catch (_) {
      error =
          'Não foi possível carregar o histórico. Reinicie o aplicativo para tentar novamente.';
    }
    ready = true;
    if (!_disposed) notifyListeners();
  }

  Map<String, dynamic> recordFor(String key) {
    final r = _records[key];
    if (r == null) return const {};
    if (r is Map<String, dynamic>) return r;
    if (r is Map) {
      final converted = Map<String, dynamic>.from(r);
      _records[key] = converted;
      return converted;
    }
    return const {};
  }

  AchievementStats get achievements {
    final day = AchievementStats.dayKey(DateTime.now());
    if (_achievementDay != day) {
      _achievementDay = day;
      _achievements = null;
    }
    return _achievements ??= AchievementStats.calculate(
      _records,
      _studyDays,
      _flowAwards,
    );
  }

  void refreshDate() {
    _achievements = null;
    _periodStatsCache = null;
    if (!_disposed) notifyListeners();
  }

  Future<void> _persist(
    Map<String, dynamic> records,
    Map<String, dynamic> profiles,
    Set<String> days,
    Map<String, dynamic> flowAwards,
  ) async {
    final encoded = jsonEncode({
      'records': records,
      'profiles': profiles,
      'studyDays': days.toList()..sort(),
      'flowAwards': flowAwards,
    });
    if (encoded == _lastPayload) return;
    final prefs = await AppSettings.getInstance();
    if (!await prefs.setString(storageKey, encoded)) {
      throw StateError('Não foi possível salvar o progresso. Tente novamente.');
    }
    _records = records;
    _profiles = profiles;
    _studyDays = days;
    _flowAwards = flowAwards;
    _lastPayload = encoded;
    _achievements = null;
    _periodStatsCache = null;
    if (!_disposed) notifyListeners();
  }

  String _flowAwardKey(StudyFlow flow) => normalizeText(
    '${flow.categoryId ?? ''}|${flow.subcategory ?? flow.name}|${flow.topic ?? ''}',
  );

  Future<void> rewardStudyFlow(StudyFlow flow) {
    final result = _writes.then((_) async {
      await loaded;
      if (error != null) throw StateError(error!);
      if (flow.exerciseIds.isEmpty &&
          flow.flashcardIds.isEmpty &&
          flow.summaryIds.isEmpty &&
          flow.videoIds.isEmpty &&
          flow.podcastIds.isEmpty)
        return;
      // Same topic, renamed or recreated, never awards XP twice.
      final key = _flowAwardKey(flow);
      if (_flowAwards.containsKey(key)) return;
      final now = DateTime.now();
      final awards = {
        ..._flowAwards,
        key: {
          'at': now.toUtc().toIso8601String(),
          'day': AchievementStats.dayKey(now),
        },
      };
      await _persist(_records, _profiles, _studyDays, awards);
    });
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<Map<String, Map<String, String>>> _identities() async {
    final result = <String, Map<String, String>>{};
    for (final table in ['exercises', 'flashcards', 'studyflows']) {
      final rows = await AppStore.instance.getAll(table);
      result[table] = {
        for (final row in rows) '${row['id']}': row['syncId'] as String,
      };
    }
    return result;
  }

  String? _translate(
    String key,
    Map<String, Map<String, String>> ids, {
    bool scope = false,
  }) {
    final parts = key.split(':');
    if (parts.length < 2) return null;
    if (scope && parts[1] == 'all') return key;
    final id = ids[scope ? 'studyflows' : parts[0]]?[parts[1]];
    if (id == null) return null;
    parts[1] = id;
    return parts.join(':');
  }

  Future<Map<String, dynamic>> syncSnapshot() async {
    await loaded;
    await _writes;
    if (error != null) throw StateError(error!);
    final ids = await _identities();
    final records = <String, dynamic>{};
    final profiles = <String, dynamic>{};
    for (final entry in _records.entries) {
      final key = _translate(entry.key, ids);
      if (key != null) records[key] = entry.value;
    }
    for (final entry in _profiles.entries) {
      final key = _translate(entry.key, ids, scope: true);
      if (key != null)
        profiles[key] = {
          ...Map<String, dynamic>.from(entry.value as Map),
          'seen': [
            for (final seen in (entry.value['seen'] as List? ?? []))
              if (_translate(seen as String, ids) case final String key) key,
          ],
        };
    }
    return {
      'records': records,
      'profiles': profiles,
      'studyDays': _studyDays.toList(),
      'flowAwards': _flowAwards,
    };
  }

  Future<void> mergeSync(Map<String, dynamic> data) {
    final result = _writes.then((_) async {
      await loaded;
      if (error != null) throw StateError(error!);
      final local = await _identities();
      final ids = {
        for (final table in local.entries)
          table.key: {for (final e in table.value.entries) e.value: e.key},
      };
      final records = Map<String, dynamic>.from(_records);
      final profiles = Map<String, dynamic>.from(_profiles);
      for (final entry in (data['records'] as Map).entries) {
        final key = _translate(entry.key as String, ids);
        if (key == null) continue;
        final incoming = Map<String, dynamic>.from(entry.value as Map);
        final previous = Map<String, dynamic>.from(records[key] as Map? ?? {});
        final latest =
            (incoming['lastAt'] as String).compareTo(
                  (records[key] as Map?)?['lastAt'] as String? ?? '',
                ) >
                0
            ? incoming
            : previous;
        records[key] = {
          ...latest,
          'completed':
              incoming['completed'] == true || previous['completed'] == true,
          'days': {
            ...List<String>.from(incoming['days'] as List? ?? []),
            ...List<String>.from(previous['days'] as List? ?? []),
          }.toList(),
          'attempts':
              ((incoming['attempts'] as int? ?? 0) >
                  (previous['attempts'] as int? ?? 0))
              ? incoming['attempts']
              : previous['attempts'] ?? 0,
        };
      }
      for (final entry in (data['profiles'] as Map).entries) {
        final key = _translate(entry.key as String, ids, scope: true);
        if (key == null) continue;
        final incoming = Map<String, dynamic>.from(entry.value as Map);
        incoming['seen'] = [
          for (final seen in incoming['seen'] as List? ?? [])
            if (_translate(seen as String, ids) case final String key) key,
        ];
        if ((incoming['updatedAt'] as String? ?? '').compareTo(
              (profiles[key] as Map?)?['updatedAt'] as String? ?? '',
            ) >
            0)
          profiles[key] = incoming;
      }
      final days = {
        ..._studyDays,
        ...List<String>.from(data['studyDays'] as List? ?? []),
      };
      final awards = Map<String, dynamic>.from(_flowAwards);
      for (final entry in (data['flowAwards'] as Map? ?? {}).entries) {
        final incoming = Map<String, dynamic>.from(entry.value as Map);
        if (incoming['day'] is! String || incoming['at'] is! String) continue;
        final old = awards[entry.key] as Map?;
        if (old == null ||
            (incoming['at'] as String).compareTo(old['at'] as String) < 0) {
          awards[entry.key as String] = incoming;
        }
      }
      await _persist(records, profiles, days, awards);
    });
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  int level(String scope, int baseline) =>
      ((_profiles[scope] as Map?)?['level'] as int? ?? baseline).clamp(
        baseline,
        2,
      );

  StudyPlan plan(
    String scope, {
    required String topic,
    String? category,
    String? baseLevel,
    String focus = '',
  }) {
    final base = StudyPlan(
      categoryId: category,
      subcategory: topic,
      level: baseLevel,
    );
    final target = level(scope, baseLevel == null ? 1 : base.difficulty);
    return StudyPlan(
      categoryId: category,
      subcategory: topic,
      focus: focus,
      level: target == base.difficulty && baseLevel != null
          ? baseLevel
          : (category == 'languages'
                ? StudyPlan.languageLevels[target * 2]
                : StudyPlan.generalLevels[target]),
    );
  }


  /// Estatísticas detalhadas de memória muscular de uma questão.
  ({int attempts, int correctCount, int wrongCount, bool? lastCorrect, int? selectedIndex})
      exerciseStats(String key) {
    final rec = recordFor(key);
    final attempts = (rec['attempts'] as int?) ?? 0;
    final lastCorrect = rec['lastCorrect'] as bool?;
    final storedCorrect = rec['correctCount'] as int?;
    final storedWrong = rec['wrongCount'] as int?;
    final correctCount = storedCorrect ?? (attempts > 0 && lastCorrect == true ? 1 : 0);
    final wrongCount = storedWrong ?? (attempts > correctCount ? attempts - correctCount : 0);
    final selectedIndex = rec['selectedIndex'] as int?;
    return (
      attempts: attempts,
      correctCount: correctCount,
      wrongCount: wrongCount,
      lastCorrect: lastCorrect,
      selectedIndex: selectedIndex,
    );
  }

  int get studyDaysInLastWeek {
    final now = DateTime.now();
    return List.generate(
      7,
      (offset) => DateTime(now.year, now.month, now.day - offset),
    ).map(AchievementStats.dayKey).where(_studyDays.contains).length;
  }

  /// Calcula as estatísticas de estudo para o período selecionado (1 semana a 1 ano).
  PeriodStats getPeriodStats(PeriodRange range, {List<StudyFlow>? flows}) {
    _periodStatsCache ??= {};
    final cacheKey = flows == null
        ? range.name
        : '${range.name}:${flows.map((f) => f.id).join(',')}';
    return _periodStatsCache!.putIfAbsent(cacheKey, () {
      if (flows != null) {
        final exerciseIds = {for (final flow in flows) ...flow.exerciseIds};
        final flashcardIds = {for (final flow in flows) ...flow.flashcardIds};
        final awardKeys = flows.map(_flowAwardKey).toSet();
        final awards = Map<String, dynamic>.fromEntries(
          _flowAwards.entries.where((entry) => awardKeys.contains(entry.key)),
        );
        final records = Map<String, dynamic>.fromEntries(
          _records.entries.where((entry) {
            final parts = entry.key.split(':');
            if (parts.length < 2) return false;
            final id = int.tryParse(parts[1]);
            return switch (parts.first) {
              'exercise' || 'exercises' => exerciseIds.contains(id),
              'flashcard' || 'flashcards' => flashcardIds.contains(id),
              _ => false,
            };
          }),
        );
        return PeriodStats.calculate(
          range: range,
          records: records,
          studyDays: {
            for (final record in records.values)
              ...List<String>.from(record['days'] as List? ?? []),
            for (final award in awards.values)
              if (award['day'] is String) award['day'] as String,
          },
          flowAwards: awards,
        );
      }
      return PeriodStats.calculate(
        range: range,
        records: _records,
        studyDays: _studyDays,
        flowAwards: _flowAwards,
      );
    });
  }

  /// Desmarca opções ao fechar o app se a memória muscular estiver desativada,
  /// ou reseta os exercícios errados quando a memória muscular estiver ativa.
  Future<void> cleanOrResetExerciseSelections({required bool muscleMemory}) async {
    await loaded;
    var changed = false;
    final updated = Map<String, dynamic>.from(_records);
    for (final entry in _records.entries) {
      if (entry.key.startsWith('exercise:')) {
        final rec = Map<String, dynamic>.from(entry.value as Map);
        if (!muscleMemory) {
          if (rec.containsKey('selectedIndex')) {
            rec.remove('selectedIndex');
            updated[entry.key] = rec;
            changed = true;
          }
        } else {
          if (rec['lastCorrect'] == false && rec.containsKey('selectedIndex')) {
            rec.remove('selectedIndex');
            updated[entry.key] = rec;
            changed = true;
          }
        }
      }
    }
    if (changed) {
      _records = updated;
      await _persist(_records, _profiles, _studyDays, _flowAwards);
      if (!_disposed) notifyListeners();
    }
  }

  /// Reseta manualmente uma questão para nova tentativa.
  Future<void> resetExerciseSelection(String key) async {
    await loaded;
    final rec = recordFor(key);
    if (rec.containsKey('selectedIndex')) {
      final updatedRec = Map<String, dynamic>.from(rec)..remove('selectedIndex');
      final updated = Map<String, dynamic>.from(_records)..[key] = updatedRec;
      _records = updated;
      await _persist(_records, _profiles, _studyDays, _flowAwards);
      if (!_disposed) notifyListeners();
    }
  }
  /// Serializes writes, and only publishes an attempt once persistence succeeds.
  Future<bool> record({
    required String key,
    required String scope,
    required bool correct,
    required int difficulty,
    int? selectedIndex,
    bool muscleMemory = false,
  }) {
    final result = _writes.then((_) async {
      await loaded;
      if (error != null) throw StateError(error!);
      final old = recordFor(key);
      final today = AchievementStats.dayKey(DateTime.now());
      final previousProfile = Map<String, dynamic>.from(
        _profiles[scope] as Map? ?? {},
      );
      final current = level(scope, difficulty);
      final seen = List<String>.from(previousProfile['seen'] as List? ?? []);
      final outcomes =
          previousProfile['level'] != null &&
              previousProfile['level'] != current
          ? <bool>[]
          : List<bool>.from(previousProfile['outcomes'] as List? ?? []);
      var next = current;
      // A repeated item cannot inflate accuracy or promote a new difficulty.
      if (difficulty >= current && !seen.contains(key)) {
        seen.add(key);
        outcomes.add(correct);
        if (outcomes.length >= 5) {
          if (outcomes.where((v) => v).length >= 4 && current < 2) next++;
          outcomes.clear();
        }
      }

      final prevCorrect = (old['correctCount'] as int?) ?? (old['lastCorrect'] == true ? 1 : 0);
      final prevWrong = (old['wrongCount'] as int?) ?? (old['lastCorrect'] == false ? 1 : 0);
      final correctCount = prevCorrect + (correct ? 1 : 0);
      final wrongCount = prevWrong + (correct ? 0 : 1);

      // Com Memória Muscular: salva os acertos e reseta os erros (não salva selectedIndex de erro)
      // Sem Memória Muscular: não persiste selectedIndex para desmarcar ao fechar
      final shouldPersistSelection = muscleMemory && correct && selectedIndex != null;

      final records = {
        ..._records,
        key: {
          'days': {
            ...List<String>.from(old['days'] as List? ?? []),
            today,
          }.toList(),
          'attempts': (old['attempts'] as int? ?? 0) + 1,
          'repetitions': (old['repetitions'] as int? ?? 0) + (correct ? 0 : 1),
          'completed': (old['completed'] as bool? ?? false) || correct,
          'lastCorrect': correct,
          'correctCount': correctCount,
          'wrongCount': wrongCount,
          if (shouldPersistSelection) 'selectedIndex': selectedIndex,
          'lastAt': DateTime.now().toIso8601String(),
        },
      };
      final profiles = {
        ..._profiles,
        scope: {
          'updatedAt': DateTime.now().toIso8601String(),
          'level': next,
          'seen': seen,
          'outcomes': outcomes,
        },
      };
      await _persist(records, profiles, {..._studyDays, today}, _flowAwards);
      return next > current;
    });
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }
}
