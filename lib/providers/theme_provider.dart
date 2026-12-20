// 2026-12-20: new file. Remembers System / Light / Dark and switches the app's palette.
import 'package:flutter/material.dart';
import '../core/services/storage_service.dart';
import '../core/theme/app_colors.dart';

class ThemeProvider extends ChangeNotifier with WidgetsBindingObserver {
  ThemeProvider(this._storage) {
    mode = _parse(_storage.loadThemeMode());
    AppColors.dark = _wantsDark(); // set before the first screen is built
    WidgetsBinding.instance.addObserver(this); // so "System" follows the phone's own setting
  }
  final StorageService _storage;
  ThemeMode mode = ThemeMode.system;

  static ThemeMode _parse(String? s) =>
      s == 'light' ? ThemeMode.light : (s == 'dark' ? ThemeMode.dark : ThemeMode.system);

  bool _wantsDark() =>
      mode == ThemeMode.dark ||
      (mode == ThemeMode.system &&
          WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark);

  Future<void> setMode(ThemeMode m) async {
    if (m == mode) return;
    mode = m;
    await _storage.saveThemeMode(m.name); // 'system', 'light' or 'dark'
    _apply();
  }

  // The phone switched between light and dark (only matters in System mode)
  @override
  void didChangePlatformBrightness() {
    if (mode == ThemeMode.system) _apply();
  }

  void _apply() {
    AppColors.dark = _wantsDark();
    notifyListeners();
    _rebuildAll();
  }

  // AppColors is not something Flutter watches, so after a switch every widget is told to build again.
  // (This is the method the Flutter docs show for "rebuild all children".)
  void _rebuildAll() {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return;
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    root.visitChildren(visit);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}