import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_design/sd_design.dart';

import '../../../core/providers.dart';
import '../../../core/router.dart';
import '../signup_controller.dart';

class AccountCreatedScreen extends ConsumerWidget {
  const AccountCreatedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final user = session.user;
    final rider = session.isRiderMode;
    final code = user?.homeAddress?.code.value;
    final first = user?.firstName ?? '';

    return SdFormScaffold(
      centerContent: true,
      children: [
        Center(
          child: SdPulse(
            size: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const SizedBox.square(
                  dimension: 140,
                  child: DecoratedBox(decoration: BoxDecoration(color: SdColors.mintSoft, shape: BoxShape.circle)),
                ),
                Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(color: SdColors.primary, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const SdIcon(SdIcons.check, size: 40, strokeWidth: 3, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text('You’re all set, $first!', textAlign: TextAlign.center, style: SdText.display),
        ),
        const SizedBox(height: 14),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 290),
            child: Text(
              rider
                  ? 'Your rider account is live. Finish setup on Home: identity, vehicle and payout account, then go online.'
                  : code != null
                  ? 'Your account is live. This is your home Simple Address. Share it and parcels find you.'
                  : 'Your account is live. Capture your home Simple Address from Settings when you’re at home.',
              textAlign: TextAlign.center,
              style: SdText.body,
            ),
          ),
        ),
        if (code != null) ...[
          const SizedBox(height: 20),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(color: SdColors.ink, borderRadius: BorderRadius.circular(SdRadii.card)),
              child: Column(
                children: [
                  Text('YOUR SIMPLE ADDRESS', style: SdText.overline.copyWith(color: const Color(0xFF8FD3C1))),
                  const SizedBox(height: 4),
                  Text(code, style: SdText.code.copyWith(fontSize: 22, color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ],
      actions: [
        SdButton(
          label: 'Go to home',
          onPressed: () {
            ref.read(signupProvider.notifier).finish();
            context.go(rider ? Routes.riderHome : Routes.home);
          },
        ),
      ],
    );
  }
}
