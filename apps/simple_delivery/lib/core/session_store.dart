import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sd_core/sd_core.dart';

/// Keeps the signed in session, the current mode and (for the mock
/// backend) the accounts made at signup, so closing the app doesn't log
/// anyone out.
///
/// TODO(security): move the access token to flutter_secure_storage when
/// the real API lands. Profile data can stay in shared preferences.
abstract interface class SessionStore {
  (AuthSession, AppMode)? readSession();
  Future<void> writeSession(AuthSession session, AppMode mode);
  Future<void> clearSession();

  List<Object?> readAccounts();
  Future<void> writeAccounts(List<Map<String, Object?>> accounts);
}

class PrefsSessionStore implements SessionStore {
  PrefsSessionStore(this._prefs);
  final SharedPreferences _prefs;

  static const _sessionKey = 'simple-delivery-session-v1';
  static const _accountsKey = 'simple-delivery-accounts-v1';

  @override
  (AuthSession, AppMode)? readSession() {
    final raw = _prefs.getString(_sessionKey);
    if (raw == null) return null;
    try {
      final j = (jsonDecode(raw) as Map).cast<String, Object?>();
      final session = AuthSession.fromJson((j['session']! as Map).cast<String, Object?>());
      final mode = AppMode.values.byName(j['mode'] as String? ?? 'sender');
      return (session, mode);
    } catch (_) {
      return null; // A broken entry just means "signed out".
    }
  }

  @override
  Future<void> writeSession(AuthSession session, AppMode mode) =>
      _prefs.setString(_sessionKey, jsonEncode({'session': session.toJson(), 'mode': mode.name}));

  @override
  Future<void> clearSession() => _prefs.remove(_sessionKey);

  @override
  List<Object?> readAccounts() {
    final raw = _prefs.getString(_accountsKey);
    if (raw == null) return const [];
    try {
      return jsonDecode(raw) as List<Object?>;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> writeAccounts(List<Map<String, Object?>> accounts) => _prefs.setString(_accountsKey, jsonEncode(accounts));
}

/// For tests: nothing survives.
class MemorySessionStore implements SessionStore {
  (AuthSession, AppMode)? _s;
  List<Object?> _a = const [];

  @override
  (AuthSession, AppMode)? readSession() => _s;
  @override
  Future<void> writeSession(AuthSession session, AppMode mode) async => _s = (session, mode);
  @override
  Future<void> clearSession() async => _s = null;
  @override
  List<Object?> readAccounts() => _a;
  @override
  Future<void> writeAccounts(List<Map<String, Object?>> accounts) async => _a = accounts;
}
