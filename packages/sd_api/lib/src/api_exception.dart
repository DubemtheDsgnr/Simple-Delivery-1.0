/// Every API failure surfaces as this. `code` mirrors the backend's
/// problem+json `type` so screens can branch on it.
class ApiException implements Exception {
  const ApiException(this.code, this.message);

  final String code;

  /// Safe to show to the user.
  final String message;

  static const network = ApiException('network', 'Check your connection and try again.');

  @override
  String toString() => 'ApiException($code): $message';
}

abstract final class ApiErrorCodes {
  static const emailTaken = 'email_taken';
  static const otpInvalid = 'otp_invalid';
  static const otpExpired = 'otp_expired';
  static const weakPassword = 'weak_password';
  static const invalidCredentials = 'invalid_credentials';
  static const locationUnavailable = 'location_unavailable';
  static const lowAccuracy = 'low_accuracy';
  static const cardDeclined = 'card_declined';
  static const unknownCode = 'unknown_gridcode';
  static const pinWrong = 'pin_wrong';
  static const bvnMismatch = 'bvn_mismatch';
  static const insufficientFunds = 'insufficient_funds';
}
