import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';

class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  static const _faqs = [
    ('What is a GridCode?', 'An 8 character code like NSKQ-4B7D for an exact spot. Riders use it instead of long directions.'),
    ('When is my money released?', 'Your payment is held until the receiver gives the rider the 4 digit PIN. Then the rider is paid.'),
    ('What if no rider accepts?', 'You get a full refund. You can also raise your fee and try again.'),
    ('How do riders get paid?', 'Straight into their wallet when the PIN matches, minus 3.5%. Withdrawals cost ₦50.'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rider = ref.watch(sessionProvider).isRiderMode;
    return SdPage(
      title: 'Help and support',
      onBack: () => backOr(context, rider ? Routes.riderSettings : Routes.settings),
      children: [
        SdGroup(
          children: [
            SdListRow(icon: SdIcons.chat, title: 'Chat with support', subtitle: 'Replies in about 5 minutes', onTap: () => SdToast.show(context, 'Support chat opens here')),
            SdListRow(icon: SdIcons.phone, title: 'Call us', subtitle: '+234 1 700 0000', onTap: () => SdToast.show(context, 'Calling support…')),
          ],
        ),
        const SdSectionLabel('Common questions'),
        for (final (q, a) in _faqs) ...[
          SdCard(
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: Text(q, style: SdText.subtitle.copyWith(fontSize: 14.5)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [Text(a, style: SdText.bodySmall)],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
