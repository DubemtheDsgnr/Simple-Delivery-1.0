import 'package:sd_core/sd_core.dart';

import '../address_api.dart';
import '../api_exception.dart';
import 'mock_backend.dart';

class MockAddressApi implements AddressApi {
  MockAddressApi(this._db);

  final MockBackend _db;

  /// Codes the mock treats as real, for the send flow later.
  static const knownCodes = {'NSKQ-4B7D', 'KLDW-9F2A', 'OGMK-2X41'};

  @override
  Future<SimpleAddress> captureAddress({
    required double latitude,
    required double longitude,
    required double accuracyMetres,
    AddressLabel label = AddressLabel.home,
  }) async {
    // Capturing takes a little longer than a normal call, as in the design.
    await Future<void>.delayed(_db.latency * 2);
    if (accuracyMetres > 10) {
      throw const ApiException(
        ApiErrorCodes.lowAccuracy,
        'We couldn’t get a precise fix. Step outside and try again.',
      );
    }
    return SimpleAddress(
      code: GridCode.parse(MockBackend.demoHomeCode),
      description: '12 Admiralty Way, Lekki Phase 1, Lagos',
      accuracyMetres: accuracyMetres,
      latitude: latitude,
      longitude: longitude,
      label: label,
    );
  }

  @override
  Future<void> saveHomeAddress(SimpleAddress address) async {
    await _db.delay();
    final u = _db.currentUser;
    if (u != null) {
      final updated = u.copyWith(homeAddress: address);
      _db.currentUser = updated;
      _db.usersByEmail[u.email]?.profile = updated;
    }
  }

  @override
  Future<GridCode?> lookup(String code) async {
    await _db.delay();
    final parsed = GridCode.tryParse(code);
    if (parsed == null || !knownCodes.contains(parsed.value)) return null;
    return parsed;
  }

  @override
  Future<void> saveNotificationPrefs(NotificationPrefs prefs) => _db.delay();
}
