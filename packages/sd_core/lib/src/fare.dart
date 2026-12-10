import 'money.dart';

/// Pricing rules from the PRD. All rates in basis points so the maths
/// stays in integers. Keep in sync with the backend.
abstract final class FareRules {
  static const vatBp = 750; // 7.5%
  static const bankFeeBp = 150; // 1.5%
  static const bankFeeFlat = Kobo(10000); // ₦100
  static const platformFeeBp = 350; // 3.5%
  static const riderCommissionBp = 350; // 3.5% taken from rider fare
  static const withdrawalFee = Kobo(5000); // ₦50
}

/// What the sender pays, built up from the rider's fare.
class FareBreakdown {
  const FareBreakdown({
    required this.riderFare,
    required this.vat,
    required this.bankFee,
    required this.platformFee,
  });

  /// Rider fare ₦2,450 → total ₦2,856.25.
  factory FareBreakdown.fromRiderFare(Kobo riderFare) {
    return FareBreakdown(
      riderFare: riderFare,
      vat: riderFare.percentBp(FareRules.vatBp),
      bankFee: riderFare.percentBp(FareRules.bankFeeBp) + FareRules.bankFeeFlat,
      platformFee: riderFare.percentBp(FareRules.platformFeeBp),
    );
  }

  final Kobo riderFare;
  final Kobo vat;
  final Kobo bankFee;
  final Kobo platformFee;

  Kobo get total => riderFare + vat + bankFee + platformFee;
}

/// What the rider receives when the handover PIN matches.
/// Fare ₦2,850 → payout ₦2,750.25.
Kobo riderPayout(Kobo fare) => fare - fare.percentBp(FareRules.riderCommissionBp);

/// Amount that lands in the rider's bank after the flat withdrawal fee.
Kobo withdrawalNet(Kobo amount) => amount - FareRules.withdrawalFee;
