import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/common/help_screen.dart';
import '../features/common/personal_screen.dart';
import '../features/onboarding/screens/account_created_screen.dart';
import '../features/onboarding/screens/account_type_screen.dart';
import '../features/onboarding/screens/capture_address_screen.dart';
import '../features/onboarding/screens/details_screen.dart';
import '../features/onboarding/screens/intro_screen.dart';
import '../features/onboarding/screens/notifications_screen.dart';
import '../features/onboarding/screens/password_screen.dart';
import '../features/onboarding/screens/splash_screen.dart';
import '../features/onboarding/screens/verify_email_screen.dart';
import '../features/rider/earnings.dart';
import '../features/rider/job_flow.dart';
import '../features/rider/rider_home.dart';
import '../features/rider/rider_settings.dart';
import '../features/rider/setup.dart';
import '../features/sender/activity.dart';
import '../features/sender/payment_cards.dart';
import '../features/sender/send_flow.dart';
import '../features/sender/sender_home.dart';
import '../features/sender/sender_settings.dart';
import '../features/sender/tracking.dart';
import 'providers.dart';

/// Every path in the one app. Screens never hard code paths.
///
/// Shared start: splash → six onboarding slides → choose your role →
/// signup, or login. Then two lanes: sender/receiver under /s and /send,
/// rider under /r.
abstract final class Routes {
  // Shared start.
  static const splash = '/';
  static const intro = '/welcome';
  static const role = '/role';
  static const details = '/signup/details';
  static const verify = '/signup/verify';
  static const password = '/signup/password';
  static const address = '/signup/address';
  static const notifications = '/signup/notifications';
  static const created = '/signup/done';
  static const login = '/login';
  static const forgot = '/login/forgot';

  // Sender and receiver lane.
  static const home = '/s/home';
  static const deliveries = '/s/deliveries';
  static const activity = '/s/activity';
  static const settings = '/s/settings';
  static const sendItem = '/send';
  static const sendPickup = '/send/pickup';
  static const sendReceiver = '/send/receiver';
  static const sendFee = '/send/fee';
  static const sendQuotes = '/send/quotes';
  static const sendPay = '/send/pay';
  static const sendPaid = '/send/paid';
  static String track(String id) => '/track/$id';
  static String trip(String id) => '/trip/$id';
  static String report(String id) => '/trip/$id/report';
  static const personal = '/account/personal';
  static const addresses = '/account/addresses';
  static const cards = '/account/cards';
  static const addCard = '/account/cards/add';
  static const help = '/help';

  // Rider lane.
  static const riderHome = '/r/home';
  static const riderJobs = '/r/jobs';
  static const earnings = '/r/earnings';
  static const riderSettings = '/r/settings';
  static const setupIdentity = '/r/setup/identity';
  static const setupVehicle = '/r/setup/vehicle';
  static const setupPayout = '/r/setup/payout';
  static const setupPermissions = '/r/setup/permissions';
  static const setupReady = '/r/setup/ready';
  static const offer = '/r/offer';
  static const job = '/r/job';
  static const withdraw = '/r/withdraw';
  static const withdrawDone = '/r/withdraw/done';
  static String riderTrip(String id) => '/r/trip/$id';
}

/// Where a signed out person may be.
const _public = {
  Routes.splash,
  Routes.intro,
  Routes.role,
  Routes.details,
  Routes.verify,
  Routes.password,
  Routes.login,
  Routes.forgot,
};

/// Screens a signed in person skips straight past.
const _entry = {Routes.splash, Routes.intro, Routes.role, Routes.login};

/// Fade with a small rise, close to the prototype's screen swaps.
CustomTransitionPage<void> _page(GoRouterState state, Widget child) => CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (context, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
    );

GoRoute _r(String path, Widget Function(GoRouterState s) build) =>
    GoRoute(path: path, pageBuilder: (c, s) => _page(s, build(s)));

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final s = ref.read(sessionProvider);
      final loc = state.matchedLocation;
      if (!s.signedIn) return _public.contains(loc) ? null : Routes.login;

      final homeFor = s.isRiderMode ? Routes.riderHome : Routes.home;
      // Signed in: the start screens are behind you. A reopened app lands
      // on the right Home after the splash has shown.
      if (_entry.contains(loc) && loc != Routes.splash) return homeFor;
      // Keep each lane to its own mode.
      if (loc.startsWith('/r/') && !s.isRiderMode) return Routes.home;
      if ((loc.startsWith('/s/') || loc.startsWith('/send')) && s.isRiderMode) return Routes.riderHome;
      return null;
    },
    routes: [
      // ---------------------------------------------------- shared start
      _r(Routes.splash, (s) => const SplashScreen()),
      _r(Routes.intro, (s) => const IntroScreen()),
      _r(Routes.role, (s) => const AccountTypeScreen()),
      _r(Routes.details, (s) => const DetailsScreen()),
      _r(Routes.verify, (s) => const VerifyEmailScreen()),
      _r(Routes.password, (s) => const PasswordScreen()),
      _r(Routes.address, (s) => const CaptureAddressScreen()),
      _r(Routes.notifications, (s) => const NotificationsScreen()),
      _r(Routes.created, (s) => const AccountCreatedScreen()),
      _r(Routes.login, (s) => const LoginScreen()),
      _r(Routes.forgot, (s) => const ForgotPasswordScreen()),
      _r(Routes.help, (s) => const HelpScreen()),
      _r(Routes.personal, (s) => const PersonalScreen()),

      // ---------------------------------------------------- sender lane
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => SenderShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (c, s) => const SenderHomeTab())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.deliveries, builder: (c, s) => const DeliveriesTab())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.activity, builder: (c, s) => const ActivityTab())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.settings, builder: (c, s) => const SenderSettingsTab())]),
        ],
      ),
      _r(Routes.sendItem, (s) => const SendItemScreen()),
      _r(Routes.sendPickup, (s) => const SendPickupScreen()),
      _r(Routes.sendReceiver, (s) => const SendReceiverScreen()),
      _r(Routes.sendFee, (s) => const SendFeeScreen()),
      _r(Routes.sendQuotes, (s) => const QuotesScreen()),
      _r(Routes.sendPay, (s) => const PayScreen()),
      _r(Routes.sendPaid, (s) => const PaidScreen()),
      _r('/track/:id', (s) => TrackScreen(id: s.pathParameters['id']!)),
      _r('/trip/:id', (s) => TripSummaryScreen(id: s.pathParameters['id']!)),
      _r('/trip/:id/report', (s) => ReportScreen(id: s.pathParameters['id']!)),
      _r(Routes.addresses, (s) => const AddressesScreen()),
      _r(Routes.cards, (s) => const CardsScreen()),
      _r(Routes.addCard, (s) => const AddCardScreen()),

      // ---------------------------------------------------- rider lane
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => RiderShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.riderHome, builder: (c, s) => const RiderHomeTab())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.riderJobs, builder: (c, s) => const RiderJobsTab())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.earnings, builder: (c, s) => const EarningsTab())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.riderSettings, builder: (c, s) => const RiderSettingsTab())]),
        ],
      ),
      _r(Routes.setupIdentity, (s) => const SetupIdentityScreen()),
      _r(Routes.setupVehicle, (s) => const SetupVehicleScreen()),
      _r(Routes.setupPayout, (s) => const SetupPayoutScreen()),
      _r(Routes.setupPermissions, (s) => const SetupPermissionsScreen()),
      _r(Routes.setupReady, (s) => const SetupReadyScreen()),
      _r(Routes.offer, (s) => const JobOfferScreen()),
      _r(Routes.job, (s) => const JobFlowScreen()),
      _r(Routes.withdraw, (s) => const WithdrawScreen()),
      _r(Routes.withdrawDone, (s) => const WithdrawDoneScreen()),
      _r('/r/trip/:id', (s) => RiderTripScreen(id: s.pathParameters['id']!)),
    ],
  );
});
