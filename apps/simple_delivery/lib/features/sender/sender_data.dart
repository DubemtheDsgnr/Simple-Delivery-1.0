import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sd_core/sd_core.dart';

import '../../core/providers.dart';

/// Everything this account sent or received. Watches the session so it
/// reloads after login, logout or switching accounts.
final deliveriesProvider = FutureProvider.autoDispose<List<Delivery>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null || user.isNew) return Future.value(const []);
  return ref.watch(deliveryApiProvider).myDeliveries();
});

final cardsProvider = FutureProvider.autoDispose<List<PaymentCard>>((ref) => ref.watch(deliveryApiProvider).cards());

/// One delivery by id, from the list.
final deliveryByIdProvider = Provider.autoDispose.family<Delivery?, String>((ref, id) {
  final list = ref.watch(deliveriesProvider).valueOrNull ?? const [];
  for (final d in list) {
    if (d.id == id) return d;
  }
  return null;
});
