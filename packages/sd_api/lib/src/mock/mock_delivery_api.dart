
import 'package:sd_core/sd_core.dart';

import '../api_exception.dart';
import '../delivery_api.dart';
import 'mock_backend.dart';

class MockDeliveryApi implements DeliveryApi {
  MockDeliveryApi(this._db, {this.stepEvery = const Duration(seconds: 4)});

  final MockBackend _db;

  /// How long the mock waits between tracking updates.
  final Duration stepEvery;

  @override
  Future<List<Delivery>> myDeliveries() async {
    await _db.delay(0.5);
    final list = [..._db.myDeliveries]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<String> create(DeliveryDraft draft) async {
    await _db.delay();
    final id = _db.newId('DLV');
    final me = _db.currentUser;
    _db.myDeliveries.add(Delivery(
      id: id,
      itemName: draft.itemName.trim(),
      category: draft.category,
      fromLabel: draft.pickupFromHome
          ? (me?.homeAddress?.description ?? 'Home')
          : (draft.pickupByCode ? GridCode.normalizeInput(draft.pickupCode) : draft.pickupAddress.oneLine),
      toLabel: draft.destLabel,
      otherParty: draft.receiverName.trim(),
      direction: DeliveryDirection.sent,
      status: DeliveryStatus.findingRider,
      createdAt: DateTime.now(),
      toCode: draft.destByCode ? GridCode.tryParse(draft.destCode) : null,
      riderFare: draft.riderFare,
      total: draft.fare.total,
      pin: MockBackend.demoPin,
    ));
    return id;
  }

  @override
  Stream<Quote> watchQuotes(String deliveryId) async* {
    const riders = [
      ('Musa Bello', 4.9, 312, 6, 'Bajaj Boxer'),
      ('Tunde Ade', 4.7, 188, 9, 'TVS Apache'),
      ('Ifeoma Nwosu', 4.8, 240, 12, 'Honda Ace'),
    ];
    final fares = [const Kobo.naira(2450), const Kobo.naira(2300), const Kobo.naira(2600)];
    for (var i = 0; i < riders.length; i++) {
      await Future<void>.delayed(_db.latency * (i == 0 ? 2 : 1.6));
      final r = riders[i];
      yield Quote(id: 'Q$i-$deliveryId', riderName: r.$1, rating: r.$2, trips: r.$3, etaMinutes: r.$4, vehicle: r.$5, riderFare: fares[i]);
    }
  }

  @override
  Future<Delivery> acceptAndPay(String deliveryId, Quote quote, PaymentCard card) async {
    await _db.delay(1.5);
    if (card.last4 == '0002') {
      throw const ApiException(ApiErrorCodes.cardDeclined, 'Your bank declined this card. Try another card.');
    }
    return _update(deliveryId, (d) => d.copyWith(
          status: DeliveryStatus.riderAssigned,
          riderName: quote.riderName,
          riderVehicle: quote.vehicle,
          riderFare: quote.riderFare,
          total: quote.breakdown.total,
        ));
  }

  @override
  Stream<Delivery> watch(String deliveryId) async* {
    var d = _find(deliveryId);
    yield d;
    const order = [
      DeliveryStatus.riderAssigned,
      DeliveryStatus.pickedUp,
      DeliveryStatus.inTransit,
      DeliveryStatus.nearby,
      DeliveryStatus.arriving,
    ];
    while (d.status.isActive && d.status != DeliveryStatus.arriving) {
      await Future<void>.delayed(stepEvery);
      final i = order.indexOf(d.status);
      final next = i < 0 || i + 1 >= order.length ? DeliveryStatus.arriving : order[i + 1];
      d = _update(deliveryId, (x) => x.copyWith(status: next));
      yield d;
    }
  }

  /// Called by the rider side when the PIN matches.
  void markDelivered(String deliveryId) => _update(deliveryId, (d) => d.copyWith(status: DeliveryStatus.delivered));

  @override
  Future<void> cancelForRefund(String deliveryId) async {
    await _db.delay();
    _update(deliveryId, (d) => d.copyWith(status: DeliveryStatus.refunded));
  }

  @override
  Future<void> rate(String deliveryId, int stars) async {
    await _db.delay(0.4);
    _update(deliveryId, (d) => d.copyWith(rating: stars, status: DeliveryStatus.delivered));
  }

  @override
  Future<void> reportIssue(String deliveryId, String reason, String details) => _db.delay();

  @override
  Future<List<PaymentCard>> cards() async {
    await _db.delay(0.4);
    return List.unmodifiable(_db.cards);
  }

  @override
  Future<PaymentCard> addCard({required String number, required String expiry, required String cvv}) async {
    await _db.delay();
    final digits = number.replaceAll(RegExp(r'\D'), '');
    final card = PaymentCard(
      id: _db.newId('card'),
      brand: digits.startsWith('4') ? 'VISA' : 'MASTERCARD',
      last4: digits.length >= 4 ? digits.substring(digits.length - 4) : digits,
      expiry: expiry,
    );
    _db.cards.add(card);
    return card;
  }

  Delivery _find(String id) {
    for (final list in _db.deliveriesByUser.values) {
      for (final d in list) {
        if (d.id == id) return d;
      }
    }
    throw const ApiException('not_found', 'We couldn’t find that delivery.');
  }

  Delivery _update(String id, Delivery Function(Delivery) change) {
    for (final list in _db.deliveriesByUser.values) {
      final i = list.indexWhere((d) => d.id == id);
      if (i >= 0) {
        list[i] = change(list[i]);
        return list[i];
      }
    }
    throw const ApiException('not_found', 'We couldn’t find that delivery.');
  }
}
