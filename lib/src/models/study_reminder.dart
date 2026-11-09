import 'package:timezone/timezone.dart' as tz;

class StudyReminder {
  const StudyReminder({
    this.enabled = false,
    this.hour = 19,
    this.minute = 0,
    this.weekdays = const {1, 2, 3, 4, 5, 6, 7},
  });
  final bool enabled;
  final int hour, minute;
  final Set<int> weekdays;
  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'hour': hour,
    'minute': minute,
    'weekdays': weekdays.toList()..sort(),
  };
  factory StudyReminder.fromJson(Map<String, dynamic> data) => StudyReminder(
    enabled: data['enabled'] == true,
    hour: (data['hour'] as int? ?? 19).clamp(0, 23),
    minute: (data['minute'] as int? ?? 0).clamp(0, 59),
    weekdays: Set<int>.from(data['weekdays'] as List? ?? [1, 2, 3, 4, 5, 6, 7])
      ..removeWhere((day) => day < 1 || day > 7),
  );

  List<tz.TZDateTime> upcoming(tz.TZDateTime now, {int days = 56}) => [
    for (var day = 0; day < days; day++)
      if (tz.TZDateTime(
            now.location,
            now.year,
            now.month,
            now.day + day,
            hour,
            minute,
          )
          case final date)
        if (date.isAfter(now) && weekdays.contains(date.weekday)) date,
  ];
}
