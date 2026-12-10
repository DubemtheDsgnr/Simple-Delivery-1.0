import 'package:sd_core/sd_core.dart';

/// Sender and receiver side of a delivery.
abstract interface class DeliveryApi {
  /// Everything this account sent or received, newest first.
  Future<List<Delivery>> myDeliveries();

  /// Books the delivery and starts looking for riders. Returns its id.
  Future<String> create(DeliveryDraft draft);

  /// Riders' prices as they come in.
  Stream<Quote> watchQuotes(String deliveryId);

  /// Pays for the chosen quote. The money is held in escrow until the PIN
  /// matches. Throws [ApiErrorCodes.cardDeclined].
  Future<Delivery> acceptAndPay(String deliveryId, Quote quote, PaymentCard card);

  /// Live status until delivered.
  Stream<Delivery> watch(String deliveryId);

  /// No rider accepted in time: full refund.
  Future<void> cancelForRefund(String deliveryId);

  Future<void> rate(String deliveryId, int stars);
  Future<void> reportIssue(String deliveryId, String reason, String details);

  Future<List<PaymentCard>> cards();
  Future<PaymentCard> addCard({required String number, required String expiry, required String cvv});
}
