import 'dart:math';

import 'package:sd_core/sd_core.dart';

/// Shared in-memory state behind every mock API, so an account created at
/// signup can log in, send, ride and get paid in the same run.
class MockBackend {
  MockBackend({this.latency = const Duration(milliseconds: 650), Random? random})
      : _random = random ?? Random() {
    _seed();
  }

  /// Network delay applied to calls so loading states are visible.
  final Duration latency;
  final Random _random;

  /// Accepted for every email or phone code. Shown on OTP screens in debug.
  static const demoOtp = '482913';

  /// The receiver's handover PIN on every mock delivery.
  static const demoPin = '4827';

  static const demoHomeCode = 'NSKQ-4B7D';

  /// Demo logins, also used by the "Fill demo" buttons in debug builds.
  static const senderEmail = 'emeka.obi@email.com';
  static const riderEmail = 'musa.bello@email.com';
  static const demoPassword = 'Simple2026!';
  static const riderPassword = 'Ride2026!';

  final Map<String, MockUserRecord> usersByEmail = {};
  final Map<String, PendingSignup> pending = {};
  final Map<String, String> pendingResets = {};
  final Map<String, List<Delivery>> deliveriesByUser = {};
  final Map<String, Wallet> walletByUser = {};
  final Map<String, RiderSetup> setupByUser = {};
  final List<PaymentCard> cards = [
    const PaymentCard(id: 'card_1', brand: 'VISA', last4: '4417', expiry: '08/28', isDefault: true),
  ];
  UserProfile? currentUser;

  Future<void> delay([double factor = 1]) => Future<void>.delayed(latency * factor);

  String newId(String prefix) => '$prefix-${_random.nextInt(1 << 30).toRadixString(36).toUpperCase()}';

  String token() => 'mock.${newId('TKN')}';

  List<Delivery> get myDeliveries => deliveriesByUser.putIfAbsent(currentUser?.id ?? '', () => []);

  void _seed() {
    final home = SimpleAddress(
      code: GridCode.parse(demoHomeCode),
      description: '12 Admiralty Way, Lekki Phase 1, Lagos',
      accuracyMetres: 4,
      latitude: 6.4474,
      longitude: 3.4723,
    );
    const emeka = 'GC-USR-88231';
    usersByEmail[senderEmail] = MockUserRecord(
      password: demoPassword,
      profile: UserProfile(
        id: emeka,
        firstName: 'Emeka',
        lastName: 'Obi',
        email: senderEmail,
        phone: '+234 803 555 0192',
        homeAddress: home,
        isRider: true,
        riderReady: true,
      ),
    );
    usersByEmail[riderEmail] = MockUserRecord(
      password: riderPassword,
      profile: const UserProfile(
        id: 'GC-USR-40917',
        firstName: 'Musa',
        lastName: 'Bello',
        email: riderEmail,
        phone: '+234 806 111 2048',
        isSender: false,
        isRider: true,
        riderReady: true,
      ),
    );
    final now = DateTime.now();
    deliveriesByUser[emeka] = [
      Delivery(
        id: 'DLV-1042',
        itemName: 'Documents Box + Key',
        category: 'Documents',
        fromLabel: 'Lekki Phase 1',
        toLabel: 'KLDW-9F2A · Ikeja GRA',
        otherParty: 'Tobenna Eze',
        direction: DeliveryDirection.sent,
        status: DeliveryStatus.delivered,
        createdAt: now.subtract(const Duration(hours: 3)),
        riderFare: const Kobo.naira(2450),
        total: const Kobo(285625),
        riderName: 'Musa Bello',
        riderVehicle: 'Bajaj Boxer · LND 482 KJ',
        rating: 5,
      ),
      Delivery(
        id: 'DLV-1038',
        itemName: 'Textbooks',
        category: 'Parcel',
        fromLabel: 'Yaba',
        toLabel: 'NSKQ-4B7D · Home',
        otherParty: 'Chika Umeh',
        direction: DeliveryDirection.received,
        status: DeliveryStatus.inTransit,
        createdAt: now.subtract(const Duration(minutes: 40)),
        riderName: 'Tunde Ade',
        riderVehicle: 'TVS Apache · KJA 119 LA',
      ),
      Delivery(
        id: 'DLV-0997',
        itemName: 'Pharmacy Bag',
        category: 'Health',
        fromLabel: 'Lekki Phase 1',
        toLabel: 'OGMK-2X41 · Surulere',
        otherParty: 'Ngozi Okafor',
        direction: DeliveryDirection.sent,
        status: DeliveryStatus.delivered,
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        riderFare: const Kobo.naira(1800),
        total: const Kobo(212500),
        riderName: 'Musa Bello',
        rating: 4,
      ),
    ];
    walletByUser[emeka] = _sampleWallet(now);
    walletByUser['GC-USR-40917'] = _sampleWallet(now);
    setupByUser[emeka] = RiderSetup.done;
    setupByUser['GC-USR-40917'] = RiderSetup.done;
  }

  Wallet _sampleWallet(DateTime now) => Wallet(
        balance: const Kobo(4600000),
        today: const Kobo(575225),
        week: const Kobo(3155650),
        txns: [
          WalletTxn(id: 't1', title: 'Groceries to Allen Ave', subtitle: 'Payout', amount: const Kobo(275025), at: now.subtract(const Duration(hours: 2))),
          WalletTxn(id: 't2', title: 'Shoes to Lekki Phase 1', subtitle: 'Payout', amount: const Kobo(193000), at: now.subtract(const Duration(hours: 5))),
          WalletTxn(id: 't3', title: 'Withdrawal to GTBank', subtitle: 'Fee ₦50.00', amount: const Kobo(-2000000), at: now.subtract(const Duration(days: 1))),
        ],
      );
}

class MockUserRecord {
  MockUserRecord({required this.profile, required this.password});
  UserProfile profile;
  String password;
}

class PendingSignup {
  PendingSignup({
    required this.id,
    required this.role,
    required this.firstName,
    required this.middleName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.photoPath,
  });

  final String id;
  final AccountRole role;
  final String firstName;
  final String? middleName;
  final String lastName;
  final String email;
  final String? phone;
  final String? photoPath;
  bool verified = false;
}

/// Saving and restoring accounts made in the mock, so a reload of the app
/// keeps the people who signed up (the HTML prototype does the same).
extension MockBackendPersistence on MockBackend {
  /// Accounts created at signup (seeded demo accounts are left out).
  List<Map<String, Object?>> exportCreatedUsers() => [
        for (final e in usersByEmail.entries)
          if (e.key != MockBackend.senderEmail && e.key != MockBackend.riderEmail)
            {'password': e.value.password, 'profile': e.value.profile.toJson()},
      ];

  void importUsers(List<Object?> data) {
    for (final raw in data) {
      final m = (raw! as Map).cast<String, Object?>();
      final p = UserProfile.fromJson((m['profile']! as Map).cast<String, Object?>());
      usersByEmail[p.email] = MockUserRecord(profile: p, password: m['password']! as String);
      setupByUser.putIfAbsent(p.id, () => p.riderReady ? RiderSetup.done : const RiderSetup());
      walletByUser.putIfAbsent(p.id, () => const Wallet(balance: Kobo.zero, today: Kobo.zero, week: Kobo.zero, txns: []));
    }
  }

  /// Puts a restored session's user back as the signed in user.
  void restore(UserProfile user) {
    currentUser = user;
    final rec = usersByEmail[user.email];
    if (rec != null) rec.profile = user;
    setupByUser.putIfAbsent(user.id, () => user.riderReady ? RiderSetup.done : const RiderSetup());
  }
}
