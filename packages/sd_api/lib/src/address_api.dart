import 'package:sd_core/sd_core.dart';

/// GridCode capture and lookup, plus notification preferences.
abstract interface class AddressApi {
  /// Turns a GPS fix into a GridCode. The backend rejects fixes worse than
  /// 10 m ([ApiErrorCodes.lowAccuracy]).
  Future<SimpleAddress> captureAddress({
    required double latitude,
    required double longitude,
    required double accuracyMetres,
    AddressLabel label = AddressLabel.home,
  });

  Future<void> saveHomeAddress(SimpleAddress address);

  /// Checks a code someone typed. Null if no such code exists.
  Future<GridCode?> lookup(String code);

  Future<void> saveNotificationPrefs(NotificationPrefs prefs);
}
