// 2026-12-30: new file. How Nexora's notifications look: a white badge with a gradient ring and symbol.
// The badges are drawn once and saved as small files, so scheduled reminders only store a file path.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../models/reminder.dart';

class NotificationStyle {
  final Map<NoticeKind, String> _badges = {}; // kind -> picture file

  static const _green = Color(0xFF16A34A);
  static const _blue = Color(0xFF0284C7);
  static const _violet = Color(0xFF6D28D9);
  static const _softViolet = Color(0xFF8B5CF6);

  // Call once at start-up. If drawing fails, notifications still work, just without the badge.
  Future<void> prepare() async {
    for (final kind in NoticeKind.values) {
      try {
        final file = File('${Directory.systemTemp.path}/nexora_${kind.name}.png');
        await file.writeAsBytes(await _draw(kind), flush: true);
        _badges[kind] = file.path;
      } catch (e) {
        debugPrint('Could not draw notification badge: $e');
      }
    }
  }

  NotificationDetails details(NoticeKind kind, String title, String body) {
    final (channel, name, about, label) = switch (kind) {
      NoticeKind.task => ('deadlines', 'Deadlines', 'Reminders for task deadlines', 'Task'),
      NoticeKind.routine => ('routines', 'Routines', 'Reminders for your routines', 'Routine'),
      NoticeKind.focusDone => ('timers', 'Timers', 'Tells you when a timer ends', 'Focus'),
      NoticeKind.breakOver => ('timers', 'Timers', 'Tells you when a timer ends', 'Break'),
    };
    final badge = _badges[kind];
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channel,
        name,
        channelDescription: about,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        color: kind == NoticeKind.routine ? _violet : _green,
        subText: label, // small word next to "Nexora"
        largeIcon: badge == null ? null : FilePathAndroidBitmap(badge),
        styleInformation: BigTextStyleInformation(body, contentTitle: title),
      ),
    );
  }

  Future<Uint8List> _draw(NoticeKind kind) async {
    const size = 192.0;
    const centre = ui.Offset(size / 2, size / 2);
    final colours = switch (kind) {
      NoticeKind.routine => [_violet, _softViolet],
      NoticeKind.task => [_blue, _green],
      _ => [_green, _blue],
    };
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final gradient = ui.Gradient.linear(
        const ui.Offset(30, 30), const ui.Offset(162, 162), colours);

    canvas.drawCircle(centre, 94, ui.Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(
        centre,
        86,
        ui.Paint()
          ..shader = gradient
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 11);

    final line = ui.Paint()
      ..shader = gradient
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = kind == NoticeKind.routine ? 17 : 23
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round;

    if (kind == NoticeKind.routine) {
      // three stacked blocks
      for (final y in [66.0, 96.0, 126.0]) {
        canvas.drawLine(ui.Offset(62, y), ui.Offset(130, y), line);
      }
    } else if (kind == NoticeKind.breakOver) {
      final play = ui.Path()
        ..moveTo(78, 66)
        ..lineTo(132, 96)
        ..lineTo(78, 126)
        ..close();
      canvas.drawPath(play, line..strokeWidth = 14);
      canvas.drawPath(play, ui.Paint()..shader = gradient);
    } else {
      final tick = ui.Path()
        ..moveTo(55, 100)
        ..lineTo(83, 127)
        ..lineTo(139, 69);
      canvas.drawPath(tick, line);
    }

    final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }
}