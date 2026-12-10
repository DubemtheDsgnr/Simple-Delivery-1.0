import 'package:sd_core/sd_core.dart';

/// Server-side state of a signup that is in progress.
class SignupTicket {
  const SignupTicket({required this.id, required this.contact, required this.otpLength});

  final String id;

  /// Where the code went: an email for senders, a phone number for riders.
  final String contact;
  final int otpLength;
}

/// Sign up, login and password reset for the one app.
///
/// Senders: details → email code → password. Riders: details with photo →
/// phone code → password. Either way the last step returns a session.
abstract interface class AuthApi {
  Future<SignupTicket> startSignup({
    required AccountRole role,
    required String firstName,
    String? middleName,
    required String lastName,
    required String email,
    String? phone,
    String? photoPath,
  });

  /// Sends a fresh code. The UI enforces the 45 second cooldown.
  Future<void> resendSignupOtp(String ticketId);

  /// Throws [ApiErrorCodes.otpInvalid] on a wrong code.
  Future<void> verifySignupOtp(String ticketId, String code);

  /// Creates the account and signs the person in.
  Future<AuthSession> setSignupPassword(String ticketId, String password);

  /// Throws [ApiErrorCodes.invalidCredentials] when the details don't match.
  Future<AuthSession> login({required String email, required String password});

  Future<String> startPasswordReset(String emailOrPhone);
  Future<void> verifyResetOtp(String resetId, String code);
  Future<void> setNewPassword(String resetId, String password);

  /// Saves account level changes such as switching on rider mode.
  Future<UserProfile> updateProfile(UserProfile profile);

  Future<void> logout();
}
