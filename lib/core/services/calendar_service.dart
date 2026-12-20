// 2026-12-20: new file. Opens the phone's calendar app with a new event filled in.
// No sign-in and no permission: the calendar app asks you to press Save, so nothing is added by itself.
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';

class CalendarService {
  // Android only (the web preview and other platforms just hide the button)
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // Returns false if no calendar app could be opened
  static Future<bool> addDeadline({
    required String title,
    required DateTime due,
    required bool hasTime,
  }) async {
    if (!supported) return false;
    // a day-only deadline becomes an all-day event (the calendar wants that day at midnight UTC)
    final begin = hasTime
        ? due.millisecondsSinceEpoch
        : DateTime.utc(due.year, due.month, due.day).millisecondsSinceEpoch;
    final end = hasTime
        ? due.add(const Duration(hours: 1)).millisecondsSinceEpoch
        : DateTime.utc(due.year, due.month, due.day + 1).millisecondsSinceEpoch;
    try {
      await AndroidIntent(
        action: 'android.intent.action.INSERT',
        data: 'content://com.android.calendar/events',
        arguments: <String, dynamic>{
          'title': title,
          'description': 'Added from Nexora',
          'beginTime': begin,
          'endTime': end,
          'allDay': !hasTime,
        },
      ).launch();
      return true;
    } catch (_) {
      return false;
    }
  }
}