/// A GridCode (Simple Address) is 8 characters shown as XXXX-XXXX,
/// e.g. NSKQ-4B7D. Letters A to Z and digits 0 to 9.
class GridCode {
  const GridCode._(this.value);

  /// Canonical form with the dash, upper case.
  final String value;

  static final _pattern = RegExp(r'^[A-Z0-9]{4}-[A-Z0-9]{4}$');

  /// Strips spaces and dashes, upper cases, and inserts the dash.
  /// Returns the partial text while the user is still typing.
  static String normalizeInput(String raw) {
    final clean = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final capped = clean.length > 8 ? clean.substring(0, 8) : clean;
    if (capped.length <= 4) return capped;
    return '${capped.substring(0, 4)}-${capped.substring(4)}';
  }

  static bool isValid(String raw) => _pattern.hasMatch(normalizeInput(raw));

  /// Parses user input. Returns null if it is not a full, valid code.
  static GridCode? tryParse(String raw) {
    final n = normalizeInput(raw);
    return _pattern.hasMatch(n) ? GridCode._(n) : null;
  }

  factory GridCode.parse(String raw) {
    final code = tryParse(raw);
    if (code == null) throw FormatException('Not a GridCode: $raw');
    return code;
  }

  @override
  bool operator ==(Object other) => other is GridCode && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
