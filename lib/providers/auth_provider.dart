import 'package:flutter/foundation.dart';
import '../models/app_user.dart';

class AuthProvider extends ChangeNotifier {
  final List<AppUser> _users = [];
  AppUser current = AppUser.guest;

  bool get isGuest => current.role == UserRole.guest;
  String get ownerKey => isGuest ? 'guest' : current.username;

  String? register(String username, String password) {
    if (_users.any((u) => u.username == username)) return 'Username already taken';
    current = AppUser(username, password, UserRole.user);
    _users.add(current);
    notifyListeners();
    return null;
  }

  String? login(String username, String password) {
    final match = _users.where((u) => u.username == username && u.password == password);
    if (match.isEmpty) return 'Wrong username or password';
    current = match.first;
    notifyListeners();
    return null;
  }

  void logout() {
    current = AppUser.guest;
    notifyListeners();
  }
}
