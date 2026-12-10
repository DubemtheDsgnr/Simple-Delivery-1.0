import 'package:sd_core/sd_core.dart';

import '../api_exception.dart';
import '../auth_api.dart';
import 'mock_backend.dart';

class MockAuthApi implements AuthApi {
  MockAuthApi(this._db);

  final MockBackend _db;

  @override
  Future<SignupTicket> startSignup({
    required AccountRole role,
    required String firstName,
    String? middleName,
    required String lastName,
    required String email,
    String? phone,
    String? photoPath,
  }) async {
    await _db.delay();
    final key = email.trim().toLowerCase();
    if (_db.usersByEmail.containsKey(key)) {
      throw const ApiException(ApiErrorCodes.emailTaken, 'An account already uses this email. Log in instead.');
    }
    final id = _db.newId('SU');
    _db.pending[id] = PendingSignup(
      id: id,
      role: role,
      firstName: firstName.trim(),
      middleName: (middleName?.trim().isEmpty ?? true) ? null : middleName!.trim(),
      lastName: lastName.trim(),
      email: key,
      phone: phone?.trim(),
      photoPath: photoPath,
    );
    final contact = role == AccountRole.rider ? (phone ?? '').trim() : key;
    return SignupTicket(id: id, contact: contact, otpLength: 6);
  }

  @override
  Future<void> resendSignupOtp(String ticketId) async {
    await _db.delay();
    _pending(ticketId);
  }

  @override
  Future<void> verifySignupOtp(String ticketId, String code) async {
    await _db.delay();
    final p = _pending(ticketId);
    if (code != MockBackend.demoOtp) {
      throw const ApiException(ApiErrorCodes.otpInvalid, 'That code is incorrect. Check it and try again.');
    }
    p.verified = true;
  }

  @override
  Future<AuthSession> setSignupPassword(String ticketId, String password) async {
    await _db.delay();
    final p = _pending(ticketId);
    if (!p.verified) throw const ApiException(ApiErrorCodes.otpInvalid, 'Verify your code first.');
    if (!PasswordStrength(password).isStrong) {
      throw const ApiException(ApiErrorCodes.weakPassword, 'Make the password stronger first');
    }
    final rider = p.role == AccountRole.rider;
    final profile = UserProfile(
      id: _db.newId('GC-USR'),
      firstName: p.firstName,
      middleName: p.middleName,
      lastName: p.lastName,
      email: p.email,
      phone: p.phone,
      photoUrl: p.photoPath,
      isSender: !rider,
      isRider: rider,
      isNew: true,
    );
    _db.usersByEmail[p.email] = MockUserRecord(profile: profile, password: password);
    _db.setupByUser[profile.id] = const RiderSetup();
    _db.walletByUser[profile.id] = const Wallet(balance: Kobo.zero, today: Kobo.zero, week: Kobo.zero, txns: []);
    _db.pending.remove(ticketId);
    _db.currentUser = profile;
    return AuthSession(accessToken: _db.token(), user: profile);
  }

  @override
  Future<AuthSession> login({required String email, required String password}) async {
    await _db.delay();
    final rec = _db.usersByEmail[email.trim().toLowerCase()];
    if (rec == null || rec.password != password) {
      throw const ApiException(ApiErrorCodes.invalidCredentials, 'That email and password don’t match an account.');
    }
    _db.currentUser = rec.profile;
    return AuthSession(accessToken: _db.token(), user: rec.profile);
  }

  @override
  Future<String> startPasswordReset(String emailOrPhone) async {
    await _db.delay();
    final id = _db.newId('RS');
    _db.pendingResets[id] = emailOrPhone.trim().toLowerCase();
    return id;
  }

  @override
  Future<void> verifyResetOtp(String resetId, String code) async {
    await _db.delay();
    if (!_db.pendingResets.containsKey(resetId) || code != MockBackend.demoOtp) {
      throw const ApiException(ApiErrorCodes.otpInvalid, 'That code is incorrect. Check it and try again.');
    }
  }

  @override
  Future<void> setNewPassword(String resetId, String password) async {
    await _db.delay();
    final email = _db.pendingResets.remove(resetId);
    final rec = email == null ? null : _db.usersByEmail[email];
    if (rec != null) rec.password = password;
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    await _db.delay(0.3);
    final rec = _db.usersByEmail[profile.email];
    if (rec != null) rec.profile = profile;
    _db.currentUser = profile;
    _db.setupByUser.putIfAbsent(profile.id, () => const RiderSetup());
    _db.walletByUser.putIfAbsent(profile.id, () => const Wallet(balance: Kobo.zero, today: Kobo.zero, week: Kobo.zero, txns: []));
    return profile;
  }

  @override
  Future<void> logout() async {
    _db.currentUser = null;
  }

  PendingSignup _pending(String id) {
    final p = _db.pending[id];
    if (p == null) throw const ApiException(ApiErrorCodes.otpExpired, 'Your signup timed out. Start again.');
    return p;
  }
}
