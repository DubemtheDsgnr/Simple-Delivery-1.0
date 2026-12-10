import 'package:sd_api/sd_api.dart';
import 'package:sd_core/sd_core.dart';
import 'package:test/test.dart';

void main() {
  late MockBackend db;
  late MockAuthApi auth;

  setUp(() {
    db = MockBackend(latency: Duration.zero);
    auth = MockAuthApi(db);
  });

  test('wrong password keeps you out, demo logins work', () async {
    expect(
      () => auth.login(email: MockBackend.senderEmail, password: 'nope'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCodes.invalidCredentials)),
    );
    final sender = await auth.login(email: MockBackend.senderEmail, password: MockBackend.demoPassword);
    expect(sender.user.isSender && sender.user.isRider && sender.user.riderReady, isTrue);
    final rider = await auth.login(email: MockBackend.riderEmail, password: MockBackend.riderPassword);
    expect(rider.user.isSender, isFalse);
  });

  test('rider signup: phone code, password, then a fresh empty account', () async {
    final t = await auth.startSignup(
      role: AccountRole.rider,
      firstName: 'Ada',
      lastName: 'Okafor',
      email: 'ada@email.com',
      phone: '0803 555 0192',
      photoPath: 'mock://a.jpg',
    );
    expect(t.contact, '0803 555 0192');
    await auth.verifySignupOtp(t.id, MockBackend.demoOtp);
    final s = await auth.setSignupPassword(t.id, 'Simple2026!');
    expect(s.user.isRider, isTrue);
    expect(s.user.riderReady, isFalse);
    expect(s.user.isNew, isTrue);
    expect(await MockRiderApi(db).jobs(), isEmpty);
  });

  test('accepted job pays fare minus 3.5% into the wallet', () async {
    await auth.login(email: MockBackend.riderEmail, password: MockBackend.riderPassword);
    final api = MockRiderApi(db);
    final before = (await api.wallet()).balance;
    const offer = JobOffer(
      id: 'JOB-1',
      itemName: 'Groceries',
      pickupArea: 'Ikeja',
      dropArea: 'Surulere',
      distanceKm: 3.2,
      fare: Kobo.naira(2850),
      senderName: 'Ada',
    );
    await api.accept(offer);
    expect(() => api.completeWithPin('JOB-1', '0000'), throwsA(isA<ApiException>()));
    final payout = await api.completeWithPin('JOB-1', MockBackend.demoPin);
    expect(payout, const Kobo(275025));
    expect((await api.wallet()).balance, before + const Kobo(275025));
  });

  test('withdrawal takes the ₦50 fee', () async {
    await auth.login(email: MockBackend.riderEmail, password: MockBackend.riderPassword);
    final api = MockRiderApi(db);
    final before = (await api.wallet()).balance;
    await api.withdraw(const Kobo.naira(1000));
    expect((await api.wallet()).balance, before - const Kobo.naira(1050));
  });

  test('a booked delivery to a street address gets quotes and can be paid', () async {
    await auth.login(email: MockBackend.senderEmail, password: MockBackend.demoPassword);
    final api = MockDeliveryApi(db, stepEvery: Duration.zero);
    const draft = DeliveryDraft(
      itemName: 'Shoes',
      photoPath: 'mock://p.jpg',
      receiverName: 'Tobenna Eze',
      receiverPhone: '08062041187',
      destByCode: false,
      destAddress: StreetAddress(street: '14 Allen Avenue', area: 'Ikeja', city: 'Lagos'),
    );
    expect(draft.receiverOk, isTrue);
    final id = await api.create(draft);
    final quotes = await api.watchQuotes(id).toList();
    expect(quotes, hasLength(3));
    final card = (await api.cards()).first;
    final paid = await api.acceptAndPay(id, quotes.first, card);
    expect(paid.status, DeliveryStatus.riderAssigned);
    expect(paid.toLabel, '14 Allen Avenue, Ikeja, Lagos');
  });
}
