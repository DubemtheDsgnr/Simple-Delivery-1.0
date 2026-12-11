# Simple Delivery (GridCode)

One Flutter app for senders, receivers and riders. Flutter 3.35+ (verified on 3.50.2, pub workspace),
Riverpod 2 (Notifier, no codegen), go_router 14.

## Layout

* `packages/sd_core`: pure Dart rules and models (Kobo money, GridCode, fares, payout). No Flutter.
* `packages/sd_api`: API interfaces plus in-memory mocks sharing one `MockBackend`.
* `packages/sd_design`: tokens, theme, Inter font, icons, shared widgets (`Sd*`).
* `apps/simple_delivery`: the app. `lib/core` (providers, router, session store), `lib/features`
  (onboarding, auth, common, sender, rider).
* `prototype/simple-delivery-app.html`: the HTML prototype the app mirrors. It is the visual reference.
* `docs/ARCHITECTURE.md`: decisions and flows.

## Commands

```bash
flutter pub get                       # at the repo root, once for the workspace
cd apps/simple_delivery && flutter build apk --release   # android/ is committed; add iOS with flutter create . --platforms=ios
flutter run
flutter analyze
(cd packages/sd_core && dart test) && (cd packages/sd_api && dart test) && (cd apps/simple_delivery && flutter test)
```

## Rules to keep

* Money is always `Kobo` (int). Never doubles.
* Sender total = rider fare + 7.5% VAT + bank fee (1.5% + ₦100) + 3.5% platform fee. ₦2,450 → ₦2,856.25.
* Rider payout = fare minus 3.5%. ₦2,850 → ₦2,750.25. Withdrawal fee ₦50.
* GridCode format XXXX-XXXX. Quotes last 40s, job offers 30s, arrival wait 5 min, handover PIN 4 digits.
* Style follows the Wise design system (Neptune) with our own green: primary #0F7A66, deep #0A5B4C, ink #0E0F0C,
  greys #454745 and #6A6C6A, white screens, flat cards tinted #ECF5F3 with no border, inputs with a #868685 border.
  Buttons 52px tall, full pill; secondary buttons are filled #DCEFE8. Radii 10 (fields), 16 (cards), 24 (sheets).
  Group labels are sentence case at 14/600, never spaced capitals.
* Screens never hard code paths: use `Routes`. Screens never import mocks directly: use the providers.
* Back from the first signup step goes to Choose your role, never the onboarding slides.

## Status

`flutter analyze` is clean apart from advisory notices that `package:flutter/material.dart` is deprecated
in Flutter 3.47+ (kept so the app still builds on 3.35 to 3.46). All tests pass. Widget tests run on a
fake clock: never await mock API calls directly inside testWidgets (their timers never fire).
Location, camera, maps, calls and chat are mocked behind interfaces in `lib/core/services.dart`.

## Writing style

In docs and UI copy, avoid dashes as punctuation and hyphenated compounds.
