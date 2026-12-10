import 'package:sd_core/sd_core.dart';
import 'package:test/test.dart';

void main() {
  group('Fare', () {
    test('rider fare ₦2,450 gives sender total ₦2,856.25', () {
      final f = FareBreakdown.fromRiderFare(const Kobo.naira(2450));
      expect(f.vat, const Kobo(18375));
      expect(f.bankFee, const Kobo(13675));
      expect(f.platformFee, const Kobo(8575));
      expect(f.total, const Kobo(285625));
      expect(f.total.format(), '₦2,856.25');
    });

    test('rider payout: ₦2,850 gives ₦2,750.25', () {
      expect(riderPayout(const Kobo.naira(2850)), const Kobo(275025));
    });

    test('withdrawal fee is ₦50', () {
      expect(withdrawalNet(const Kobo.naira(1000)), const Kobo.naira(950));
    });
  });

  group('Kobo formatting', () {
    test('groups thousands', () {
      expect(const Kobo(123456789).format(), '₦1,234,567.89');
      expect(const Kobo.naira(2400).format(decimals: false), '₦2,400');
      expect(const Kobo(5).format(), '₦0.05');
    });
  });

  group('GridCode', () {
    test('normalizes typing', () {
      expect(GridCode.normalizeInput('nskq4b7d'), 'NSKQ-4B7D');
      expect(GridCode.normalizeInput('kld'), 'KLD');
      expect(GridCode.normalizeInput('KLDW 9F'), 'KLDW-9F');
      expect(GridCode.normalizeInput('KLDW-9F2A-EXTRA'), 'KLDW-9F2A');
    });

    test('validates full codes only', () {
      expect(GridCode.isValid('KLDW-9F2A'), isTrue);
      expect(GridCode.isValid('KLDW-9F'), isFalse);
      expect(GridCode.tryParse('ogmk2x41')?.value, 'OGMK-2X41');
    });
  });

  group('Password strength', () {
    test('scores the four checks', () {
      expect(PasswordStrength('').score, 0);
      expect(PasswordStrength('simple').score, 1);
      expect(PasswordStrength('Simple2026!').isStrong, isTrue);
      expect(PasswordStrength('Simple2026!').label, 'Strong');
    });
  });
}
