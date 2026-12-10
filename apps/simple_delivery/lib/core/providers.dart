import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_core/sd_core.dart';

import 'services.dart';
import 'session_store.dart';

/// Overridden in main() with the shared preferences store.
final sessionStoreProvider = Provider<SessionStore>((ref) => MemorySessionStore());

/// One in-memory backend per app run, seeded with any accounts saved on
/// this device. Replace the API providers below to point at the real API.
final mockBackendProvider = Provider<MockBackend>((ref) {
  final db = MockBackend();
  db.importUsers(ref.read(sessionStoreProvider).readAccounts());
  return db;
});

final authApiProvider = Provider<AuthApi>((ref) => MockAuthApi(ref.watch(mockBackendProvider)));
final addressApiProvider = Provider<AddressApi>((ref) => MockAddressApi(ref.watch(mockBackendProvider)));
final deliveryApiProvider = Provider<DeliveryApi>((ref) => MockDeliveryApi(ref.watch(mockBackendProvider)));
final riderApiProvider = Provider<RiderApi>((ref) => MockRiderApi(ref.watch(mockBackendProvider)));

final locationServiceProvider = Provider<LocationService>((ref) => MockLocationService());
final mediaServiceProvider = Provider<MediaService>((ref) => MockMediaService());

/// Who is signed in and which side of the app they're on.
class SessionState {
  const SessionState({this.session, this.mode = AppMode.sender});
  final AuthSession? session;
  final AppMode mode;

  UserProfile? get user => session?.user;
  bool get signedIn => session != null;
  bool get isRiderMode => mode == AppMode.rider;
}

class SessionController extends Notifier<SessionState> {
  SessionStore get _store => ref.read(sessionStoreProvider);

  @override
  SessionState build() {
    final saved = _store.readSession();
    if (saved == null) return const SessionState();
    ref.read(mockBackendProvider).restore(saved.$1.user);
    return SessionState(session: saved.$1, mode: saved.$2);
  }

  /// After login: riders only accounts open in rider mode, everyone else
  /// in sender mode.
  void signIn(AuthSession session) {
    final u = session.user;
    final mode = u.isRider && !u.isSender ? AppMode.rider : AppMode.sender;
    _set(SessionState(session: session, mode: mode));
  }

  void updateUser(UserProfile user) {
    final s = state.session;
    if (s == null) return;
    _set(SessionState(session: s.withUser(user), mode: state.mode));
  }

  /// Switches sides. The first switch into rider mode turns on the rider
  /// profile; Home then shows the setup checklist until it's done.
  Future<void> switchTo(AppMode mode) async {
    final u = state.user;
    if (u == null) return;
    final next = mode == AppMode.rider ? u.copyWith(isRider: true) : u.copyWith(isSender: true);
    final saved = await ref.read(authApiProvider).updateProfile(next);
    _set(SessionState(session: state.session!.withUser(saved), mode: mode));
  }

  Future<void> markRiderReady() async {
    final u = state.user;
    if (u == null) return;
    updateUser(await ref.read(authApiProvider).updateProfile(u.copyWith(riderReady: true, isRider: true)));
  }

  /// Called after the first delivery or job, so empty states go away.
  void markActive() {
    final u = state.user;
    if (u != null && u.isNew) updateUser(u.copyWith(isNew: false));
  }

  Future<void> signOut() async {
    await ref.read(authApiProvider).logout();
    await _store.clearSession();
    state = const SessionState();
  }

  void _set(SessionState s) {
    state = s;
    final session = s.session;
    if (session != null) _store.writeSession(session, s.mode);
    _store.writeAccounts(ref.read(mockBackendProvider).exportCreatedUsers());
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

/// Shortcut for screens that only need the profile.
final currentUserProvider = Provider<UserProfile?>((ref) => ref.watch(sessionProvider).user);
