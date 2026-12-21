// 2026-12-20: new file. A routine notification was tapped: asks the main shell to open that routine.
import 'package:flutter/foundation.dart';

class RoutineLaunch {
  static final ValueNotifier<int> request = ValueNotifier(0);
  static String? pending; // kept, so a tap that starts the app is not lost
  static void open(String routineId) {
    pending = routineId;
    request.value++;
  }
}