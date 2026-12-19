enum UserRole { guest, user }

class AppUser {
  // 2026-12-10: named fields; the plain password is replaced by salt + hash
  const AppUser({
    required this.username,
    required this.fullName,
    required this.role,
    this.salt = '',
    this.hash = '',
    this.iterations = 0,
  });

  final String username;
  final String fullName; // 2026-12-10
  final UserRole role;
  final String salt; // 2026-12-10: random per user, so equal passwords give different hashes
  final String hash; // 2026-12-10: result of PBKDF2, the password itself is never stored
  final int iterations; // 2026-12-10: stored so we can raise it later without breaking old accounts

  static const guest = AppUser(username: 'guest', fullName: 'Guest', role: UserRole.guest);

  // 2026-12-10: convert to and from JSON for saving (only registered users are saved)
  Map<String, dynamic> toJson() => {
        'username': username,
        'fullName': fullName,
        'salt': salt,
        'hash': hash,
        'iterations': iterations,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        username: j['username'] as String,
        fullName: j['fullName'] as String,
        role: UserRole.user,
        salt: j['salt'] as String,
        hash: j['hash'] as String,
        iterations: j['iterations'] as int,
      );
}