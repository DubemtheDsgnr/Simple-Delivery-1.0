/// Money is always an integer number of kobo (1 naira = 100 kobo).
/// Never store or send naira as a double.
class Kobo implements Comparable<Kobo> {
  const Kobo(this.value);

  /// Builds an amount from whole naira, e.g. `Kobo.naira(2450)`.
  const Kobo.naira(int naira) : value = naira * 100;

  static const zero = Kobo(0);

  final int value;

  Kobo operator +(Kobo other) => Kobo(value + other.value);
  Kobo operator -(Kobo other) => Kobo(value - other.value);
  bool operator <(Kobo other) => value < other.value;
  bool operator >(Kobo other) => value > other.value;
  bool operator <=(Kobo other) => value <= other.value;
  bool operator >=(Kobo other) => value >= other.value;

  /// Multiplies by a rate given in basis points (1 bp = 0.01%),
  /// rounding half up to the nearest kobo. 7.5% = 750 bp.
  Kobo percentBp(int basisPoints) => Kobo((value * basisPoints + 5000) ~/ 10000);

  int get wholeNaira => value ~/ 100;
  int get koboPart => value.abs() % 100;

  /// "₦2,856.25". Set [decimals] false for "₦2,856" (drops kobo, rounds down).
  String format({bool decimals = true}) {
    final negative = value < 0;
    final abs = value.abs();
    final naira = _groupThousands(abs ~/ 100);
    final text = decimals ? '$naira.${(abs % 100).toString().padLeft(2, '0')}' : naira;
    return '${negative ? '-' : ''}₦$text';
  }

  static String _groupThousands(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  int compareTo(Kobo other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) => other is Kobo && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => format();

  int toJson() => value;
  factory Kobo.fromJson(Object? json) => Kobo((json as num).toInt());
}
