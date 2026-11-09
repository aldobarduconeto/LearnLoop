import 'dart:math' as math;

/// Pure scoring rules. No XP is awarded by opening a screen or repeating an item.
class AchievementStats {
  static const exerciseXp = 20;
  static const flashcardXp = 10;
  static const dailyXp = 10;
  static const flowXp = 25;
  static const flowDailyLimit = 3;
  static const dailyGoal = 5;
  static const goalXp = 20;

  static const titles = [
    'Explorador', // 1
    'Iniciante', // 2
    'Curioso', // 3
    'Observador', // 4
    'Aprendiz', // 5
    'Estudante', // 6
    'Leitor Ávido', // 7
    'Praticante', // 8
    'Dedicado', // 9
    'Perseverante', // 10
    'Disciplinado', // 11
    'Estudioso', // 12
    'Questionador', // 13
    'Investigador', // 14
    'Detetive de Ideias', // 15
    'Pesquisador', // 16
    'Sistematizador', // 17
    'Analista', // 18
    'Estrategista Júnior', // 19
    'Conhecedor', // 20
    'Especialista', // 21
    'Articulador', // 22
    'Estrategista', // 23
    'Pensador Crítico', // 24
    'Acadêmico', // 25
    'Erudito', // 26
    'Doutrinador', // 27
    'Preceptor', // 28
    'Orientador', // 29
    'Mentor', // 30
    'Conselheiro', // 31
    'Referência', // 32
    'Autoridade', // 33
    'Mestre', // 34
    'Mestre Sênior', // 35
    'Grão-Mestre', // 36
    'Polímata', // 37
    'Filósofo', // 38
    'Sábio', // 39
    'Grande Sábio', // 40
    'Visionário', // 41
    'Vanguarda', // 42
    'Iluminado', // 43
    'Oráculo', // 44
    'Eminência', // 45
    'Guardião do Saber', // 46
    'Arquiteto da Mente', // 47
    'Imortal das Letras', // 48
    'Titã do Conhecimento', // 49
    'Lenda Suprema do Conhecimento', // 50
  ];

  /// Precomputed threshold table up to level 100 for O(1) lookup speed.
  static final List<int> _thresholdTable = () {
    final list = <int>[0, 0]; // index 0 unused, index 1 = 0 XP
    for (var lvl = 2; lvl <= 100; lvl++) {
      final exp = math.pow(1.15, lvl - 1).toDouble();
      final raw = (100.0 / 0.15) * (exp - 1.0);
      list.add((raw / 10.0).round() * 10);
    }
    return List<int>.unmodifiable(list);
  }();

  /// Proportional exponential XP curve scaled across 50 levels (`rate = 1.15`).
  /// Level 1 = 0 XP, Level 2 = 100 XP, and each subsequent level up to 50+
  /// requires 15% more incremental XP than the previous level:
  /// `threshold(N) = roundTo10((100 / 0.15) * (1.15^(N - 1) - 1))`.
  static int threshold(int level) {
    if (level <= 1) return 0;
    if (level < _thresholdTable.length) return _thresholdTable[level];
    final exp = math.pow(1.15, (level - 1).clamp(1, 150)).toDouble();
    final raw = (100.0 / 0.15) * (exp - 1.0);
    return (raw / 10.0).round() * 10;
  }

  static String dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  final int xp,
      completedExercises,
      completedFlashcards,
      rewardedFlows,
      studyDays,
      streak,
      todayItems;
  final int longestStreak, exploredTopics;
  const AchievementStats({
    required this.xp,
    required this.completedExercises,
    required this.completedFlashcards,
    required this.rewardedFlows,
    required this.studyDays,
    required this.streak,
    required this.todayItems,
    this.longestStreak = 0,
    this.exploredTopics = 0,
  });

  int get totalXp => xp;

  int get level {
    if (xp <= 0) return 1;
    var low = 1, high = _thresholdTable.length - 1;
    var best = 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      if (_thresholdTable[mid] <= xp) {
        best = mid;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    if (best >= _thresholdTable.length - 1 && xp >= _thresholdTable.last) {
      while (threshold(best + 1) <= xp) {
        best++;
      }
    }
    return best;
  }

  String get title => titleFor(level);
  static String titleFor(int level) =>
      titles[(level - 1).clamp(0, titles.length - 1)];
  int get nextThreshold => threshold(level + 1);
  int get remaining => nextThreshold - xp;
  double get fraction {
    final currentBase = threshold(level);
    final span = nextThreshold - currentBase;
    if (span <= 0) return 1.0;
    return ((xp - currentBase) / span).clamp(0.0, 1.0);
  }

  factory AchievementStats.calculate(
    Map<String, dynamic> records,
    Set<String> days,
    Map<String, dynamic> flowAwards, {
    DateTime? now,
  }) {
    final date = now ?? DateTime.now();
    final today = dayKey(date);
    var exercises = 0, cards = 0, todayItems = 0;
    final practicedPerDay = <String, int>{};
    for (final entry in records.entries) {
      if (!entry.key.startsWith('exercises:') &&
          !entry.key.startsWith('flashcards:')) {
        continue;
      }
      final record = entry.value as Map;
      if (record['completed'] == true) {
        if (entry.key.startsWith('exercises:')) exercises++;
        if (entry.key.startsWith('flashcards:')) cards++;
      }
      final practicedDays = <String>{
        ...List<String>.from(record['days'] as List? ?? []),
        if (record['lastAt'] is String)
          (record['lastAt'] as String).split('T').first,
      };
      for (final day in practicedDays) {
        if (DateTime.tryParse(day) != null) {
          practicedPerDay.update(day, (n) => n + 1, ifAbsent: () => 1);
        }
      }
      if ((record['days'] as List? ?? []).contains(today) ||
          (record['lastAt'] as String? ?? '').startsWith(today)) {
        todayItems++;
      }
    }
    final perDay = <String, int>{};
    for (final entry in flowAwards.values.whereType<Map>()) {
      final day = entry['day'] as String;
      perDay.update(day, (v) => v + 1, ifAbsent: () => 1);
    }
    final flows = perDay.values.fold<int>(
      0,
      (total, count) => total + math.min(count, flowDailyLimit),
    );
    var current = DateTime(date.year, date.month, date.day);
    if (!days.contains(today)) {
      current = DateTime(current.year, current.month, current.day - 1);
    }
    var streak = 0;
    while (days.contains(dayKey(current))) {
      streak++;
      current = DateTime(current.year, current.month, current.day - 1);
    }
    final dates =
        days
            .map(DateTime.tryParse)
            .whereType<DateTime>()
            .map((d) => DateTime.utc(d.year, d.month, d.day))
            .toList()
          ..sort();
    var longest = 0, run = 0;
    DateTime? previous;
    for (final day in dates) {
      run = previous != null && day.difference(previous).inDays == 1
          ? run + 1
          : 1;
      if (run > longest) longest = run;
      previous = day;
    }
    return AchievementStats(
      xp:
          exercises * exerciseXp +
          cards * flashcardXp +
          days.length * dailyXp +
          flows * flowXp +
          practicedPerDay.values.where((n) => n >= dailyGoal).length * goalXp,
      completedExercises: exercises,
      completedFlashcards: cards,
      rewardedFlows: flows,
      studyDays: days.length,
      streak: streak,
      todayItems: todayItems,
      longestStreak: longest,
      exploredTopics: flowAwards.length,
    );
  }
}
