import 'dart:math' as math;
import 'achievement_stats.dart';

enum PeriodRange {
  week('1 Semana', 7, 'Últimos 7 dias'),
  month('1 Mês', 30, 'Últimos 30 dias'),
  threeMonths('3 Meses', 90, 'Últimos 90 dias'),
  sixMonths('6 Meses', 180, 'Últimos 180 dias'),
  year('1 Ano', 365, 'Últimos 365 dias'),
  allTime('Histórico Total', 3650, 'Todo o Período');

  final String label;
  final int days;
  final String title;
  const PeriodRange(this.label, this.days, this.title);
}

class PeriodStats {
  final PeriodRange range;
  final DateTime startDate;
  final DateTime endDate;
  final int totalXp;
  final int exercisesAnswered;
  final int exercisesCorrect;
  final int exercisesWrong;
  final double accuracy;
  final int flashcardsReviewed;
  final int activeStudyDays;
  final int totalPeriodDays;
  final double consistencyPercentage;
  final Map<String, int> dailyActivity;
  final List<String> topStrengths;
  final List<String> needsImprovement;
  final int flowsCount;

  const PeriodStats({
    required this.range,
    required this.startDate,
    required this.endDate,
    required this.totalXp,
    required this.exercisesAnswered,
    required this.exercisesCorrect,
    required this.exercisesWrong,
    required this.accuracy,
    required this.flashcardsReviewed,
    required this.activeStudyDays,
    required this.totalPeriodDays,
    required this.consistencyPercentage,
    required this.dailyActivity,
    required this.topStrengths,
    required this.needsImprovement,
    required this.flowsCount,
  });

  factory PeriodStats.calculate({
    required PeriodRange range,
    required Map<String, dynamic> records,
    required Set<String> studyDays,
    required Map<String, dynamic> flowAwards,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final startDate = range == PeriodRange.allTime
        ? DateTime(2020, 1, 1)
        : today.subtract(Duration(days: range.days - 1));

    final totalPeriodDays = range == PeriodRange.allTime
        ? math.max(1, today.difference(startDate).inDays + 1)
        : range.days;

    // Filtra dias ativos no período
    final activeDaysInPeriod = <String>{};
    for (final dayStr in studyDays) {
      final parsed = DateTime.tryParse(dayStr);
      if (parsed != null) {
        final d = DateTime(parsed.year, parsed.month, parsed.day);
        if (!d.isBefore(startDate) && !d.isAfter(today)) {
          activeDaysInPeriod.add(dayStr);
        }
      }
    }

    final dailyActivity = <String, int>{};
    var exercisesAnswered = 0;
    var exercisesCorrect = 0;
    var exercisesWrong = 0;
    var flashcardsReviewed = 0;

    final topicCorrect = <String, int>{};
    final topicWrong = <String, int>{};

    for (final entry in records.entries) {
      final key = entry.key;
      final isExercise = key.startsWith('exercise:') || key.startsWith('exercises:');
      final isFlashcard = key.startsWith('flashcard:') || key.startsWith('flashcards:');
      if (!isExercise && !isFlashcard) continue;

      final rec = entry.value as Map;
      final days = List<String>.from(rec['days'] as List? ?? []);
      final lastAtStr = rec['lastAt'] as String?;
      final lastAtDate = lastAtStr != null ? DateTime.tryParse(lastAtStr) : null;

      // Verifica se houve atividade deste item dentro do período selecionado
      final daysInPeriod = days.where((d) {
        final p = DateTime.tryParse(d);
        if (p == null) return false;
        final day = DateTime(p.year, p.month, p.day);
        return !day.isBefore(startDate) && !day.isAfter(today);
      }).toSet();

      if (lastAtDate != null) {
        final lastDay = DateTime(lastAtDate.year, lastAtDate.month, lastAtDate.day);
        if (!lastDay.isBefore(startDate) && !lastDay.isAfter(today)) {
          daysInPeriod.add(AchievementStats.dayKey(lastAtDate));
        }
      }

      if (daysInPeriod.isEmpty) continue;

      // Contabiliza atividade diária
      for (final day in daysInPeriod) {
        dailyActivity.update(day, (v) => v + 1, ifAbsent: () => 1);
      }

      // Extrai tópico/matéria a partir da chave ou dados
      final keyParts = key.split(':');
      final topic = keyParts.length > 2 && keyParts[1].isNotEmpty
          ? keyParts[1]
          : 'Estudos Gerais';

      if (isExercise) {
        final attempts = (rec['attempts'] as int?) ?? 1;
        final correctCount = (rec['correctCount'] as int?) ??
            ((rec['lastCorrect'] == true) ? 1 : 0);
        final wrongCount = (rec['wrongCount'] as int?) ??
            ((rec['lastCorrect'] == false) ? 1 : math.max(0, attempts - correctCount));

        exercisesAnswered += attempts;
        exercisesCorrect += correctCount;
        exercisesWrong += wrongCount;

        if (correctCount > 0) {
          topicCorrect.update(topic, (v) => v + correctCount, ifAbsent: () => correctCount);
        }
        if (wrongCount > 0) {
          topicWrong.update(topic, (v) => v + wrongCount, ifAbsent: () => wrongCount);
        }
      } else if (isFlashcard) {
        final repetitions = (rec['repetitions'] as int?) ?? 1;
        flashcardsReviewed += repetitions;
      }
    }

    final accuracy = exercisesAnswered > 0
        ? (exercisesCorrect / exercisesAnswered) * 100
        : (exercisesCorrect > 0 ? 100.0 : 0.0);

    // Contabiliza flows premiados no período
    var flowsInPeriod = 0;
    for (final flow in flowAwards.values.whereType<Map>()) {
      final dayStr = flow['day'] as String?;
      if (dayStr != null) {
        final parsed = DateTime.tryParse(dayStr);
        if (parsed != null) {
          final d = DateTime(parsed.year, parsed.month, parsed.day);
          if (!d.isBefore(startDate) && !d.isAfter(today)) {
            flowsInPeriod++;
          }
        }
      }
    }

    // Estima o XP gerado exclusivamente no período
    final periodXp = (exercisesCorrect * AchievementStats.exerciseXp) +
        (flashcardsReviewed * AchievementStats.flashcardXp) +
        (activeDaysInPeriod.length * AchievementStats.dailyXp) +
        (flowsInPeriod * AchievementStats.flowXp);

    final consistencyPercentage = totalPeriodDays > 0
        ? (activeDaysInPeriod.length / totalPeriodDays) * 100
        : 0.0;

    // Ordena tópicos fortes e que precisam de melhoria
    final topStrengths = topicCorrect.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final needsImprovement = topicWrong.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return PeriodStats(
      range: range,
      startDate: startDate,
      endDate: today,
      totalXp: periodXp,
      exercisesAnswered: exercisesAnswered,
      exercisesCorrect: exercisesCorrect,
      exercisesWrong: exercisesWrong,
      accuracy: accuracy,
      flashcardsReviewed: flashcardsReviewed,
      activeStudyDays: activeDaysInPeriod.length,
      totalPeriodDays: totalPeriodDays,
      consistencyPercentage: consistencyPercentage.clamp(0.0, 100.0),
      dailyActivity: dailyActivity,
      topStrengths: topStrengths.take(4).map((e) => e.key).toList(),
      needsImprovement: needsImprovement.take(4).map((e) => e.key).toList(),
      flowsCount: flowsInPeriod,
    );
  }
}
