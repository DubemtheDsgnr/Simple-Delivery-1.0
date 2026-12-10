/// Device capabilities behind interfaces, so the app runs end to end with
/// no platform plugins installed yet. Swap in real implementations
/// (geolocator, image_picker, firebase_messaging) without touching screens.
library;

class LocationFix {
  const LocationFix({required this.latitude, required this.longitude, required this.accuracyMetres});
  final double latitude;
  final double longitude;
  final double accuracyMetres;
}

abstract interface class LocationService {
  /// Waits for a precise fix (the design shows "Locking on to your location…").
  Future<LocationFix> currentFix();
}

abstract interface class MediaService {
  /// Opens the camera or gallery. Returns a local file path, or null if the
  /// user cancelled.
  Future<String?> pickProfilePhoto();
}

class MockLocationService implements LocationService {
  @override
  Future<LocationFix> currentFix() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return const LocationFix(latitude: 6.4474, longitude: 3.4723, accuracyMetres: 4);
  }
}

class MockMediaService implements MediaService {
  @override
  Future<String?> pickProfilePhoto() async => 'mock://profile.jpg';
}
