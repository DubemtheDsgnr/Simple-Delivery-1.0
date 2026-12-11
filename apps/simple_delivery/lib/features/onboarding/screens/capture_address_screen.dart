import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../../core/router.dart';
import '../signup_controller.dart';
import '../widgets/signup_header.dart';

/// Step 4 of 5: stand at the door, capture a GPS fix, get a GridCode.
class CaptureAddressScreen extends ConsumerStatefulWidget {
  const CaptureAddressScreen({super.key});

  @override
  ConsumerState<CaptureAddressScreen> createState() => _CaptureAddressScreenState();
}

class _CaptureAddressScreenState extends ConsumerState<CaptureAddressScreen> {
  bool _capturing = false;
  bool _saving = false;

  Future<void> _capture() async {
    setState(() => _capturing = true);
    try {
      await ref.read(signupProvider.notifier).captureHere();
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _continue() async {
    setState(() => _saving = true);
    try {
      await ref.read(signupProvider.notifier).confirmAddress();
      if (mounted) context.go(Routes.notifications);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _skip() {
    ref.read(signupProvider.notifier).skipAddress();
    context.go(Routes.notifications);
    SdToast.show(context, 'You can capture your address later in Settings');
  }

  @override
  Widget build(BuildContext context) {
    final address = ref.watch(signupProvider.select((s) => s.address));
    final captured = address != null;

    return SdFormScaffold(
      header: const SignupHeader(step: 4),
      children: [
        SdTitleBlock(
          title: captured ? 'This is your address now' : 'Capture your home address',
          subtitle: captured
              ? 'Share the code with anyone sending you a package. They see the code, never your street.'
              : 'Stand at your door or gate, where you want riders to arrive, and tap capture. It takes a few seconds.',
        ),
        const SizedBox(height: 16),
        Center(child: _Radar(active: !captured)),
        const SizedBox(height: 16),
        if (address != null)
          _AddressCard(
            address: address,
            onLabel: (l) => ref.read(signupProvider.notifier).labelAddress(l),
          ),
      ],
      actions: [
        if (captured)
          SdButton(label: 'Continue', loading: _saving, onPressed: _continue)
        else ...[
          SdButton(
            label: _capturing ? 'Locking on to your location…' : 'Capture here',
            enabled: !_capturing,
            onPressed: _capture,
          ),
          const SizedBox(height: 4),
          SdButton(
            label: 'I’m not at home right now',
            variant: SdButtonVariant.text,
            height: SdSizes.touchTarget,
            onPressed: _capturing ? null : _skip,
          ),
        ],
      ],
    );
  }
}

class _Radar extends StatelessWidget {
  const _Radar({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    Widget ring(double inset, {Color? border, Color? fill}) => Positioned.fill(
          child: Padding(
            padding: EdgeInsets.all(inset),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fill,
                border: border == null ? null : Border.all(color: border),
              ),
            ),
          ),
        );

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 232,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ring(0, border: const Color(0xFFCFE3DB)),
            ring(34, border: const Color(0xFFB7D8CB)),
            ring(68, fill: SdColors.mintSoft),
            SdPulse(
              size: 96,
              active: active,
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(color: SdColors.primary, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: const SdIcon(SdIcons.pin, size: 28, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address, required this.onLabel});

  final SimpleAddress address;
  final ValueChanged<AddressLabel> onLabel;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      ),
      child: SdCard(
        radius: SdRadii.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Your Simple Address', style: SdText.overline)),
                SdBadge('Verified · ±${address.accuracyMetres.round()} m'),
              ],
            ),
            const SizedBox(height: 12),
            Semantics(
              label: 'Simple Address ${address.code.value.split('').join(' ')}',
              excludeSemantics: true,
              child: Text(address.code.value, style: SdText.code),
            ),
            const SizedBox(height: 12),
            Text(address.description, style: SdText.caption.copyWith(fontSize: 12.5, color: SdColors.textBody, fontWeight: FontWeight.w400)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final l in AddressLabel.values)
                  SdChip(label: l.text, selected: address.label == l, onTap: () => onLabel(l)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
