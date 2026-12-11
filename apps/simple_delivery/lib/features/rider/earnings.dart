import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';
import 'rider_data.dart';

class EarningsTab extends ConsumerWidget {
  const EarningsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = ref.watch(walletProvider).valueOrNull;
    final ready = ref.watch(currentUserProvider)?.riderReady ?? false;
    return SdPage(
      title: 'Earnings',
      children: [
        SdDarkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Wallet balance', style: SdText.overline.copyWith(color: Colors.white70)),
              const SizedBox(height: 6),
              Text((w?.balance ?? Kobo.zero).format(), style: SdText.display.copyWith(color: Colors.white, fontSize: 30)),
              const SizedBox(height: 14),
              SdButton(
                label: 'Withdraw',
                variant: SdButtonVariant.inverse,
                height: 46,
                enabled: ready && (w?.balance ?? Kobo.zero) > FareRules.withdrawalFee,
                onDisabledPressed: () => SdToast.show(context, ready ? 'Nothing to withdraw yet' : 'Add a payout account in rider setup first'),
                onPressed: () => context.push(Routes.withdraw),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: SdStatCard(icon: SdIcons.clock, value: (w?.today ?? Kobo.zero).format(decimals: false), label: 'Today')),
            const SizedBox(width: 10),
            Expanded(child: SdStatCard(icon: SdIcons.calendar, value: (w?.week ?? Kobo.zero).format(decimals: false), label: 'This week')),
          ],
        ),
        const SdSectionLabel('Transactions'),
        if (w == null || w.txns.isEmpty)
          const SdEmptyState(icon: SdIcons.wallet, title: 'No earnings yet', message: 'Payouts land here the moment a receiver’s PIN matches.')
        else
          SdGroup(
            children: [
              for (final t in w.txns)
                SdListRow(
                  icon: t.amount.value >= 0 ? SdIcons.arrowDownLeft : SdIcons.arrowUpRight,
                  title: t.title,
                  subtitle: '${t.subtitle} · ${shortWhen(t.at)}',
                  trailing: Text(
                    '${t.amount.value >= 0 ? '+' : ''}${t.amount.format()}',
                    style: SdText.subtitle.copyWith(fontSize: 14, color: t.amount.value >= 0 ? SdColors.success : SdColors.ink),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key});

  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  final _amount = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Kobo get _value => Kobo.naira(int.tryParse(_amount.text.replaceAll(RegExp(r'\D'), '')) ?? 0);

  @override
  Widget build(BuildContext context) {
    final w = ref.watch(walletProvider).valueOrNull;
    final balance = w?.balance ?? Kobo.zero;
    final max = balance - FareRules.withdrawalFee;
    final v = _value;
    return SdPage(
      title: 'Withdraw',
      onBack: () => backOr(context, Routes.earnings),
      actions: [
        SdButton(
          label: v.value > 0 ? 'Withdraw ${v.format(decimals: false)}' : 'Withdraw',
          loading: _busy,
          enabled: v.value > 0 && v <= max,
          onDisabledPressed: () => setState(() => _err = v.value == 0 ? 'Enter an amount' : 'You can withdraw up to ${max.format()}'),
          onPressed: () async {
            setState(() => _busy = true);
            try {
              await ref.read(riderApiProvider).withdraw(v);
              ref.invalidate(walletProvider);
              if (context.mounted) context.pushReplacement(Routes.withdrawDone, extra: v);
            } on ApiException catch (e) {
              if (mounted) setState(() => _err = e.message);
            } finally {
              if (mounted) setState(() => _busy = false);
            }
          },
        ),
      ],
      children: [
        Text('Available ${balance.format()}', style: SdText.bodySmall),
        const SizedBox(height: 14),
        SdTextField(
          label: 'Amount (₦)',
          controller: _amount,
          hint: '0',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          errorText: _err,
          onChanged: (_) => setState(() => _err = null),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final n in [5000, 10000, 20000])
              SdChip(label: Kobo.naira(n).format(decimals: false), selected: v == Kobo.naira(n), onTap: () => setState(() {
                    _amount.text = '$n';
                    _err = null;
                  })),
            SdChip(label: 'All', selected: false, onTap: () => setState(() {
                  _amount.text = '${max.wholeNaira}';
                  _err = null;
                })),
          ],
        ),
        const SdSectionLabel('Summary'),
        SdCard(
          child: Column(
            children: [
              SdKeyValue('Withdrawal', v.format()),
              SdKeyValue('Transfer fee', FareRules.withdrawalFee.format()),
              const Divider(height: 18, color: SdColors.border),
              SdKeyValue('Taken from wallet', (v + FareRules.withdrawalFee).format(), bold: true),
              SdKeyValue('Arrives in your bank', v.format(), valueColor: SdColors.success),
            ],
          ),
        ),
      ],
    );
  }
}

class WithdrawDoneScreen extends StatelessWidget {
  const WithdrawDoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final amount = GoRouterState.of(context).extra as Kobo?;
    return SdPage(
      title: '',
      actions: [SdButton(label: 'Back to earnings', onPressed: () => context.go(Routes.earnings))],
      children: [
        const SizedBox(height: 50),
        Center(
          child: SdPulse(
            size: 130,
            child: Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(color: SdColors.primary, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const SdIcon(SdIcons.bank, size: 34, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text('Withdrawal on its way', style: SdText.display, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          '${amount?.format() ?? 'Your money'} will reach your bank within minutes. A ₦50 fee was taken from your wallet.',
          style: SdText.body,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
