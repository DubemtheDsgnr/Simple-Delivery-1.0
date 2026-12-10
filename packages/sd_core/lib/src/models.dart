import 'fare.dart';
import 'gridcode.dart';
import 'money.dart';

/// Which side of the one app a person is using right now.
enum AppMode { sender, rider }

/// Kept for signup: the choice made on "Choose your role".
enum AccountRole { senderReceiver, rider }

enum AddressLabel { home, hostel, office }

extension AddressLabelText on AddressLabel {
  String get text => switch (this) {
        AddressLabel.home => 'Home',
        AddressLabel.hostel => 'Hostel',
        AddressLabel.office => 'Office',
      };
}

/// A captured, verified location with its GridCode.
class SimpleAddress {
  const SimpleAddress({
    required this.code,
    required this.description,
    required this.accuracyMetres,
    required this.latitude,
    required this.longitude,
    this.label = AddressLabel.home,
  });

  final GridCode code;
  final String description;
  final double accuracyMetres;
  final double latitude;
  final double longitude;
  final AddressLabel label;

  SimpleAddress copyWith({AddressLabel? label}) => SimpleAddress(
        code: code,
        description: description,
        accuracyMetres: accuracyMetres,
        latitude: latitude,
        longitude: longitude,
        label: label ?? this.label,
      );

  Map<String, Object?> toJson() => {
        'code': code.value,
        'description': description,
        'accuracy': accuracyMetres,
        'lat': latitude,
        'lng': longitude,
        'label': label.name,
      };

  static SimpleAddress fromJson(Map<String, Object?> j) => SimpleAddress(
        code: GridCode.parse(j['code']! as String),
        description: j['description']! as String,
        accuracyMetres: (j['accuracy']! as num).toDouble(),
        latitude: (j['lat']! as num).toDouble(),
        longitude: (j['lng']! as num).toDouble(),
        label: AddressLabel.values.byName(j['label']! as String),
      );
}

/// A place with no GridCode, typed in by hand.
class StreetAddress {
  const StreetAddress({this.street = '', this.area = '', this.city = 'Lagos', this.landmark = ''});

  final String street;
  final String area;
  final String city;
  final String landmark;

  bool get isComplete => street.trim().isNotEmpty && area.trim().isNotEmpty && city.trim().isNotEmpty;

  String get oneLine => [street, area, city].map((s) => s.trim()).where((s) => s.isNotEmpty).join(', ');

  StreetAddress copyWith({String? street, String? area, String? city, String? landmark}) => StreetAddress(
        street: street ?? this.street,
        area: area ?? this.area,
        city: city ?? this.city,
        landmark: landmark ?? this.landmark,
      );
}

class NotificationPrefs {
  const NotificationPrefs({this.push = true, this.sms = true, this.whatsapp = true, this.location = true});

  final bool push;
  final bool sms;
  final bool whatsapp;
  final bool location;

  NotificationPrefs copyWith({bool? push, bool? sms, bool? whatsapp, bool? location}) => NotificationPrefs(
        push: push ?? this.push,
        sms: sms ?? this.sms,
        whatsapp: whatsapp ?? this.whatsapp,
        location: location ?? this.location,
      );
}

/// One account. A person can send, ride, or both.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.middleName,
    this.phone,
    this.photoUrl,
    this.homeAddress,
    this.isSender = true,
    this.isRider = false,
    this.riderReady = false,
    this.isNew = false,
  });

  final String id;
  final String firstName;
  final String? middleName;
  final String lastName;
  final String email;
  final String? phone;
  final String? photoUrl;
  final SimpleAddress? homeAddress;

  /// Has used the sender side (sign up as sender, or switched to it).
  final bool isSender;

  /// Has a rider profile (signed up as rider, or switched to rider mode).
  final bool isRider;

  /// Identity, vehicle, payout account and permissions are all done,
  /// so the rider may go online.
  final bool riderReady;

  /// No delivery history yet: screens show empty states.
  final bool isNew;

  String get fullName => [firstName, lastName].where((s) => s.trim().isNotEmpty).join(' ');

  String get initials =>
      '${firstName.isEmpty ? '' : firstName[0]}${lastName.isEmpty ? '' : lastName[0]}'.toUpperCase();

  UserProfile copyWith({
    SimpleAddress? homeAddress,
    String? photoUrl,
    String? phone,
    bool? isSender,
    bool? isRider,
    bool? riderReady,
    bool? isNew,
  }) =>
      UserProfile(
        id: id,
        firstName: firstName,
        middleName: middleName,
        lastName: lastName,
        email: email,
        phone: phone ?? this.phone,
        photoUrl: photoUrl ?? this.photoUrl,
        homeAddress: homeAddress ?? this.homeAddress,
        isSender: isSender ?? this.isSender,
        isRider: isRider ?? this.isRider,
        riderReady: riderReady ?? this.riderReady,
        isNew: isNew ?? this.isNew,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'first': firstName,
        'middle': middleName,
        'last': lastName,
        'email': email,
        'phone': phone,
        'photo': photoUrl,
        'home': homeAddress?.toJson(),
        'isSender': isSender,
        'isRider': isRider,
        'riderReady': riderReady,
        'isNew': isNew,
      };

  static UserProfile fromJson(Map<String, Object?> j) => UserProfile(
        id: j['id']! as String,
        firstName: j['first']! as String,
        middleName: j['middle'] as String?,
        lastName: j['last']! as String,
        email: j['email']! as String,
        phone: j['phone'] as String?,
        photoUrl: j['photo'] as String?,
        homeAddress: j['home'] == null ? null : SimpleAddress.fromJson((j['home']! as Map).cast<String, Object?>()),
        isSender: j['isSender'] as bool? ?? true,
        isRider: j['isRider'] as bool? ?? false,
        riderReady: j['riderReady'] as bool? ?? false,
        isNew: j['isNew'] as bool? ?? false,
      );
}

/// Returned after login or completed signup.
class AuthSession {
  const AuthSession({required this.accessToken, required this.user});
  final String accessToken;
  final UserProfile user;

  AuthSession withUser(UserProfile u) => AuthSession(accessToken: accessToken, user: u);

  Map<String, Object?> toJson() => {'token': accessToken, 'user': user.toJson()};

  static AuthSession fromJson(Map<String, Object?> j) => AuthSession(
        accessToken: j['token']! as String,
        user: UserProfile.fromJson((j['user']! as Map).cast<String, Object?>()),
      );
}

// ---------------------------------------------------------------- deliveries

enum DeliveryStatus { findingRider, riderAssigned, pickedUp, inTransit, nearby, arriving, delivered, refunded }

extension DeliveryStatusText on DeliveryStatus {
  String get label => switch (this) {
        DeliveryStatus.findingRider => 'Finding a rider',
        DeliveryStatus.riderAssigned => 'Rider on the way to pickup',
        DeliveryStatus.pickedUp => 'Picked up',
        DeliveryStatus.inTransit => 'In transit',
        DeliveryStatus.nearby => 'Rider is nearby',
        DeliveryStatus.arriving => 'Arriving now',
        DeliveryStatus.delivered => 'Delivered',
        DeliveryStatus.refunded => 'Refunded',
      };

  bool get isActive => this != DeliveryStatus.delivered && this != DeliveryStatus.refunded;

  /// 0 to 3 on the four step tracker: Booked, Picked up, In transit, Delivered.
  int get step => switch (this) {
        DeliveryStatus.findingRider || DeliveryStatus.riderAssigned => 0,
        DeliveryStatus.pickedUp => 1,
        DeliveryStatus.inTransit || DeliveryStatus.nearby || DeliveryStatus.arriving => 2,
        DeliveryStatus.delivered || DeliveryStatus.refunded => 3,
      };
}

enum DeliveryDirection { sent, received }

class Delivery {
  const Delivery({
    required this.id,
    required this.itemName,
    required this.category,
    required this.fromLabel,
    required this.toLabel,
    required this.otherParty,
    required this.direction,
    required this.status,
    required this.createdAt,
    this.toCode,
    this.riderFare = Kobo.zero,
    this.total = Kobo.zero,
    this.pin = '4827',
    this.riderName,
    this.riderVehicle,
    this.rating,
  });

  final String id;
  final String itemName;
  final String category;
  final String fromLabel;
  final String toLabel;

  /// Receiver's name when sending, sender's name when receiving.
  final String otherParty;
  final DeliveryDirection direction;
  final DeliveryStatus status;
  final DateTime createdAt;
  final GridCode? toCode;
  final Kobo riderFare;
  final Kobo total;

  /// The 4 digit handover PIN the receiver shows the rider.
  final String pin;
  final String? riderName;
  final String? riderVehicle;
  final int? rating;

  Delivery copyWith({DeliveryStatus? status, int? rating, String? riderName, String? riderVehicle, Kobo? riderFare, Kobo? total}) =>
      Delivery(
        id: id,
        itemName: itemName,
        category: category,
        fromLabel: fromLabel,
        toLabel: toLabel,
        otherParty: otherParty,
        direction: direction,
        status: status ?? this.status,
        createdAt: createdAt,
        toCode: toCode,
        riderFare: riderFare ?? this.riderFare,
        total: total ?? this.total,
        pin: pin,
        riderName: riderName ?? this.riderName,
        riderVehicle: riderVehicle ?? this.riderVehicle,
        rating: rating ?? this.rating,
      );
}

/// What the sender fills in across the send steps.
class DeliveryDraft {
  const DeliveryDraft({
    this.itemName = '',
    this.category = 'Parcel',
    this.photoPath,
    this.pickupFromHome = true,
    this.pickupByCode = true,
    this.pickupCode = '',
    this.pickupAddress = const StreetAddress(),
    this.receiverName = '',
    this.receiverPhone = '',
    this.destByCode = true,
    this.destCode = '',
    this.destAddress = const StreetAddress(),
    this.riderFare = const Kobo.naira(2450),
  });

  final String itemName;
  final String category;
  final String? photoPath;
  final bool pickupFromHome;
  final bool pickupByCode;
  final String pickupCode;
  final StreetAddress pickupAddress;
  final String receiverName;
  final String receiverPhone;
  final bool destByCode;
  final String destCode;
  final StreetAddress destAddress;
  final Kobo riderFare;

  FareBreakdown get fare => FareBreakdown.fromRiderFare(riderFare);

  bool get itemOk => itemName.trim().isNotEmpty && photoPath != null;

  bool get pickupOk =>
      pickupFromHome || (pickupByCode ? GridCode.isValid(pickupCode) : pickupAddress.isComplete);

  bool get receiverOk =>
      receiverName.trim().isNotEmpty &&
      receiverPhone.replaceAll(RegExp(r'\D'), '').length >= 11 &&
      (destByCode ? GridCode.isValid(destCode) : destAddress.isComplete);

  String get destLabel => destByCode ? GridCode.normalizeInput(destCode) : destAddress.oneLine;

  DeliveryDraft copyWith({
    String? itemName,
    String? category,
    String? photoPath,
    bool? pickupFromHome,
    bool? pickupByCode,
    String? pickupCode,
    StreetAddress? pickupAddress,
    String? receiverName,
    String? receiverPhone,
    bool? destByCode,
    String? destCode,
    StreetAddress? destAddress,
    Kobo? riderFare,
  }) =>
      DeliveryDraft(
        itemName: itemName ?? this.itemName,
        category: category ?? this.category,
        photoPath: photoPath ?? this.photoPath,
        pickupFromHome: pickupFromHome ?? this.pickupFromHome,
        pickupByCode: pickupByCode ?? this.pickupByCode,
        pickupCode: pickupCode ?? this.pickupCode,
        pickupAddress: pickupAddress ?? this.pickupAddress,
        receiverName: receiverName ?? this.receiverName,
        receiverPhone: receiverPhone ?? this.receiverPhone,
        destByCode: destByCode ?? this.destByCode,
        destCode: destCode ?? this.destCode,
        destAddress: destAddress ?? this.destAddress,
        riderFare: riderFare ?? this.riderFare,
      );
}

/// A rider's price for a delivery, shown with a 40 second timer.
class Quote {
  const Quote({
    required this.id,
    required this.riderName,
    required this.rating,
    required this.trips,
    required this.etaMinutes,
    required this.vehicle,
    required this.riderFare,
  });

  final String id;
  final String riderName;
  final double rating;
  final int trips;
  final int etaMinutes;
  final String vehicle;
  final Kobo riderFare;

  FareBreakdown get breakdown => FareBreakdown.fromRiderFare(riderFare);
}

class PaymentCard {
  const PaymentCard({required this.id, required this.brand, required this.last4, required this.expiry, this.isDefault = false});
  final String id;
  final String brand;
  final String last4;
  final String expiry;
  final bool isDefault;
}

// ---------------------------------------------------------------- rider

/// A job offered to a rider, open for 30 seconds.
class JobOffer {
  const JobOffer({
    required this.id,
    required this.itemName,
    required this.pickupArea,
    required this.dropArea,
    required this.distanceKm,
    required this.fare,
    required this.senderName,
  });

  final String id;
  final String itemName;
  final String pickupArea;
  final String dropArea;
  final double distanceKm;
  final Kobo fare;
  final String senderName;

  /// What the rider receives once the PIN matches.
  Kobo get payout => riderPayout(fare);
}

class RiderSetup {
  const RiderSetup({this.identity = false, this.vehicle = false, this.payout = false, this.permissions = false});
  final bool identity;
  final bool vehicle;
  final bool payout;
  final bool permissions;

  int get doneCount => [identity, vehicle, payout, permissions].where((b) => b).length;
  bool get isComplete => doneCount == 4;

  RiderSetup copyWith({bool? identity, bool? vehicle, bool? payout, bool? permissions}) => RiderSetup(
        identity: identity ?? this.identity,
        vehicle: vehicle ?? this.vehicle,
        payout: payout ?? this.payout,
        permissions: permissions ?? this.permissions,
      );

  static const done = RiderSetup(identity: true, vehicle: true, payout: true, permissions: true);
}

class WalletTxn {
  const WalletTxn({required this.id, required this.title, required this.subtitle, required this.amount, required this.at});
  final String id;
  final String title;
  final String subtitle;

  /// Positive for earnings, negative for withdrawals.
  final Kobo amount;
  final DateTime at;
}

class Wallet {
  const Wallet({required this.balance, required this.today, required this.week, required this.txns});
  final Kobo balance;
  final Kobo today;
  final Kobo week;
  final List<WalletTxn> txns;
}
