enum UserRole { guest, user }

class AppUser {
  const AppUser(this.username, this.password, this.role);
  final String username;
  final String password; // plain text: demonstration only
  final UserRole role;
  static const guest = AppUser('guest', '', UserRole.guest);
}
