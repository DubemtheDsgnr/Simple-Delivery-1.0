# Simple Delivery (GridCode)

One Flutter app for senders, receivers and riders, built with Riverpod and go_router. It matches the
HTML prototype: splash, six onboarding slides, choose your role, then the sender lane or the rider lane.

## Run it

Needs Flutter 3.35 or newer. Verified with Flutter 3.50.2: `flutter analyze` has no errors or warnings and all tests pass.

```bash
cd simple_delivery
flutter pub get                       # one get for the whole workspace

cd apps/simple_delivery
flutter create . --platforms=ios --project-name simple_delivery   # only if you need iOS; android/ is already in the repo
flutter run
```

`flutter create .` only adds platform folders and leaves `lib/` alone. It also adds a sample
`test/widget_test.dart` that won't compile here, so delete that one file afterwards.

Android release APK: `flutter build apk --release` (currently signed with the debug key; add a
release keystore before publishing to the Play Store).

## Try it

Debug builds show "Demo" buttons that fill forms for you.

| Account | Email | Password |
|---|---|---|
| Sender and rider | emeka.obi@email.com | Simple2026! |
| Rider only | musa.bello@email.com | Ride2026! |

* Any email or phone code: **482913**
* Receiver PIN for every delivery: **4827**
* Known GridCodes: NSKQ-4B7D, KLDW-9F2A, OGMK-2X41
* Payout account 0000000000 shows the BVN mismatch error

Accounts you create are saved on the device, so they can log in again after a restart.

## Check it

```bash
cd packages/sd_core && dart test       # fares, payout, money formatting
cd packages/sd_api && dart test        # login, signup, jobs, wallet, delivery booking
cd apps/simple_delivery && flutter test
flutter analyze                        # from the workspace root
```

## What's where

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). The HTML prototype this app mirrors is in [prototype/](prototype/simple-delivery-app.html).
