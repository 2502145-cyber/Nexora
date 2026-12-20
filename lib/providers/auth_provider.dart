import 'package:flutter/foundation.dart';
import '../core/services/storage_service.dart'; // 2026-12-10
import '../core/utils/password_hasher.dart'; // 2026-12-10
import '../models/app_user.dart';

class AuthProvider extends ChangeNotifier {
  // 2026-12-10: loads saved accounts and restores the logged-in user
  AuthProvider(this._storage) {
    _users.addAll(_storage.loadUsers());
    final saved = _storage.loadSession();
    for (final u in _users) {
      if (u.username == saved) current = u;
    }
  }

  final StorageService _storage;
  final List<AppUser> _users = [];
  AppUser current = AppUser.guest;

  bool get isGuest => current.role == UserRole.guest;
  String get ownerKey => isGuest ? 'guest' : current.username;

  // 2026-12-10: authorization rules live here, screens just ask
  bool get canViewProgress => !isGuest;
  bool get canUseRoutines => !isGuest; // 2026-12-19
  bool get canUseDeadlines => !isGuest; // 2026-12-19: deadlines are an account feature

  // 2026-12-10: "Asnaf" and "asnaf " are the same account
  static String _clean(String username) => username.trim().toLowerCase();

  // Returns an error message, or null on success
  Future<String?> register(String fullName, String username, String password) async {
    final name = _clean(username);
    if (name == 'guest') return 'That username is reserved'; // 2026-12-10
    if (_users.any((u) => u.username == name)) return 'Username already taken';
    final salt = PasswordHasher.newSalt();
    final user = AppUser(
      username: name,
      fullName: fullName.trim(),
      role: UserRole.user,
      salt: salt,
      hash: await PasswordHasher.hash(password, salt, PasswordHasher.iterations),
      iterations: PasswordHasher.iterations,
    );
    _users.add(user);
    await _storage.saveUsers(_users); // 2026-12-10
    await _setCurrent(user);
    return null;
  }

  Future<String?> login(String username, String password) async {
    final name = _clean(username);
    for (final u in _users) {
      if (u.username != name) continue;
      // 2026-12-10: hash the typed password the same way and compare
      final hash = await PasswordHasher.hash(password, u.salt, u.iterations);
      if (hash != u.hash) break;
      await _setCurrent(u);
      return null;
    }
    return 'Wrong username or password';
  }

  Future<void> logout() => _setCurrent(AppUser.guest);

  // 2026-12-10: one place that switches account and remembers it
  Future<void> _setCurrent(AppUser user) async {
    current = user;
    notifyListeners();
    await _storage.saveSession(isGuest ? null : user.username);
  }
}