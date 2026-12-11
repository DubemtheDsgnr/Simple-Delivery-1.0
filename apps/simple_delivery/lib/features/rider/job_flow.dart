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
import 'rider_data.dart';

// ------------------------------------------------------------------ offer

/// Waits for the next offer, then gives the rider 30 seconds to decline,
/// propose a price or accept.
class JobOfferScreen extends ConsumerStatefulWidget {
  const JobOfferScreen({super.key});

  @override
  ConsumerState<JobOfferScreen> createState() => _JobOfferScreenState();
}

class _JobOfferScreenState extends ConsumerState<JobOfferScreen> {
  static const _window = 30;
  JobOffer? _offer;
  int _left = _window;
  Timer? _t;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    _t?.cancel();
    setState(() => _offer = null);
    final o = await ref.read(riderApiProvider).nextOffer();
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _offer = o;
      _left = _window;
    });
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) {
        t.cancel();
        SdToast.show(context, 'Offer expired. Looking for another…');
        _load();
      }
    });
  }

  Future<void> _accept() async {
    final o = _offer!;
    _t?.cancel();
    setState(() => _busy = true);
    await ref.read(riderApiProvider).accept(o);
    ref.read(jobProvider.notifier).start(o);
    if (mounted) context.pushReplacement(Routes.job);
  }

  Future<void> _propose() async {
    final o = _offer!;
    var price = o.fare + const Kobo.naira(300);
    final sent = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: SdColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Propose your price', style: SdText.headline),
                const SizedBox(height: 4),
                Text('Offer is ${o.fare.format(decimals: false)}. The sender can accept or decline.', style: SdText.bodySmall, textAlign: TextAlign.center),
                const SizedBox(height: 18),
                Row(
                  children: [
                    IconButton.outlined(
                      tooltip: 'Less',
                      onPressed: price - const Kobo.naira(100) <= o.fare ? null : () => set(() => price = price - const Kobo.naira(100)),
                      icon: const Icon(Icons.remove),
                    ),
                    Expanded(child: Text(price.format(decimals: false), style: SdText.display, textAlign: TextAlign.center)),
                    IconButton.outlined(tooltip: 'More', onPressed: () => set(() => price = price + const Kobo.naira(100)), icon: const Icon(Icons.add)),
                  ],
                ),
                const SizedBox(height: 6),
                Text('You’d receive ${riderPayout(price).format()}', style: SdText.caption),
                const SizedBox(height: 18),
                SdButton(label: 'Send price', variant: SdButtonVariant.dark, onPressed: () => Navigator.of(ctx).pop(true)),
              ],
            ),
          ),
        ),
      ),
    );
    if (sent != true || !mounted) return;
    await ref.read(riderApiProvider).propose(o, price);
    if (!mounted) return;
    SdToast.show(context, 'Price sent. The sender accepted ${price.format(decimals: false)}.');
    // The mock sender always accepts the proposal.
    final accepted = JobOffer(
      id: o.id,
      itemName: o.itemName,
      pickupArea: o.pickupArea,
      dropArea: o.dropArea,
      distanceKm: o.distanceKm,
      fare: price,
      senderName: o.senderName,
    );
    _t?.cancel();
    ref.read(jobProvider.notifier).start(accepted);
    if (mounted) context.pushReplacement(Routes.job);
  }

  @override
  Widget build(BuildContext context) {
    final o = _offer;
    return SdPage(
      title: o == null ? 'Finding jobs' : 'New job offer',
      onBack: () => backOr(context, Routes.riderHome),
      actions: [
        if (o != null) ...[
          SdButton(label: 'Accept ${o.fare.format(decimals: false)}', loading: _busy, onPressed: _accept),
          Row(
            children: [
              Expanded(
                child: SdButton(
                  label: 'Decline',
                  variant: SdButtonVariant.outline,
                  onPressed: () {
                    SdToast.show(context, 'Declined. Looking for another…');
                    _load();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: SdButton(label: 'Propose price', variant: SdButtonVariant.outline, onPressed: _propose)),
            ],
          ),
        ],
      ],
      children: [
        if (o == null) ...[
          const SizedBox(height: 60),
          const Center(
            child: SdPulse(
              size: 140,
              child: CircleAvatar(radius: 34, backgroundColor: SdColors.ink, child: SdIcon(SdIcons.bike, size: 30, color: Colors.white)),
            ),
          ),
          const SizedBox(height: 20),
          Text('Looking for jobs near you…', style: SdText.headline, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text('Offers usually come within a minute.', style: SdText.bodySmall, textAlign: TextAlign.center),
        ] else ...[
          Center(child: SdCountdownRing(remaining: _left, total: _window, size: 76)),
          const SizedBox(height: 16),
          SdDarkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(o.fare.format(decimals: false), style: SdText.display.copyWith(color: Colors.white)),
                    const Spacer(),
                    SdBadge('${o.distanceKm} km', background: SdColors.inkSoft, foreground: Colors.white),
                  ],
                ),
                const SizedBox(height: 4),
                Text('You receive ${o.payout.format()} after 3.5% commission', style: SdText.caption.copyWith(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SdCard(
            child: Column(
              children: [
                _Line(icon: SdIcons.box, label: 'Pickup', value: o.pickupArea),
                const SizedBox(height: 10),
                _Line(icon: SdIcons.pin, label: 'Drop off', value: o.dropArea),
                const Divider(height: 22, color: SdColors.border),
                SdKeyValue('Item', o.itemName),
                SdKeyValue('Sender', o.senderName),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.label, required this.value});
  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SdIconTile(icon, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(label, style: SdText.caption), Text(value, style: SdText.subtitle.copyWith(fontSize: 14))],
            ),
          ),
        ],
      );
}

// ------------------------------------------------------------------ job

/// One screen that walks the rider through the job, stage by stage.
class JobFlowScreen extends ConsumerWidget {
  const JobFlowScreen({super.key});

  static const _titles = {
    JobStage.recipientCode: 'Recipient GridCode',
    JobStage.confirm: 'Confirm the job',
    JobStage.pickupPhoto: 'Pickup photo',
    JobStage.enRoute: 'On the way',
    JobStage.arrived: 'You’ve arrived',
    JobStage.dropPhoto: 'Drop off photo',
    JobStage.pin: 'Receiver’s PIN',
    JobStage.delivered: 'Delivered',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = ref.watch(jobProvider);
    final o = job.offer;
    if (o == null) {
      return SdPage(
        title: 'Job',
        onBack: () => context.go(Routes.riderHome),
        children: const [SdEmptyState(icon: SdIcons.bike, title: 'No job in progress', message: 'Go online from Home to get offers.')],
      );
    }
    final ctrl = ref.read(jobProvider.notifier);
    final stage = job.stage;
    final Widget body = switch (stage) {
      JobStage.recipientCode => _RecipientCode(onOk: () => ctrl.go(JobStage.confirm)),
      JobStage.confirm => _Confirm(offer: o, onOk: () => ctrl.go(JobStage.pickupPhoto)),
      JobStage.pickupPhoto => _PhotoStep(
          title: 'Photograph the package at pickup',
          note: 'Show the label clearly. It protects you if anything is disputed.',
          photo: job.pickupPhoto,
          onPhoto: ctrl.setPickupPhoto,
          cta: 'Start delivery',
          onOk: () => ctrl.go(JobStage.enRoute),
        ),
      JobStage.enRoute => _EnRoute(offer: o, onOk: () => ctrl.go(JobStage.arrived)),
      JobStage.arrived => _Arrived(offer: o, onOk: () => ctrl.go(JobStage.dropPhoto)),
      JobStage.dropPhoto => _PhotoStep(
          title: 'Photograph the handover',
          note: 'Take it at the door with the package in view.',
          photo: job.dropPhoto,
          onPhoto: ctrl.setDropPhoto,
          cta: 'Enter receiver’s PIN',
          onOk: () => ctrl.go(JobStage.pin),
        ),
      JobStage.pin => const _PinStep(),
      JobStage.delivered => _Delivered(payout: job.payout ?? o.payout, onDone: () {
          ctrl.finish();
          context.go(Routes.riderHome);
        }),
    };
    final step = JobStage.values.indexOf(stage);
    return PopScope(
      canPop: stage == JobStage.delivered,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) SdToast.show(context, 'Finish or report this job first');
      },
      child: SdPage(
        title: _titles[stage]!,
        trailing: stage == JobStage.delivered
            ? null
            : IconButton(
                tooltip: 'Help',
                onPressed: () => context.push(Routes.help),
                icon: const SdIcon(SdIcons.help, color: SdColors.ink),
              ),
        children: [
          if (stage != JobStage.delivered) ...[
            SdSegmentBar(count: JobStage.values.length - 1, filled: step + 1),
            const SizedBox(height: 18),
          ],
          body,
        ],
      ),
    );
  }
}

class _RecipientCode extends ConsumerStatefulWidget {
  const _RecipientCode({required this.onOk});
  final VoidCallback onOk;

  @override
  ConsumerState<_RecipientCode> createState() => _RecipientCodeState();
}

class _RecipientCodeState extends ConsumerState<_RecipientCode> {
  final _code = TextEditingController();
  String? _err;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await ref.read(riderApiProvider).verifyRecipientCode(ref.read(jobProvider).offer!.id, _code.text);
      widget.onOk();
    } on ApiException catch (e) {
      if (mounted) setState(() => _err = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SdTitleBlock(title: 'Check the label', subtitle: 'Type the GridCode written on the package. It must match this job.'),
          const SizedBox(height: 16),
          SdTextField(
            label: 'Recipient GridCode',
            controller: _code,
            hint: 'XXXX-XXXX',
            monospaceCode: true,
            inputFormatters: [GridCodeInputFormatter()],
            errorText: _err,
            onChanged: (_) => setState(() => _err = null),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 8),
            Text('Demo codes: KLDW-9F2A, OGMK-2X41', style: SdText.caption),
          ],
          const SizedBox(height: 18),
          SdButton(label: 'Check code', variant: SdButtonVariant.dark, loading: _busy, enabled: GridCode.isValid(_code.text), onPressed: _check,
              onDisabledPressed: () => SdToast.show(context, 'A GridCode looks like KLDW-9F2A')),
        ],
      );
}

class _Confirm extends StatelessWidget {
  const _Confirm({required this.offer, required this.onOk});
  final JobOffer offer;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(alignment: Alignment.centerLeft, child: SdBadge('✓ GridCode matches', background: SdColors.successSoft, foreground: SdColors.success)),
          const SizedBox(height: 14),
          SdCard(
            child: Column(
              children: [
                _Line(icon: SdIcons.box, label: 'Pickup', value: offer.pickupArea),
                const SizedBox(height: 10),
                _Line(icon: SdIcons.pin, label: 'Drop off', value: offer.dropArea),
                const Divider(height: 22, color: SdColors.border),
                SdKeyValue('Item', offer.itemName),
                SdKeyValue('Sender', offer.senderName),
                SdKeyValue('Your payout', offer.payout.format(), bold: true, valueColor: SdColors.success),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SdButton(label: 'I have the package', variant: SdButtonVariant.dark, onPressed: onOk),
        ],
      );
}

class _PhotoStep extends ConsumerWidget {
  const _PhotoStep({required this.title, required this.note, required this.photo, required this.onPhoto, required this.cta, required this.onOk});
  final String title;
  final String note;
  final String? photo;
  final ValueChanged<String> onPhoto;
  final String cta;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SdTitleBlock(title: title, subtitle: note),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () async {
              final p = await ref.read(mediaServiceProvider).pickProfilePhoto();
              if (p != null) onPhoto(p);
            },
            child: SdDashedBorder(
              color: photo == null ? SdColors.dashed : SdColors.primary,
              child: Container(
                height: 200,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: photo == null ? SdColors.card : SdColors.mintSoft,
                  borderRadius: BorderRadius.circular(SdRadii.card),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SdIcon(photo == null ? SdIcons.camera : SdIcons.check, size: 34, color: SdColors.primary),
                    const SizedBox(height: 8),
                    Text(photo == null ? 'Tap to take a photo' : 'Photo saved · tap to retake', style: SdText.label.copyWith(color: SdColors.primary)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          SdButton(
            label: cta,
            variant: SdButtonVariant.dark,
            enabled: photo != null,
            onPressed: onOk,
            onDisabledPressed: () => SdToast.show(context, 'Take the photo first'),
          ),
        ],
      );
}

class _EnRoute extends StatelessWidget {
  const _EnRoute({required this.offer, required this.onOk});
  final JobOffer offer;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SdDarkCard(
            child: Row(
              children: [
                const SdIcon(SdIcons.navigate, color: SdColors.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Heading to ${offer.dropArea}', style: SdText.subtitle.copyWith(color: Colors.white)),
                      const SizedBox(height: 2),
                      Text('${offer.distanceKm} km · the sender can see you live', style: SdText.caption.copyWith(color: Colors.white70)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SdButton(
            label: 'Open in Maps',
            variant: SdButtonVariant.outline,
            icon: const SdIcon(SdIcons.map, size: 18),
            onPressed: () => SdToast.show(context, 'Opens turn by turn directions'),
          ),
          const SizedBox(height: 10),
          SdButton(label: 'I’ve arrived', variant: SdButtonVariant.dark, onPressed: onOk),
        ],
      );
}

/// At the door: a 5 minute wait timer and a button to ping the receiver.
class _Arrived extends StatefulWidget {
  const _Arrived({required this.offer, required this.onOk});
  final JobOffer offer;
  final VoidCallback onOk;

  @override
  State<_Arrived> createState() => _ArrivedState();
}

class _ArrivedState extends State<_Arrived> {
  int _pings = 0;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SdTitleBlock(title: 'Waiting for the receiver', subtitle: 'We’ve told them you’re here. Wait up to 5 minutes.'),
          const SizedBox(height: 18),
          SdCountdown(
            seconds: 300,
            builder: (context, left) => Center(
              child: Column(
                children: [
                  SdCountdownRing(remaining: left, total: 300, size: 110),
                  const SizedBox(height: 6),
                  Text('${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')} left', style: SdText.caption),
                ],
              ),
            ),
            onDone: () => SdToast.show(context, 'Wait time is up. Call support if the receiver isn’t there.'),
          ),
          const SizedBox(height: 18),
          SdButton(
            label: _pings == 0 ? 'Ping the receiver' : 'Ping again ($_pings sent)',
            variant: SdButtonVariant.outline,
            icon: const SdIcon(SdIcons.bell, size: 18),
            onPressed: _pings >= 3
                ? null
                : () {
                    setState(() => _pings++);
                    SdToast.show(context, 'Receiver notified by push and SMS');
                  },
          ),
          const SizedBox(height: 10),
          SdButton(label: 'Receiver is here', variant: SdButtonVariant.dark, onPressed: widget.onOk),
        ],
      );
}

class _PinStep extends ConsumerStatefulWidget {
  const _PinStep();

  @override
  ConsumerState<_PinStep> createState() => _PinStepState();
}

class _PinStepState extends ConsumerState<_PinStep> {
  String _pin = '';
  bool _wrong = false;
  bool _busy = false;
  int _tries = 0;

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await ref.read(jobProvider.notifier).completeWithPin(_pin);
    } on ApiException catch (e) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        _wrong = true;
        _tries++;
        _pin = '';
      });
      if (e.code != ApiErrorCodes.pinWrong) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SdTitleBlock(title: 'Ask for the 4 digit PIN', subtitle: 'The receiver sees it in their app. Payment is released when it matches.'),
          const SizedBox(height: 18),
          SdOtpBoxes(value: _pin, length: 4, error: _wrong, height: 60),
          const SizedBox(height: 10),
          if (_wrong)
            Text(
              _tries >= 3 ? 'Still wrong. Call support before trying again.' : 'That PIN doesn’t match. Ask the receiver to check it.',
              style: SdText.label.copyWith(color: SdColors.error),
              textAlign: TextAlign.center,
            ),
          if (kDebugMode) Text('Demo PIN: ${MockBackend.demoPin}', style: SdText.caption, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          if (_busy) const Center(child: CircularProgressIndicator(color: SdColors.primary)),
          SdKeypad(
            onDigit: (d) {
              if (_busy || _pin.length >= 4) return;
              setState(() {
                _pin += d;
                _wrong = false;
              });
              if (_pin.length == 4) _submit();
            },
            onDelete: () => setState(() {
              if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
            }),
          ),
        ],
      );
}

class _Delivered extends StatelessWidget {
  const _Delivered({required this.payout, required this.onDone});
  final Kobo payout;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 30),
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
          const SizedBox(height: 20),
          Text('Delivered!', style: SdText.display, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text('The PIN matched and your payout is in your wallet.', style: SdText.body, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          SdDarkCard(
            child: Column(
              children: [
                Text('Paid to wallet', style: SdText.overline.copyWith(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(payout.format(), style: SdText.display.copyWith(color: Colors.white, fontSize: 30)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SdButton(label: 'Back to home', onPressed: onDone),
        ],
      );
}
