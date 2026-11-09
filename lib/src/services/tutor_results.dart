import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_settings.dart';

typedef TutorResult = ({
  DateTime at,
  int flowId,
  String theme,
  String activity,
  int? score,
  bool submitted,
});

const _key = 'tutor_results_v1';
Future<void> _writes = Future.value();

final tutorResultsProvider = FutureProvider<List<TutorResult>>((ref) async {
  final prefs = await AppSettings.getInstance();
  return _read(prefs);
});

List<TutorResult> _read(AppSettings prefs) => [
  for (final row in jsonDecode(prefs.getString(_key) ?? '[]') as List)
    (
      at: DateTime.parse(row['at'] as String).toLocal(),
      flowId: row['flowId'] as int,
      theme: row['theme'] as String,
      activity: row['activity'] as String,
      score: row['score'] as int?,
      submitted: row['submitted'] as bool,
    ),
];

Future<void> saveTutorResult(TutorResult result) {
  final write = _writes.then((_) async {
    final prefs = await AppSettings.getInstance();
    final results = [..._read(prefs), result];
    await prefs.setString(
      _key,
      jsonEncode([
        for (final item in results)
          {
            'at': item.at.toUtc().toIso8601String(),
            'flowId': item.flowId,
            'theme': item.theme,
            'activity': item.activity,
            'score': item.score,
            'submitted': item.submitted,
          },
      ]),
    );
  });
  _writes = write.then<void>((_) {}, onError: (Object _, StackTrace __) {});
  return write;
}
