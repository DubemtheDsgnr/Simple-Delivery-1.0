import 'package:sd_core/sd_core.dart';

import '../api_exception.dart';
import '../rider_api.dart';
import 'mock_address_api.dart';
import 'mock_backend.dart';

class MockRiderApi implements RiderApi {
  MockRiderApi(this._db);

  final MockBackend _db;
  int _offerIndex = 0;

  /// Agreed fare per job (the offer, or the rider's accepted proposal).
  final Map<String, JobOffer> _accepted = {};

  /// Jobs finished in this run, newest first.
  final List<Delivery> _done = [];

  String get _uid => _db.currentUser?.id ?? '';

  RiderSetup get _setup => _db.setupByUser[_uid] ?? const RiderSetup();
  set _setup(RiderSetup v) => _db.setupByUser[_uid] = v;

  @override
  Future<RiderSetup> setup() async {
    await _db.delay(0.3);
    return _setup;
  }

  @override
  Future<void> submitIdentity({required String bvn, required String licenceFront, required String licenceBack, required String selfie}) async {
    await _db.delay(1.5);
    if (bvn.replaceAll(RegExp(r'\D'), '').length != 11) {
      throw const ApiException('bvn_invalid', 'A BVN has 11 digits.');
    }
    _setup = _setup.copyWith(identity: true);
  }

  @override
  Future<void> submitVehicle({required String type, required String plate, required String model}) async {
    await _db.delay();
    _setup = _setup.copyWith(vehicle: true);
  }

  @override
  Future<String> submitPayout({required String bank, required String accountNumber}) async {
    await _db.delay(1.5);
    final digits = accountNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) throw const ApiException('account_invalid', 'Account numbers have 10 digits.');
    if (digits == '0000000000') {
      throw const ApiException(
        ApiErrorCodes.bvnMismatch,
        'This account isn’t in your name. Use an account linked to your BVN.',
      );
    }
    _setup = _setup.copyWith(payout: true);
    final me = _db.currentUser;
    return (me?.fullName ?? '').toUpperCase();
  }

  @override
  Future<void> grantPermissions() async {
    await _db.delay(0.4);
    _setup = _setup.copyWith(permissions: true);
  }

  @override
  Future<JobOffer> nextOffer() async {
    await _db.delay(4);
    const offers = [
      ('ShopRite, Ikeja City Mall', 'Bode Thomas, Surulere', 3.2, 2850, 'Groceries', 'Ada Okafor'),
      ('Yaba Tech Gate', 'Allen Avenue, Ikeja', 7.8, 3400, 'Laptop bag', 'Kunle Bakare'),
      ('Admiralty Way, Lekki', 'Ozumba Mbadiwe, VI', 5.1, 2450, 'Documents', 'Emeka Obi'),
    ];
    final o = offers[_offerIndex++ % offers.length];
    return JobOffer(
      id: _db.newId('JOB'),
      pickupArea: o.$1,
      dropArea: o.$2,
      distanceKm: o.$3,
      fare: Kobo.naira(o.$4),
      itemName: o.$5,
      senderName: o.$6,
    );
  }

  @override
  Future<void> accept(JobOffer offer) async {
    await _db.delay();
    _accepted[offer.id] = offer;
  }

  @override
  Future<void> propose(JobOffer offer, Kobo price) async {
    await _db.delay();
    // The mock sender always accepts the rider's price.
    _accepted[offer.id] = JobOffer(
      id: offer.id,
      itemName: offer.itemName,
      pickupArea: offer.pickupArea,
      dropArea: offer.dropArea,
      distanceKm: offer.distanceKm,
      fare: price,
      senderName: offer.senderName,
    );
  }

  @override
  Future<void> verifyRecipientCode(String jobId, String code) async {
    await _db.delay();
    final c = GridCode.tryParse(code);
    if (c == null || !MockAddressApi.knownCodes.contains(c.value)) {
      throw const ApiException(ApiErrorCodes.unknownCode, 'That GridCode doesn’t match this job. Check the label on the package.');
    }
  }

  @override
  Future<Kobo> completeWithPin(String jobId, String pin) async {
    await _db.delay();
    if (pin != MockBackend.demoPin) {
      throw const ApiException(ApiErrorCodes.pinWrong, 'That PIN doesn’t match. Ask the receiver to check it in their app.');
    }
    final job = _accepted[jobId];
    final fare = job?.fare ?? const Kobo.naira(2850);
    final payout = riderPayout(fare);
    if (job != null) {
      _done.insert(
        0,
        Delivery(
          id: job.id,
          itemName: job.itemName,
          category: 'Parcel',
          fromLabel: job.pickupArea,
          toLabel: job.dropArea,
          otherParty: job.senderName,
          direction: DeliveryDirection.sent,
          status: DeliveryStatus.delivered,
          createdAt: DateTime.now(),
          riderFare: fare,
        ),
      );
    }
    final w = _db.walletByUser[_uid] ?? const Wallet(balance: Kobo.zero, today: Kobo.zero, week: Kobo.zero, txns: []);
    _db.walletByUser[_uid] = Wallet(
      balance: w.balance + payout,
      today: w.today + payout,
      week: w.week + payout,
      txns: [
        WalletTxn(id: _db.newId('T'), title: job == null ? 'Delivery $jobId' : '${job.itemName} to ${job.dropArea}', subtitle: 'Payout', amount: payout, at: DateTime.now()),
        ...w.txns,
      ],
    );
    return payout;
  }

  @override
  Future<Wallet> wallet() async {
    await _db.delay(0.4);
    return _db.walletByUser[_uid] ?? const Wallet(balance: Kobo.zero, today: Kobo.zero, week: Kobo.zero, txns: []);
  }

  @override
  Future<WalletTxn> withdraw(Kobo amount) async {
    await _db.delay(1.2);
    final w = await wallet();
    if (amount + FareRules.withdrawalFee > w.balance) {
      throw const ApiException(ApiErrorCodes.insufficientFunds, 'That’s more than your balance after the ₦50 fee.');
    }
    final t = WalletTxn(
      id: _db.newId('T'),
      title: 'Withdrawal to bank',
      subtitle: 'Fee ₦50.00',
      amount: Kobo(-(amount + FareRules.withdrawalFee).value),
      at: DateTime.now(),
    );
    _db.walletByUser[_uid] = Wallet(balance: w.balance - amount - FareRules.withdrawalFee, today: w.today, week: w.week, txns: [t, ...w.txns]);
    return t;
  }

  @override
  Future<List<Delivery>> jobs() async {
    await _db.delay(0.4);
    // Only the two demo accounts come with sample history.
    const demoIds = {'GC-USR-88231', 'GC-USR-40917'};
    if (!demoIds.contains(_db.currentUser?.id)) return List.unmodifiable(_done);
    final now = DateTime.now();
    return [
      ..._done,
      Delivery(
        id: 'JOB-2211',
        itemName: 'Groceries',
        category: 'Food',
        fromLabel: 'ShopRite, Ikeja City Mall',
        toLabel: 'Allen Avenue, Ikeja',
        otherParty: 'Ada Okafor',
        direction: DeliveryDirection.sent,
        status: DeliveryStatus.delivered,
        createdAt: now.subtract(const Duration(hours: 2)),
        riderFare: const Kobo.naira(2850),
        rating: 5,
      ),
      Delivery(
        id: 'JOB-2207',
        itemName: 'Shoes',
        category: 'Fashion',
        fromLabel: 'Yaba',
        toLabel: 'Lekki Phase 1',
        otherParty: 'Kunle Bakare',
        direction: DeliveryDirection.sent,
        status: DeliveryStatus.delivered,
        createdAt: now.subtract(const Duration(hours: 5)),
        riderFare: const Kobo.naira(2000),
        rating: 4,
      ),
    ];
  }
}
