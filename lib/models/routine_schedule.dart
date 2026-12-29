// 2026-12-20: new file. When a routine reminds you: a time of day, plus either weekdays or one date.
// 2026-12-29: single days can now have their own time (or be skipped), for Day Plan.
import '../core/utils/due_format.dart';

const _short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class RoutineSchedule {
  const RoutineSchedule(
      {required this.minutes, this.days = const {}, this.date, this.moved = const {}});
  final int minutes; // time of day, as minutes after midnight (6:00 PM = 1080)
  final Set<int> days; // weekdays, 1 = Mon ... 7 = Sun (empty when it is a one-off date)
  final DateTime? date; // a single day (null = repeats on the weekdays above)
  final Map<String, int> moved; // one day -> its own time (skipped = not on that day)

  static const skipped = -1;
  static String _key(DateTime d) => dateOnly(d).toIso8601String();

  bool get once => date != null;

  bool _normallyOn(DateTime d) => date != null ? sameDay(date!, d) : days.contains(d.weekday);
  bool repeatsOn(DateTime d) => date == null && days.contains(d.weekday);

  // The time on this day, or null if it is not on that day
  int? minutesOn(DateTime d) {
    final own = moved[_key(d)];
    if (own != null) return own == skipped ? null : own;
    return _normallyOn(d) ? minutes : null;
  }

  RoutineSchedule copyWith({int? minutes, Map<String, int>? moved}) => RoutineSchedule(
      minutes: minutes ?? this.minutes, days: days, date: date, moved: moved ?? this.moved);

  // every = change the usual time. Otherwise only this day changes.
  RoutineSchedule movedTo(DateTime day, int m, {bool every = false}) {
    final changes = Map<String, int>.of(moved);
    if (every || (date != null && sameDay(date!, day))) {
      changes.remove(_key(day));
      return copyWith(minutes: m, moved: changes);
    }
    changes[_key(day)] = m;
    return copyWith(moved: changes);
  }

  RoutineSchedule skip(DateTime day) =>
      copyWith(moved: Map<String, int>.of(moved)..[_key(day)] = skipped);

  // Every moment this schedule fires from now until horizonDays ahead
  List<DateTime> upcoming(DateTime now, {int horizonDays = 28}) {
    final candidates = <DateTime>{
      for (var i = 0; i < horizonDays; i++) DateTime(now.year, now.month, now.day + i),
      if (date != null) dateOnly(date!),
      for (final k in moved.keys) DateTime.parse(k),
    };
    final out = <DateTime>[];
    for (final d in candidates) {
      final m = minutesOn(d);
      if (m == null) continue;
      final at = DateTime(d.year, d.month, d.day, m ~/ 60, m % 60);
      if (at.isAfter(now)) out.add(at);
    }
    out.sort();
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
        'moved': moved, // 2026-12-29
      };

  factory RoutineSchedule.fromJson(Map<String, dynamic> j) => RoutineSchedule(
        minutes: j['minutes'] as int,
        days: ((j['days'] as List?) ?? const []).map((e) => e as int).toSet(),
        date: j['date'] == null ? null : DateTime.parse(j['date'] as String),
        moved: ((j['moved'] as Map?) ?? const {})
            .map((k, v) => MapEntry(k as String, v as int)),
      );
}