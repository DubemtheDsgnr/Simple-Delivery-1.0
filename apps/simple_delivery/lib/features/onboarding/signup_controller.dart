import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_core/sd_core.dart';

import '../../core/providers.dart';

export '../../core/ui.dart' show showApiError;

/// Everything collected across the five signup steps.
class SignupState {
  const SignupState({
    this.role = AccountRole.senderReceiver,
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.email = '',
    this.phone = '',
    this.photoPath,
    this.ticket,
    this.address,
    this.addressSkipped = false,
    this.prefs = const NotificationPrefs(),
  });

  final AccountRole role;
  final String firstName;
  final String middleName;
  final String lastName;
  final String email;
  final String phone;
  final String? photoPath;
  final SignupTicket? ticket;
  final SimpleAddress? address;
  final bool addressSkipped;
  final NotificationPrefs prefs;

  SignupState copyWith({
    AccountRole? role,
    String? firstName,
    String? middleName,
    String? lastName,
    String? email,
    String? phone,
    String? photoPath,
    SignupTicket? ticket,
    SimpleAddress? address,
    bool? addressSkipped,
    NotificationPrefs? prefs,
  }) {
    return SignupState(
      role: role ?? this.role,
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoPath: photoPath ?? this.photoPath,
      ticket: ticket ?? this.ticket,
      address: address ?? this.address,
      addressSkipped: addressSkipped ?? this.addressSkipped,
      prefs: prefs ?? this.prefs,
    );
  }
}

/// Talks to [AuthApi] and [AddressApi] for each step. Screens own their own
/// form fields and loading flags; this holds what must survive navigation.
class SignupController extends Notifier<SignupState> {
  @override
  SignupState build() => const SignupState();

  AuthApi get _auth => ref.read(authApiProvider);
  AddressApi get _address => ref.read(addressApiProvider);

  void chooseRole(AccountRole role) => state = state.copyWith(role: role);

  void setPhoto(String path) => state = state.copyWith(photoPath: path);

  /// Step 1. Throws [ApiException] (for example email already used).
  Future<void> submitDetails({
    required String firstName,
    required String middleName,
    required String lastName,
    required String email,
    String phone = '',
  }) async {
    final ticket = await _auth.startSignup(
      role: state.role,
      firstName: firstName,
      middleName: middleName,
      lastName: lastName,
      email: email,
      phone: phone,
      photoPath: state.photoPath,
    );
    state = state.copyWith(
      firstName: firstName.trim(),
      middleName: middleName.trim(),
      lastName: lastName.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      ticket: ticket,
    );
  }

  /// Step 2.
  Future<void> verifyOtp(String code) => _auth.verifySignupOtp(_ticketId, code);

  Future<void> resendOtp() => _auth.resendSignupOtp(_ticketId);

  bool get isRider => state.role == AccountRole.rider;

  /// Where the code was sent: phone for riders, email for senders.
  String get contact => state.ticket?.contact ?? state.email;

  /// Step 3. Signs the user in.
  Future<void> setPassword(String password) async {
    final session = await _auth.setSignupPassword(_ticketId, password);
    ref.read(sessionProvider.notifier).signIn(session);
  }

  /// Step 4a. Returns the captured address for the user to confirm.
  Future<SimpleAddress> captureHere() async {
    final fix = await ref.read(locationServiceProvider).currentFix();
    final address = await _address.captureAddress(
      latitude: fix.latitude,
      longitude: fix.longitude,
      accuracyMetres: fix.accuracyMetres,
    );
    state = state.copyWith(address: address, addressSkipped: false);
    return address;
  }

  void labelAddress(AddressLabel label) {
    final a = state.address;
    if (a != null) state = state.copyWith(address: a.copyWith(label: label));
  }

  /// Step 4b. Saves the confirmed address on the account.
  Future<void> confirmAddress() async {
    final a = state.address;
    if (a == null) return;
    await _address.saveHomeAddress(a);
    final user = ref.read(sessionProvider).user;
    if (user != null) {
      ref.read(sessionProvider.notifier).updateUser(user.copyWith(homeAddress: a));
    }
  }

  void skipAddress() => state = state.copyWith(addressSkipped: true);

  void setPrefs(NotificationPrefs prefs) => state = state.copyWith(prefs: prefs);

  /// Step 5.
  Future<void> savePrefs() => _address.saveNotificationPrefs(state.prefs);

  /// Clears signup data once the user reaches home.
  void finish() => state = const SignupState();

  String get _ticketId {
    final t = state.ticket;
    if (t == null) {
      throw const ApiException(ApiErrorCodes.otpExpired, 'Your signup timed out. Start again.');
    }
    return t.id;
  }
}

final signupProvider = NotifierProvider<SignupController, SignupState>(SignupController.new);
