import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';
import 'sender_data.dart';

class CardsScreen extends ConsumerWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardsProvider).valueOrNull ?? const <PaymentCard>[];
    return SdPage(
      title: 'Payment cards',
      onBack: () => backOr(context, Routes.settings),
      actions: [SdButton(label: 'Add a card', onPressed: () => context.push(Routes.addCard))],
      children: [
        for (final c in cards) ...[
          Container(
            height: 150,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [SdColors.ink, SdColors.inkSoft], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(SdRadii.cardLarge),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(c.brand, style: SdText.subtitle.copyWith(color: Colors.white)),
                    const Spacer(),
                    if (c.isDefault) const SdBadge('Default', background: SdColors.primary, foreground: Colors.white),
                  ],
                ),
                const Spacer(),
                Text('••••  ••••  ••••  ${c.last4}',
                    style: SdText.code.copyWith(color: Colors.white, fontSize: 18, letterSpacing: 1.5)),
                const SizedBox(height: 6),
                Text('Expires ${c.expiry}', style: SdText.caption.copyWith(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            const SdIcon(SdIcons.lock, size: 16, color: SdColors.textMuted),
            const SizedBox(width: 8),
            Expanded(child: Text('Card details are stored by our payment partner, never on your phone.', style: SdText.caption)),
          ],
        ),
      ],
    );
  }
}

class AddCardScreen extends ConsumerStatefulWidget {
  const AddCardScreen({super.key});

  @override
  ConsumerState<AddCardScreen> createState() => _AddCardScreenState();
}

class _AddCardScreenState extends ConsumerState<AddCardScreen> {
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  bool _tried = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_number, _expiry, _cvv]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _digits => _number.text.replaceAll(RegExp(r'\D'), '');
  String? get _numberErr => _digits.length < 15 ? 'Enter the full card number' : null;
  String? get _expiryErr => RegExp(r'^(0[1-9]|1[0-2])/\d{2}$').hasMatch(_expiry.text) ? null : 'Use MM/YY';
  String? get _cvvErr => _cvv.text.length < 3 ? 'Enter the 3 digits on the back' : null;

  Future<void> _save() async {
    setState(() => _tried = true);
    if (_numberErr != null || _expiryErr != null || _cvvErr != null) return;
    setState(() => _busy = true);
    try {
      final card = await ref.read(deliveryApiProvider).addCard(number: _number.text, expiry: _expiry.text, cvv: _cvv.text);
      ref.invalidate(cardsProvider);
      if (!mounted) return;
      SdToast.show(context, '${card.brand} ending ${card.last4} added');
      backOr(context, Routes.cards);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SdPage(
      title: 'Add a card',
      onBack: () => backOr(context, Routes.cards),
      actions: [SdButton(label: 'Save card', loading: _busy, onPressed: _save)],
      children: [
        SdTextField(
          label: 'Card number',
          required: true,
          controller: _number,
          hint: '0000 0000 0000 0000',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d ]')), LengthLimitingTextInputFormatter(23)],
          autofillHints: const [AutofillHints.creditCardNumber],
          errorText: _tried ? _numberErr : null,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SdTextField(
                label: 'Expiry',
                required: true,
                controller: _expiry,
                hint: 'MM/YY',
                keyboardType: TextInputType.datetime,
                inputFormatters: [LengthLimitingTextInputFormatter(5)],
                errorText: _tried ? _expiryErr : null,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SdTextField(
                label: 'CVV',
                required: true,
                controller: _cvv,
                hint: '123',
                obscure: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                errorText: _tried ? _cvvErr : null,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text('We charge ₦50 to check the card and refund it straight away.', style: SdText.caption),
      ],
    );
  }
}
