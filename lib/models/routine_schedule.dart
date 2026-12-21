// 2026-12-20: new file. When a routine reminds you: a time of day, plus either weekdays or one date.
import '../core/utils/due_format.dart';

const _short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class RoutineSchedule {
  const RoutineSchedule({required this.minutes, this.days = const {}, this.date});
  final int minutes; // time of day, as minutes after midnight (6:00 PM = 1080)
  final Set<int> days; // weekdays, 1 = Mon ... 7 = Sun (empty when it is a one-off date)
  final DateTime? date; // a single day (null = repeats on the weekdays above)

  bool get once => date != null;

  RoutineSchedule copyWith({int? minutes}) =>
      RoutineSchedule(minutes: minutes ?? this.minutes, days: days, date: date);

  // Every moment this schedule fires from now until horizonDays ahead
  List<DateTime> upcoming(DateTime now, {int horizonDays = 28}) {
    final h = minutes ~/ 60, m = minutes % 60;
    final out = <DateTime>[];
    if (date != null) {
      final at = DateTime(date!.year, date!.month, date!.day, h, m);
      if (at.isAfter(now)) out.add(at);
      return out;
    }
    for (var i = 0; i < horizonDays; i++) {
      final d = DateTime(now.year, now.month, now.day + i);
      if (!days.contains(d.weekday)) continue;
      final at = DateTime(d.year, d.month, d.day, h, m);
      if (at.isAfter(now)) out.add(at);
    }
    return out;
  }

  String get timeText => timeLabel(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));

  String get dayText {
    if (date != null) return dayLabel(date!);
    if (days.length == 7) return 'Every day';
    if (days.length == 5 && !days.contains(6) && !days.contains(7)) return 'Weekdays';
    if (days.length == 2 && days.contains(6) && days.contains(7)) return 'Weekends';
    final sorted = days.toList()..sort();
    return sorted.map((d) => _short[d - 1]).join(', ');
  }

  // "Mon, Wed, Fri · 6:00 PM"
  String get text => '$dayText · $timeText';

  Map<String, dynamic> toJson() => {
        'minutes': minutes,
        'days': (days.toList()..sort()),
        'date': date?.toIso8601String(),
      };

  factory RoutineSchedule.fromJson(Map<String, dynamic> j) => RoutineSchedule(
        minutes: j['minutes'] as int,
        days: ((j['days'] as List?) ?? const []).map((e) => e as int).toSet(),
        date: j['date'] == null ? null : DateTime.parse(j['date'] as String),
      );
}