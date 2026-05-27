import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';

class AuthService {
  AuthService(this._client);

  final SupabaseClient? _client;

  bool get isConfigured => _client != null;

  Future<AppSession?> currentSession() async {
    final user = _client?.auth.currentUser;
    if (user == null) {
      return null;
    }
    return _sessionForUser(user);
  }

  Future<AppSession> signIn({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    final response = await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Sign in did not return a user.');
    }
    await _ensurePublicUser(user);
    return _sessionForUser(user);
  }

  Future<AppSession?> signUp({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final client = _requireClient();
    final response = await client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'role': role.name},
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Sign up did not return a user.');
    }

    if (response.session == null) {
      return null;
    }

    await _ensurePublicUser(user, fallbackRole: role);
    try {
      await client.from('users').update({
        'role': role.name,
        'email': email.trim(),
      }).eq('id', user.id);
    } catch (_) {
      // The auth metadata still carries the role. This keeps signup usable if
      // the database migration has not been applied yet.
    }

    return _sessionForUser(user);
  }

  Future<void> resendSignupVerification({required String email}) async {
    final client = _requireClient();
    await client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
    );
  }

  Future<void> signOut() async {
    await _client?.auth.signOut();
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const AuthException(
        'Supabase is not configured. Pass SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }
    return client;
  }

  Future<AppSession> _sessionForUser(User user) async {
    final client = _requireClient();
    try {
      await _ensurePublicUser(user);
      final row = await client
          .from('users')
          .select('email, role')
          .eq('id', user.id)
          .maybeSingle();
      final roleName = row?['role'] as String?;
      return AppSession(
        userId: user.id,
        email: (row?['email'] as String?) ?? user.email ?? '',
        role: _roleFromString(
          roleName ?? (user.userMetadata?['role'] as String?),
        ),
      );
    } catch (_) {
      return AppSession(
        userId: user.id,
        email: user.email ?? '',
        role: _roleFromString(user.userMetadata?['role'] as String?),
      );
    }
  }

  Future<void> _ensurePublicUser(
    User user, {
    UserRole fallbackRole = UserRole.restaurant,
  }) async {
    final client = _requireClient();
    final existing =
        await client.from('users').select('id').eq('id', user.id).maybeSingle();
    if (existing != null) {
      return;
    }
    final metadataRole = _roleFromString(user.userMetadata?['role'] as String?);
    final role =
        user.userMetadata?['role'] == null ? fallbackRole : metadataRole;
    await client.from('users').insert({
      'id': user.id,
      'email': user.email ?? '',
      'role': role.name,
    });
  }

  UserRole _roleFromString(String? value) {
    return UserRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => UserRole.restaurant,
    );
  }
}
