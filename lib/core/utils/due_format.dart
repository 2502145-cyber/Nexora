// 2026-12-19: new file. Small helpers for showing deadlines: "Today", "Tomorrow", "Mon, 21 Dec", "3:00 PM".
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

// The same day at midnight (drops the time)
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

// Whole days from a to b. Uses UTC so a daylight-saving change cannot make a day 23 or 25 hours long.
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

// "Today", "Tomorrow", "Yesterday", otherwise "Mon, 21 Dec"
String dayLabel(DateTime d, {DateTime? now}) {
  final diff = daysBetween(now ?? DateTime.now(), d);
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  return '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
}

// "3:00 PM"
String timeLabel(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

// "Tomorrow" or "Tomorrow · 3:00 PM"
String dueText(DateTime due, bool hasTime) =>
    hasTime ? '${dayLabel(due)} · ${timeLabel(due)}' : dayLabel(due);