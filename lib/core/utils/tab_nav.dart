import 'package:flutter/foundation.dart';

// 2026-11-22: lets any screen ask the main shell to switch tabs
class TabNav {
  static final ValueNotifier<int> request = ValueNotifier(0);
  static int target = 0;
  static void go(int index) {
    target = index;
    request.value++;
  }
}