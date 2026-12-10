import 'dart:async';

import 'package:flutter/foundation.dart';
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
import 'sender_data.dart';

// ------------------------------------------------------------------ state

/// What the sender has filled in, plus the booking once it exists.
class SendState {
  const SendState({this.draft = const DeliveryDraft(), this.deliveryId, this.quote});
  final DeliveryDraft draft;
  final String? deliveryId;
  final Quote? quote;

  SendState copyWith({DeliveryDraft? draft, String? deliveryId, Quote? quote}) =>
      SendState(draft: draft ?? this.draft, deliveryId: deliveryId ?? this.deliveryId, quote: quote ?? this.quote);
}

class SendController extends Notifier<SendState> {
  @override
  SendState build() => const SendState();

  void edit(DeliveryDraft Function(DeliveryDraft d) change) => state = state.copyWith(draft: change(state.draft));

  /// Books the delivery and starts the rider search.
  Future<void> book() async {
    final id = await ref.read(deliveryApiProvider).create(state.draft);
    state = SendState(draft: state.draft, deliveryId: id);
    ref.read(sessionProvider.notifier).markActive();
    ref.invalidate(deliveriesProvider);
  }

  void choose(Quote q) => state = state.copyWith(quote: q);

  Future<Delivery> pay(PaymentCard card) async {
    final d = await ref.read(deliveryApiProvider).acceptAndPay(state.deliveryId!, state.quote!, card);
    ref.invalidate(deliveriesProvider);
    return d;
  }

  Future<void> refund() async {
    final id = state.deliveryId;
    if (id != null) await ref.read(deliveryApiProvider).cancelForRefund(id);
    ref.invalidate(deliveriesProvider);
  }

  void reset() => state = const SendState();
}

final sendProvider = NotifierProvider<SendController, SendState>(SendController.new);

// ------------------------------------------------------------------ shared bits


class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.label});
  final int step;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: SdStepProgress(step: step, total: 4, label: label),
      );
}

/// Area, city and landmark fields for places with no GridCode.
class StreetAddressFields extends StatefulWidget {
  const StreetAddressFields({super.key, required this.value, required this.onChanged, this.showErrors = false});
  final StreetAddress value;
  final ValueChanged<StreetAddress> onChanged;
  final bool showErrors;

  @override
  State<StreetAddressFields> createState() => _StreetAddressFieldsState();
}

class _StreetAddressFieldsState extends State<StreetAddressFields> {
  late final _street = TextEditingController(text: widget.value.street);
  late final _area = TextEditingController(text: widget.value.area);
  late final _city = TextEditingController(text: widget.value.city);
  late final _land = TextEditingController(text: widget.value.landmark);

  @override
  void dispose() {
    for (final c in [_street, _area, _city, _land]) {
      c.dispose();
    }
    super.dispose();
  }

  void _emit() => widget.onChanged(StreetAddress(street: _street.text, area: _area.text, city: _city.text, landmark: _land.text));

  String? _req(TextEditingController c, String what) => widget.showErrors && c.text.trim().isEmpty ? 'Enter the $what' : null;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          SdTextField(
            label: 'Street address',
            required: true,
            controller: _street,
            hint: 'e.g. 14 Allen Avenue',
            textCapitalization: TextCapitalization.words,
            errorText: _req(_street, 'street address'),
            onChanged: (_) => _emit(),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SdTextField(
                  label: 'Area',
                  required: true,
                  controller: _area,
                  hint: 'e.g. Ikeja',
                  textCapitalization: TextCapitalization.words,
                  errorText: _req(_area, 'area'),
                  onChanged: (_) => _emit(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SdTextField(
                  label: 'City',
                  required: true,
                  controller: _city,
                  hint: 'Lagos',
                  textCapitalization: TextCapitalization.words,
                  errorText: _req(_city, 'city'),
                  onChanged: (_) => _emit(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SdTextField(
            label: 'Landmark',
            controller: _land,
            hint: 'Optional, e.g. opposite the filling station',
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => _emit(),
          ),
        ],
      );
}

/// GridCode or Street address switch.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.byCode, required this.onChanged});
  final bool byCode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SdChip(label: 'GridCode', selected: byCode, onTap: () => onChanged(true)),
          const SizedBox(width: 8),
          SdChip(label: 'Street address', selected: !byCode, onTap: () => onChanged(false)),
        ],
      );
}

// ------------------------------------------------------------------ 1. item

class SendItemScreen extends ConsumerStatefulWidget {
  const SendItemScreen({super.key});

  @override
  ConsumerState<SendItemScreen> createState() => _SendItemScreenState();
}

class _SendItemScreenState extends ConsumerState<SendItemScreen> {
  late final _name = TextEditingController(text: ref.read(sendProvider).draft.itemName);
  bool _tried = false;

  static const _categories = ['Parcel', 'Documents', 'Food', 'Fashion', 'Electronics', 'Health'];

  @override
  void initState() {
    super.initState();
    // A fresh start whenever the previous booking is finished.
    if (ref.read(sendProvider).deliveryId != null) ref.read(sendProvider.notifier).reset();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(sendProvider).draft;
    final ctrl = ref.read(sendProvider.notifier);
    return SdPage(
      title: 'Send a package',
      onBack: () => backOr(context, Routes.home),
      actions: [
        SdButton(
          label: 'Continue',
          onPressed: () {
            setState(() => _tried = true);
            if (d.photoPath == null) {
              SdToast.show(context, 'Add a photo of the item');
            } else if (d.itemName.trim().isNotEmpty) {
              context.push(Routes.sendPickup);
            }
          },
        ),
      ],
      children: [
        const _StepHeader(step: 1, label: 'What are you sending?'),
        SdCard(
          onTap: () async {
            final p = await ref.read(mediaServiceProvider).pickProfilePhoto();
            if (p != null) ctrl.edit((x) => x.copyWith(photoPath: p));
          },
          borderColor: _tried && d.photoPath == null ? SdColors.errorBorder : SdColors.border,
          child: Row(
            children: [
              SdIconTile(d.photoPath == null ? SdIcons.camera : SdIcons.check,
                  background: d.photoPath == null ? SdColors.mintSoft : SdColors.primary,
                  foreground: d.photoPath == null ? SdColors.primary : Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.photoPath == null ? 'Take a photo of the item' : 'Photo added', style: SdText.subtitle.copyWith(fontSize: 14.5)),
                    const SizedBox(height: 2),
                    Text(d.photoPath == null ? 'Riders see it before they accept' : 'Tap to retake', style: SdText.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SdTextField(
          label: 'Item name',
          required: true,
          controller: _name,
          hint: 'e.g. Documents box and key',
          textCapitalization: TextCapitalization.sentences,
          errorText: _tried && d.itemName.trim().isEmpty ? 'Say what the item is' : null,
          onChanged: (v) => ctrl.edit((x) => x.copyWith(itemName: v)),
        ),
        const SizedBox(height: 16),
        Text('Category', style: SdText.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in _categories)
              SdChip(label: c, selected: d.category == c, style: SdChipStyle.dark, onTap: () => ctrl.edit((x) => x.copyWith(category: c))),
          ],
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ 2. pickup

class SendPickupScreen extends ConsumerStatefulWidget {
  const SendPickupScreen({super.key});

  @override
  ConsumerState<SendPickupScreen> createState() => _SendPickupScreenState();
}

class _SendPickupScreenState extends ConsumerState<SendPickupScreen> {
  late final _code = TextEditingController(text: ref.read(sendProvider).draft.pickupCode);
  bool _tried = false;

  @override
  void initState() {
    super.initState();
    // No home GridCode yet: pickup has to be somewhere else.
    if (ref.read(currentUserProvider)?.homeAddress == null) {
      Future.microtask(() => ref.read(sendProvider.notifier).edit((x) => x.copyWith(pickupFromHome: false)));
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(sendProvider).draft;
    final ctrl = ref.read(sendProvider.notifier);
    final home = ref.watch(currentUserProvider)?.homeAddress;
    return SdPage(
      title: 'Pickup',
      onBack: () => backOr(context, Routes.home),
      actions: [
        SdButton(
          label: 'Continue',
          onPressed: () {
            setState(() => _tried = true);
            if (d.pickupOk) context.push(Routes.sendReceiver);
          },
        ),
      ],
      children: [
        const _StepHeader(step: 2, label: 'Where should the rider pick it up?'),
        if (home != null) ...[
          _PickChoice(
            title: 'From my home',
            subtitle: '${home.code.value} · ${home.description}',
            icon: SdIcons.home,
            selected: d.pickupFromHome,
            onTap: () => ctrl.edit((x) => x.copyWith(pickupFromHome: true)),
          ),
          const SizedBox(height: 10),
        ],
        _PickChoice(
          title: 'Somewhere else',
          subtitle: 'Another GridCode or a street address',
          icon: SdIcons.map,
          selected: !d.pickupFromHome,
          onTap: () => ctrl.edit((x) => x.copyWith(pickupFromHome: false)),
        ),
        if (!d.pickupFromHome) ...[
          const SizedBox(height: 18),
          _ModeSwitch(byCode: d.pickupByCode, onChanged: (v) => ctrl.edit((x) => x.copyWith(pickupByCode: v))),
          const SizedBox(height: 14),
          if (d.pickupByCode)
            SdTextField(
              label: 'Pickup GridCode',
              required: true,
              controller: _code,
              hint: 'XXXX-XXXX',
              monospaceCode: true,
              inputFormatters: [GridCodeInputFormatter()],
              errorText: _tried && !GridCode.isValid(d.pickupCode) ? 'A GridCode looks like NSKQ-4B7D' : null,
              onChanged: (v) => ctrl.edit((x) => x.copyWith(pickupCode: v)),
            )
          else
            StreetAddressFields(
              value: d.pickupAddress,
              showErrors: _tried,
              onChanged: (a) => ctrl.edit((x) => x.copyWith(pickupAddress: a)),
            ),
        ],
      ],
    );
  }
}

class _PickChoice extends StatelessWidget {
  const _PickChoice({required this.title, required this.subtitle, required this.icon, required this.selected, required this.onTap});
  final String title;
  final String subtitle;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        child: SdCard(
          onTap: onTap,
          borderColor: selected ? SdColors.primary : SdColors.border,
          color: selected ? SdColors.mintSoft : SdColors.card,
          child: Row(
            children: [
              SdIconTile(icon, background: selected ? SdColors.primary : SdColors.mintSoft, foreground: selected ? Colors.white : SdColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: SdText.subtitle.copyWith(fontSize: 14.5)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: SdText.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? SdColors.primary : SdColors.textHint),
            ],
          ),
        ),
      );
}

// ------------------------------------------------------------------ 3. receiver

class SendReceiverScreen extends ConsumerStatefulWidget {
  const SendReceiverScreen({super.key});

  @override
  ConsumerState<SendReceiverScreen> createState() => _SendReceiverScreenState();
}

class _SendReceiverScreenState extends ConsumerState<SendReceiverScreen> {
  late final _d0 = ref.read(sendProvider).draft;
  late final _name = TextEditingController(text: _d0.receiverName);
  late final _phone = TextEditingController(text: _d0.receiverPhone);
  late final _code = TextEditingController(text: _d0.destCode);
  bool _tried = false;

  /// null: not checked, true: a known GridCode, false: not found.
  bool? _codeFound;

  @override
  void dispose() {
    for (final c in [_name, _phone, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _check(String v) async {
    setState(() => _codeFound = null);
    if (!GridCode.isValid(v)) return;
    final found = await ref.read(addressApiProvider).lookup(v);
    if (mounted && GridCode.normalizeInput(_code.text) == GridCode.normalizeInput(v)) {
      setState(() => _codeFound = found != null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(sendProvider).draft;
    final ctrl = ref.read(sendProvider.notifier);
    return SdPage(
      title: 'Receiver',
      onBack: () => backOr(context, Routes.home),
      actions: [
        if (kDebugMode)
          SdDevFillButton(
            label: 'Fill demo receiver',
            visible: true,
            onPressed: () {
              _name.text = 'Tobenna Eze';
              _phone.text = '0806 204 1187';
              _code.text = 'KLDW-9F2A';
              ctrl.edit((x) => x.copyWith(receiverName: _name.text, receiverPhone: _phone.text, destCode: _code.text, destByCode: true));
              _check(_code.text);
            },
          ),
        SdButton(
          label: 'Continue',
          onPressed: () {
            setState(() => _tried = true);
            if (d.receiverOk) context.push(Routes.sendFee);
          },
        ),
      ],
      children: [
        const _StepHeader(step: 3, label: 'Who is it going to?'),
        SdTextField(
          label: 'Receiver’s name',
          required: true,
          controller: _name,
          hint: 'Full name',
          textCapitalization: TextCapitalization.words,
          errorText: _tried && d.receiverName.trim().isEmpty ? 'Enter the receiver’s name' : null,
          onChanged: (v) => ctrl.edit((x) => x.copyWith(receiverName: v)),
        ),
        const SizedBox(height: 12),
        SdTextField(
          label: 'Receiver’s phone',
          required: true,
          controller: _phone,
          hint: '0803 000 0000',
          keyboardType: TextInputType.phone,
          errorText: _tried && d.receiverPhone.replaceAll(RegExp(r'\D'), '').length < 11 ? 'Enter an 11 digit phone number' : null,
          onChanged: (v) => ctrl.edit((x) => x.copyWith(receiverPhone: v)),
        ),
        const SizedBox(height: 18),
        Text('Deliver to', style: SdText.label),
        const SizedBox(height: 8),
        _ModeSwitch(byCode: d.destByCode, onChanged: (v) => ctrl.edit((x) => x.copyWith(destByCode: v))),
        const SizedBox(height: 14),
        if (d.destByCode) ...[
          SdTextField(
            label: 'Receiver’s GridCode',
            required: true,
            controller: _code,
            hint: 'XXXX-XXXX',
            monospaceCode: true,
            inputFormatters: [GridCodeInputFormatter()],
            errorText: _tried && !GridCode.isValid(d.destCode) ? 'A GridCode looks like KLDW-9F2A' : null,
            onChanged: (v) {
              ctrl.edit((x) => x.copyWith(destCode: v));
              _check(v);
            },
          ),
          const SizedBox(height: 8),
          if (_codeFound == true)
            const Align(alignment: Alignment.centerLeft, child: SdBadge('Verified GridCode', background: SdColors.successSoft, foreground: SdColors.success))
          else if (_codeFound == false)
            Text('We don’t know this GridCode yet. Check it, or use a street address.', style: SdText.caption.copyWith(color: SdColors.error)),
          const SizedBox(height: 8),
          Text('No GridCode? Switch to Street address and type it in.', style: SdText.caption),
        ] else
          StreetAddressFields(
            value: d.destAddress,
            showErrors: _tried,
            onChanged: (a) => ctrl.edit((x) => x.copyWith(destAddress: a)),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ 4. fee

class SendFeeScreen extends ConsumerStatefulWidget {
  const SendFeeScreen({super.key});

  @override
  ConsumerState<SendFeeScreen> createState() => _SendFeeScreenState();
}

class _SendFeeScreenState extends ConsumerState<SendFeeScreen> {
  bool _busy = false;

  static const _min = Kobo.naira(1000);
  static const _step = Kobo.naira(50);

  Future<void> _find() async {
    setState(() => _busy = true);
    try {
      await ref.read(sendProvider.notifier).book();
      if (mounted) context.go(Routes.sendQuotes);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(sendProvider).draft;
    final ctrl = ref.read(sendProvider.notifier);
    final f = d.fare;
    return SdPage(
      title: 'Delivery fee',
      onBack: () => backOr(context, Routes.home),
      actions: [SdButton(label: 'Find riders', loading: _busy, onPressed: _find)],
      children: [
        const _StepHeader(step: 4, label: 'What will you pay the rider?'),
        SdCard(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Row(
            children: [
              _RoundBtn(
                icon: Icons.remove,
                label: 'Less',
                onTap: d.riderFare - _step < _min ? null : () => ctrl.edit((x) => x.copyWith(riderFare: x.riderFare - _step)),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text('Rider fare', style: SdText.caption),
                    const SizedBox(height: 4),
                    Text(d.riderFare.format(decimals: false), style: SdText.display.copyWith(fontSize: 32)),
                  ],
                ),
              ),
              _RoundBtn(icon: Icons.add, label: 'More', onTap: () => ctrl.edit((x) => x.copyWith(riderFare: x.riderFare + _step))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final n in [2000, 2450, 3000])
              SdChip(
                label: Kobo.naira(n).format(decimals: false),
                selected: d.riderFare == Kobo.naira(n),
                onTap: () => ctrl.edit((x) => x.copyWith(riderFare: Kobo.naira(n))),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text('Riders can accept this or send their own price.', style: SdText.caption),
        const SdSectionLabel('You’ll pay'),
        FareBreakdownCard(fare: f),
        const SizedBox(height: 12),
        const _EscrowNote(),
      ],
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton.outlined(
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon, color: onTap == null ? SdColors.textHint : SdColors.primary),
        style: IconButton.styleFrom(side: const BorderSide(color: SdColors.chipBorder), fixedSize: const Size.square(48)),
      );
}

/// Rider fare, VAT, bank fee, platform fee and total.
class FareBreakdownCard extends StatelessWidget {
  const FareBreakdownCard({super.key, required this.fare});
  final FareBreakdown fare;

  @override
  Widget build(BuildContext context) => SdCard(
        child: Column(
          children: [
            SdKeyValue('Rider fare', fare.riderFare.format()),
            SdKeyValue('VAT (7.5%)', fare.vat.format()),
            SdKeyValue('Bank fee (1.5% + ₦100)', fare.bankFee.format()),
            SdKeyValue('Platform fee (3.5%)', fare.platformFee.format()),
            const Divider(height: 18, color: SdColors.border),
            SdKeyValue('Total', fare.total.format(), bold: true, valueColor: SdColors.primary),
          ],
        ),
      );
}

class _EscrowNote extends StatelessWidget {
  const _EscrowNote();

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SdIcon(SdIcons.shield, size: 18, color: SdColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Your payment is held safely until the receiver gives the rider the PIN. If no rider accepts, you get a full refund.',
              style: SdText.caption,
            ),
          ),
        ],
      );
}

// ------------------------------------------------------------------ 5. quotes

/// "Finding riders": quotes arrive one by one, each open for 40 seconds.
class QuotesScreen extends ConsumerStatefulWidget {
  const QuotesScreen({super.key});

  @override
  ConsumerState<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends ConsumerState<QuotesScreen> {
  static const _window = 40;
  final _quotes = <Quote>[];
  final _arrived = <String, DateTime>{};
  final _declined = <String>{};
  StreamSubscription<Quote>? _sub;
  Timer? _tick;
  bool _streamDone = false;

  @override
  void initState() {
    super.initState();
    final id = ref.read(sendProvider).deliveryId;
    if (id == null) return;
    _sub = ref.read(deliveryApiProvider).watchQuotes(id).listen(
          (q) => setState(() {
            _quotes.add(q);
            _arrived[q.id] = DateTime.now();
          }),
          onDone: () => setState(() => _streamDone = true),
        );
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _sub?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  int _left(Quote q) => (_window - DateTime.now().difference(_arrived[q.id]!).inSeconds).clamp(0, _window);

  List<Quote> get _open => _quotes.where((q) => !_declined.contains(q.id) && _left(q) > 0).toList();

  Future<void> _cancel() async {
    final ok = await showSdConfirmSheet(
      context,
      title: 'Cancel this delivery?',
      message: 'We’ll stop looking for riders. Nothing has been charged yet.',
      confirmLabel: 'Cancel delivery',
      cancelLabel: 'Keep looking',
      icon: SdIcons.close,
    );
    if (!ok || !mounted) return;
    await ref.read(sendProvider.notifier).refund();
    if (mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final open = _open;
    final noneLeft = _streamDone && open.isEmpty;
    final d = ref.watch(sendProvider).draft;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: SdPage(
        title: 'Rider quotes',
        onBack: _cancel,
        actions: [
          if (noneLeft) ...[
            SdButton(
              label: 'Get a full refund',
              onPressed: () async {
                await ref.read(sendProvider.notifier).refund();
                if (!context.mounted) return;
                SdToast.show(context, 'Refund started. It reaches your card in 1 to 3 days.', bottom: 100);
                context.go(Routes.home);
              },
            ),
            SdButton(
              label: 'Raise my fee and try again',
              variant: SdButtonVariant.outline,
              onPressed: () async {
                await ref.read(sendProvider.notifier).refund();
                if (context.mounted) context.go(Routes.sendFee);
              },
            ),
          ],
        ],
        children: [
          Center(
            child: SdPulse(
              size: 120,
              active: !noneLeft,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: noneLeft ? SdColors.textHint : SdColors.primary, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: const SdIcon(SdIcons.bike, size: 30, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            noneLeft ? 'No rider accepted in time' : (open.isEmpty ? 'Finding riders near you…' : '${open.length} rider${open.length == 1 ? '' : 's'} sent a price'),
            style: SdText.headline,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            noneLeft
                ? 'You haven’t been charged. Take a full refund or try a higher fee.'
                : 'Your offer: ${d.riderFare.format(decimals: false)}. Each price is open for $_window seconds.',
            style: SdText.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          for (final q in open) ...[
            _QuoteCard(
              quote: q,
              left: _left(q),
              total: _window,
              onDecline: () => setState(() => _declined.add(q.id)),
              onAccept: () {
                ref.read(sendProvider.notifier).choose(q);
                context.push(Routes.sendPay);
              },
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, required this.left, required this.total, required this.onAccept, required this.onDecline});
  final Quote quote;
  final int left;
  final int total;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final q = quote;
    return SdCard(
      child: Column(
        children: [
          Row(
            children: [
              SdAvatar(initials: q.riderName.split(' ').map((p) => p[0]).take(2).join()),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.riderName, style: SdText.subtitle.copyWith(fontSize: 14.5)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const SdIcon(SdIcons.star, size: 13, color: SdColors.accent),
                        const SizedBox(width: 4),
                        Text('${q.rating} · ${q.trips} trips · ${q.etaMinutes} min away', style: SdText.caption),
                      ],
                    ),
                  ],
                ),
              ),
              SdCountdownRing(remaining: left, total: total, size: 48),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(q.vehicle, style: SdText.caption),
              const Spacer(),
              Text(q.riderFare.format(decimals: false), style: SdText.headline.copyWith(color: SdColors.primary)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: SdButton(label: 'Decline', variant: SdButtonVariant.outline, height: 44, onPressed: onDecline)),
              const SizedBox(width: 10),
              Expanded(child: SdButton(label: 'Accept', height: 44, onPressed: onAccept)),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ 6. pay

class PayScreen extends ConsumerStatefulWidget {
  const PayScreen({super.key});

  @override
  ConsumerState<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends ConsumerState<PayScreen> {
  String? _cardId;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sendProvider);
    final q = s.quote;
    final cards = ref.watch(cardsProvider).valueOrNull ?? const <PaymentCard>[];
    if (q == null) return SdPage(title: 'Payment', onBack: () => backOr(context, Routes.home), children: const []);
    final chosen = cards.where((c) => c.id == _cardId).firstOrNull ?? cards.where((c) => c.isDefault).firstOrNull ?? cards.firstOrNull;
    return SdPage(
      title: 'Payment',
      onBack: () => backOr(context, Routes.home),
      actions: [
        SdButton(
          label: 'Pay ${q.breakdown.total.format()}',
          loading: _busy,
          enabled: chosen != null,
          onDisabledPressed: () => SdToast.show(context, 'Add a card first'),
          onPressed: () async {
            setState(() => _busy = true);
            try {
              await ref.read(sendProvider.notifier).pay(chosen!);
              if (context.mounted) context.go(Routes.sendPaid);
            } on ApiException catch (e) {
              if (context.mounted) showApiError(context, e);
            } finally {
              if (mounted) setState(() => _busy = false);
            }
          },
        ),
      ],
      children: [
        SdCard(
          child: Row(
            children: [
              SdAvatar(initials: q.riderName.split(' ').map((p) => p[0]).take(2).join()),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.riderName, style: SdText.subtitle),
                    Text('${q.vehicle} · ${q.etaMinutes} min to pickup', style: SdText.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SdSectionLabel('Summary'),
        FareBreakdownCard(fare: q.breakdown),
        SdSectionLabel(
          'Pay with',
          trailing: GestureDetector(
            onTap: () => context.push(Routes.addCard),
            child: Text('Add card', style: SdText.label.copyWith(color: SdColors.primary)),
          ),
        ),
        for (final c in cards) ...[
          SdCard(
            onTap: () => setState(() => _cardId = c.id),
            borderColor: chosen?.id == c.id ? SdColors.primary : SdColors.border,
            child: Row(
              children: [
                const SdIconTile(SdIcons.card),
                const SizedBox(width: 12),
                Expanded(child: Text('${c.brand} ending ${c.last4}', style: SdText.subtitle.copyWith(fontSize: 14.5))),
                Icon(chosen?.id == c.id ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: chosen?.id == c.id ? SdColors.primary : SdColors.textHint),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        const _EscrowNote(),
      ],
    );
  }
}

// ------------------------------------------------------------------ 7. paid

class PaidScreen extends ConsumerWidget {
  const PaidScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sendProvider);
    return SdPage(
      title: '',
      actions: [
        SdButton(
          label: 'Track delivery',
          onPressed: () {
            HapticFeedback.selectionClick();
            final router = GoRouter.of(context);
            router.go(Routes.home);
            if (s.deliveryId != null) router.push(Routes.track(s.deliveryId!));
          },
        ),
        SdButton(label: 'Back to home', variant: SdButtonVariant.outline, onPressed: () => context.go(Routes.home)),
      ],
      children: [
        const SizedBox(height: 40),
        Center(
          child: SdPulse(
            size: 130,
            child: Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(color: SdColors.primary, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const SdIcon(SdIcons.check, size: 38, strokeWidth: 3, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text('Payment confirmed', style: SdText.display, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          '${s.quote?.riderName ?? 'Your rider'} is heading to pickup. ${s.quote?.breakdown.total.format() ?? ''} is held safely until the receiver shares the PIN.',
          style: SdText.body,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
