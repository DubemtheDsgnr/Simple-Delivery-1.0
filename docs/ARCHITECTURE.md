# Architecture

## Layout

```
simple_delivery/
  pubspec.yaml               workspace root (one lockfile)
  packages/
    sd_core/                 pure Dart: Kobo, GridCode, fares, rider payout, validators, models
    sd_api/                  AuthApi, AddressApi, DeliveryApi, RiderApi + in-memory mocks
    sd_design/               tokens, SdTheme, Inter, SdIcons, shared widgets
  apps/
    simple_delivery/         THE app: one install for senders, receivers and riders
      lib/core/              providers, router, session store, device services, ui helpers
      lib/features/
        onboarding/          splash, 6 slides, choose your role, signup steps, account created
        auth/                login, forgot and reset password
        common/              help, personal details
        sender/              tabs, home, send flow, quotes, payment, tracking, activity, settings, cards
        rider/               tabs, home, setup (identity, vehicle, payout, permissions), offers,
                             job flow, earnings, withdraw, settings
```

Dependencies go one way: `sd_core` ← `sd_api` ← app, and `sd_design` ← app.

## One app, two lanes

```
Splash → 6 onboarding slides → Choose your role ─┬─ Sender / Receiver signup ─→ Sender lane (/s, /send, /track)
                        │                         └─ Rider signup ──────────────→ Rider lane  (/r)
                        └──── Login ───────────────── routes by account ───────────┘
                              Settings: "Switch to Rider" ⇄ "Switch to Sender"
```

* `SessionState` holds the `AuthSession` and the current `AppMode` (sender or rider).
* Login opens rider only accounts in rider mode, everyone else in sender mode.
* The first switch to rider mode turns on the rider profile. Rider Home then shows the setup
  checklist until identity, vehicle, payout and permissions are done.
* The router's redirect keeps each lane to its mode, sends signed out people to Login, and skips
  the start screens for signed in people.
* Back from the first signup step always returns to "Choose your role", never to the slides.

## Decisions

| Area | Choice | Why |
|---|---|---|
| State | Riverpod 2 (`Notifier`, `FutureProvider`, `StreamProvider`, no code generation) | Testable; overrides swap the mock for the real API in one line |
| Routing | go_router, two `StatefulShellRoute.indexedStack` shells (sender, rider) | Each tab keeps its stack; deep links for receiver tracking; one redirect guard |
| Persistence | `SessionStore` over shared_preferences | Closing the app keeps you logged in and in the same mode |
| API | Interfaces in `sd_api`; one `MockBackend` shared by every mock | Sign up, then send, ride and get paid in the same run |
| Money | `Kobo` (int), rates in basis points, half up rounding | No floating point where money moves |
| Buttons | 52px tall, 32px corners (`SdRadii.button`) | Latest design pass; cards keep 14 to 16px |

## Business rules (in `sd_core`, unit tested)

* Sender total = rider fare + 7.5% VAT + bank fee (1.5% + ₦100) + 3.5% platform fee.
  ₦2,450 → ₦2,856.25.
* Rider payout = fare − 3.5%. ₦2,850 → ₦2,750.25.
* Withdrawal fee ₦50. GridCode format XXXX-XXXX.
* Quotes are open 40 seconds; job offers 30 seconds; the arrival wait is 5 minutes.
* Payment is held until the receiver's 4 digit PIN matches. No rider in time → full refund.

## Swapping in the real API

1. Add `HttpAuthApi`, `HttpDeliveryApi`, `HttpRiderApi`, `HttpAddressApi` in `sd_api`, pointed at
   the ASP.NET Core API. Map problem+json `type` to `ApiErrorCodes`.
2. In `main.dart`, override the providers, e.g.
   `deliveryApiProvider.overrideWith((ref) => HttpDeliveryApi(...))`.
3. Move the access token to flutter_secure_storage. Keep the mocks for tests and design reviews.

## Device features still mocked

`LocationService` and `MediaService` return fixed values so the app runs with no platform plugins.
Swap in geolocator, image_picker and firebase_messaging behind the same interfaces. Maps, calls and
chat show a toast where the real integration goes.
