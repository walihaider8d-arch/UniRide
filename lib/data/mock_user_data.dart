import '../models/app_user.dart';

/// In-memory accounts for the alpha build. New accounts reset when the app
/// process restarts; no API or database is used.
abstract final class MockUserData {
  static final List<AppUser> _users = [
    const AppUser(
      name: 'Demo Student',
      email: 'student@uniride.edu',
      password: 'student123',
    ),
  ];

  static List<AppUser> get users => List<AppUser>.unmodifiable(_users);

  static AppUser? signIn({required String email, required String password}) {
    final normalizedEmail = email.trim().toLowerCase();
    for (final user in _users) {
      if (user.email.toLowerCase() == normalizedEmail &&
          user.password == password) {
        return user;
      }
    }
    return null;
  }

  /// Returns false if the email already belongs to a mock account.
  static bool register({
    required String name,
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    final alreadyRegistered = _users.any(
      (user) => user.email.toLowerCase() == normalizedEmail,
    );
    if (alreadyRegistered) return false;

    _users.add(
      AppUser(name: name.trim(), email: normalizedEmail, password: password),
    );
    return true;
  }
}
