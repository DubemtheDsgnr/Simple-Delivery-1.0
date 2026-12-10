/// Field rules shared by both apps. Messages match the design copy.
abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[a-zA-Z]{2,}$');

  static bool isEmail(String v) => _email.hasMatch(v.trim());

  static String? requiredName(String v, String label) =>
      v.trim().isEmpty ? '$label is required' : null;

  static String? email(String v) {
    if (v.trim().isEmpty) return 'Email is required';
    if (!isEmail(v)) return 'Enter a valid email address';
    return null;
  }

  /// Nigerian phone: 11 digits local (0803...) or 13 with 234.
  static bool isPhone(String v) => v.replaceAll(RegExp(r'\D'), '').length >= 11;
}

/// The four checks shown under the password field.
class PasswordStrength {
  PasswordStrength(this.password)
      : hasLength = password.length >= 8,
        hasUpper = RegExp('[A-Z]').hasMatch(password),
        hasLower = RegExp('[a-z]').hasMatch(password),
        hasNumberOrSymbol = RegExp(r'[0-9\W_]').hasMatch(password);

  final String password;
  final bool hasLength;
  final bool hasUpper;
  final bool hasLower;
  final bool hasNumberOrSymbol;

  /// 0 to 4.
  int get score => [hasLength, hasUpper, hasLower, hasNumberOrSymbol].where((b) => b).length;

  bool get isStrong => score == 4;

  String get label {
    if (password.isEmpty) return 'Password strength';
    return const ['Too weak', 'Weak', 'Fair', 'Good', 'Strong'][score];
  }
}
