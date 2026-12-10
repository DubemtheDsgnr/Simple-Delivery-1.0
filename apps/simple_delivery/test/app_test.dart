import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_core/sd_core.dart';
import 'package:simple_delivery/app.dart';
import 'package:simple_delivery/core/providers.dart';
import 'package:simple_delivery/core/session_store.dart';

void main() {
  testWidgets('splash moves on to the six onboarding slides, Skip goes to the role choice', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [sessionStoreProvider.overrideWithValue(MemorySessionStore())],
      child: const SimpleDeliveryApp(),
    ));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Your address, as a simple code'), findsOneWidget);
    expect(find.text('1 OF 6'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Create an Account'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a saved rider session reopens on the rider Home', (tester) async {
    final store = MemorySessionStore();
    final db = MockBackend(latency: Duration.zero);
    final s = await MockAuthApi(db).login(email: MockBackend.riderEmail, password: MockBackend.riderPassword);
    await store.writeSession(s, AppMode.rider);

    await tester.pumpWidget(ProviderScope(
      overrides: [sessionStoreProvider.overrideWithValue(store)],
      child: const SimpleDeliveryApp(),
    ));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Musa'), findsOneWidget);
    expect(find.text('Earnings'), findsOneWidget); // rider tab bar
    await _unmount(tester);
  });
}

/// Disposes the app so clocks and animations stop before the test ends.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}
