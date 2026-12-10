import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../../core/router.dart';
import '../signup_controller.dart';
import '../widgets/illustrations.dart';

class AccountTypeScreen extends ConsumerWidget {
  const AccountTypeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(signupProvider.select((s) => s.role));
    final ctrl = ref.read(signupProvider.notifier);
    final isRider = role == AccountRole.rider;

    return SdFormScaffold(
      children: [
        Text('CHOOSE YOUR ROLE', style: SdText.overline.copyWith(color: SdColors.primary)),
        const SizedBox(height: 6),
        Semantics(header: true, child: Text('Create an Account', style: SdText.title)),
        const SizedBox(height: 14),
        const AccountTypeArt(),
        const SizedBox(height: 14),
        Text(
          'A community-powered logistics network where senders and riders work hand in hand. '
          'Every job is backed by photo evidence and verified addresses, so packages move from '
          'handover to destination with confidence.',
          style: SdText.body.copyWith(fontSize: 14),
        ),
        const SizedBox(height: 20),
        Text('I want to join as', style: SdText.label.copyWith(fontSize: 13, color: SdColors.ink)),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SdChoiceCard(
                  icon: const SdIcon(SdIcons.box, size: 24),
                  title: 'Sender / Receiver',
                  subtitle: 'Send parcels and receive them at your code',
                  selected: !isRider,
                  onTap: () => ctrl.chooseRole(AccountRole.senderReceiver),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SdChoiceCard(
                  icon: const SdIcon(SdIcons.truck, size: 24),
                  title: 'Delivery Rider',
                  subtitle: 'Pick up jobs nearby and earn per delivery',
                  selected: isRider,
                  onTap: () => ctrl.chooseRole(AccountRole.rider),
                ),
              ),
            ],
          ),
        ),
      ],
      actions: [
        SdButton(
          label: isRider ? 'Proceed as a rider' : 'Proceed',
          variant: isRider ? SdButtonVariant.dark : SdButtonVariant.primary,
          onPressed: () => context.go(Routes.details),
        ),
        SdLinkPrompt(prompt: 'Already have an account?', action: 'Login', onPressed: () => context.go(Routes.login)),
      ],
    );
  }
}
