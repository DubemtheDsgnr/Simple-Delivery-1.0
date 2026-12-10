import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';
import 'rider_data.dart';

/// After each step: back to Home's checklist, or on to Ready when all
/// four are done.
Future<void> _afterStep(BuildContext context, WidgetRef ref) async {
  ref.invalidate(riderSetupProvider);
  final s = await ref.read(riderApiProvider).setup();
  if (!context.mounted) return;
  if (s.isComplete) {
    context.pushReplacement(Routes.setupReady);
  } else {
    backOr(context, Routes.riderHome);
  }
}

class _Upload extends StatelessWidget {
  const _Upload({required this.label, required this.done, required this.onTap, this.icon = SdIcons.camera, this.error = false});
  final String label;
  final bool done;
  final VoidCallback onTap;
  final String icon;
  final bool error;

  @override
  Widget build(BuildContext context) => SdCard(
        onTap: onTap,
        borderColor: error ? SdColors.errorBorder : (done ? SdColors.primary : SdColors.border),
        child: Row(
          children: [
            SdIconTile(done ? SdIcons.check : icon,
                background: done ? SdColors.primary : SdColors.mintSoft, foreground: done ? Colors.white : SdColors.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: SdText.subtitle.copyWith(fontSize: 14.5))),
            Text(done ? 'Retake' : 'Upload', style: SdText.label.copyWith(color: SdColors.primary)),
          ],
        ),
      );
}

// ------------------------------------------------------------------ identity

class SetupIdentityScreen extends ConsumerStatefulWidget {
  const SetupIdentityScreen({super.key});

  @override
  ConsumerState<SetupIdentityScreen> createState() => _SetupIdentityScreenState();
}

class _SetupIdentityScreenState extends ConsumerState<SetupIdentityScreen> {
  final _bvn = TextEditingController();
  String? _front;
  String? _back;
  String? _selfie;
  bool _tried = false;
  bool _busy = false;

  @override
  void dispose() {
    _bvn.dispose();
    super.dispose();
  }

  Future<String?> _pick() => ref.read(mediaServiceProvider).pickProfilePhoto();

  Future<void> _submit() async {
    setState(() => _tried = true);
    if (_bvn.text.length != 11 || _front == null || _back == null || _selfie == null) {
      SdToast.show(context, 'Add your BVN, both sides of your licence and a selfie');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(riderApiProvider).submitIdentity(bvn: _bvn.text, licenceFront: _front!, licenceBack: _back!, selfie: _selfie!);
      if (mounted) await _afterStep(context, ref);
    } on ApiException catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SdPage(
      title: 'Verify identity',
      onBack: () => backOr(context, Routes.riderHome),
      actions: [
        if (kDebugMode)
          SdDevFillButton(
            label: 'Fill demo identity',
            visible: true,
            onPressed: () => setState(() {
              _bvn.text = '22145678901';
              _front = _back = _selfie = 'mock://doc.jpg';
            }),
          ),
        SdButton(label: 'Submit for checks', variant: SdButtonVariant.dark, loading: _busy, onPressed: _submit),
      ],
      children: [
        const SdStepProgress(step: 1, total: 4, label: 'Identity'),
        const SizedBox(height: 18),
        const SdTitleBlock(title: 'Who you are', subtitle: 'We check these against your BVN. Senders only see your name and photo.'),
        const SizedBox(height: 16),
        SdTextField(
          label: 'BVN',
          required: true,
          controller: _bvn,
          hint: '11 digits',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(11)],
          errorText: _tried && _bvn.text.length != 11 ? 'A BVN has 11 digits' : null,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 6),
        Text('Dial *565*0# on the phone linked to your bank to get it.', style: SdText.caption),
        const SdSectionLabel('Driver’s licence'),
        _Upload(label: 'Front of licence', icon: SdIcons.id, done: _front != null, error: _tried && _front == null, onTap: () async {
          final p = await _pick();
          if (p != null) setState(() => _front = p);
        }),
        const SizedBox(height: 8),
        _Upload(label: 'Back of licence', icon: SdIcons.id, done: _back != null, error: _tried && _back == null, onTap: () async {
          final p = await _pick();
          if (p != null) setState(() => _back = p);
        }),
        const SdSectionLabel('Selfie'),
        _Upload(label: 'Take a selfie', done: _selfie != null, error: _tried && _selfie == null, onTap: () async {
          final p = await _pick();
          if (p != null) setState(() => _selfie = p);
        }),
      ],
    );
  }
}

// ------------------------------------------------------------------ vehicle

class SetupVehicleScreen extends ConsumerStatefulWidget {
  const SetupVehicleScreen({super.key});

  @override
  ConsumerState<SetupVehicleScreen> createState() => _SetupVehicleScreenState();
}

class _SetupVehicleScreenState extends ConsumerState<SetupVehicleScreen> {
  static const _types = ['Motorbike', 'Bicycle', 'Car', 'Van'];
  String _type = 'Motorbike';
  final _model = TextEditingController();
  final _plate = TextEditingController();
  bool _tried = false;
  bool _busy = false;

  @override
  void dispose() {
    _model.dispose();
    _plate.dispose();
    super.dispose();
  }

  bool get _needsPlate => _type != 'Bicycle';

  Future<void> _submit() async {
    setState(() => _tried = true);
    if (_model.text.trim().isEmpty || (_needsPlate && _plate.text.trim().length < 5)) return;
    setState(() => _busy = true);
    try {
      await ref.read(riderApiProvider).submitVehicle(type: _type, plate: _plate.text, model: _model.text);
      if (mounted) await _afterStep(context, ref);
    } on ApiException catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SdPage(
      title: 'Your vehicle',
      onBack: () => backOr(context, Routes.riderHome),
      actions: [SdButton(label: 'Save vehicle', variant: SdButtonVariant.dark, loading: _busy, onPressed: _submit)],
      children: [
        const SdStepProgress(step: 2, total: 4, label: 'Vehicle'),
        const SizedBox(height: 18),
        Text('Vehicle type', style: SdText.label),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final t in _types) SdChip(label: t, selected: _type == t, onTap: () => setState(() => _type = t))]),
        const SizedBox(height: 16),
        SdTextField(
          label: 'Make and model',
          required: true,
          controller: _model,
          hint: 'e.g. Bajaj Boxer',
          textCapitalization: TextCapitalization.words,
          errorText: _tried && _model.text.trim().isEmpty ? 'Enter the make and model' : null,
          onChanged: (_) => setState(() {}),
        ),
        if (_needsPlate) ...[
          const SizedBox(height: 12),
          SdTextField(
            label: 'Plate number',
            required: true,
            controller: _plate,
            hint: 'e.g. LND 482 KJ',
            textCapitalization: TextCapitalization.characters,
            errorText: _tried && _plate.text.trim().length < 5 ? 'Enter the plate number' : null,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ payout

class SetupPayoutScreen extends ConsumerStatefulWidget {
  const SetupPayoutScreen({super.key});

  @override
  ConsumerState<SetupPayoutScreen> createState() => _SetupPayoutScreenState();
}

class _SetupPayoutScreenState extends ConsumerState<SetupPayoutScreen> {
  static const _banks = ['GTBank', 'Access Bank', 'First Bank', 'UBA', 'Zenith Bank', 'Kuda', 'Opay', 'Moniepoint'];
  String? _bank;
  final _account = TextEditingController();
  String? _mismatch;
  String? _verifiedName;
  bool _busy = false;

  @override
  void dispose() {
    _account.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_bank == null || _account.text.length != 10) {
      SdToast.show(context, 'Pick your bank and enter the 10 digit account number');
      return;
    }
    setState(() {
      _busy = true;
      _mismatch = null;
    });
    try {
      final name = await ref.read(riderApiProvider).submitPayout(bank: _bank!, accountNumber: _account.text);
      setState(() => _verifiedName = name);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (mounted) await _afterStep(context, ref);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == ApiErrorCodes.bvnMismatch) {
        setState(() => _mismatch = e.message);
      } else {
        showApiError(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SdPage(
      title: 'Payout account',
      onBack: () => backOr(context, Routes.riderHome),
      actions: [SdButton(label: 'Verify account', variant: SdButtonVariant.dark, loading: _busy, onPressed: _submit)],
      children: [
        const SdStepProgress(step: 3, total: 4, label: 'Payout'),
        const SizedBox(height: 18),
        const SdTitleBlock(title: 'Where should we pay you?', subtitle: 'The account must be in your name, linked to your BVN.'),
        const SizedBox(height: 16),
        Text('Bank', style: SdText.label),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final b in _banks) SdChip(label: b, selected: _bank == b, onTap: () => setState(() => _bank = b))]),
        const SizedBox(height: 16),
        SdTextField(
          label: 'Account number',
          required: true,
          controller: _account,
          hint: '10 digits',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          errorText: _mismatch,
          onChanged: (_) => setState(() {
            _mismatch = null;
            _verifiedName = null;
          }),
        ),
        if (_verifiedName != null) ...[
          const SizedBox(height: 10),
          Align(alignment: Alignment.centerLeft, child: SdBadge('✓ $_verifiedName', background: SdColors.successSoft, foreground: SdColors.success)),
        ],
        if (kDebugMode) ...[
          const SizedBox(height: 12),
          Text('Demo: 0000000000 shows the BVN mismatch error.', style: SdText.caption),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ permissions

class SetupPermissionsScreen extends ConsumerStatefulWidget {
  const SetupPermissionsScreen({super.key});

  @override
  ConsumerState<SetupPermissionsScreen> createState() => _SetupPermissionsScreenState();
}

class _SetupPermissionsScreenState extends ConsumerState<SetupPermissionsScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    const items = [
      (SdIcons.navigate, 'Location, always', 'So senders can follow you and offers match your route'),
      (SdIcons.camera, 'Camera', 'For pickup and drop off photos'),
      (SdIcons.bell, 'Notifications', 'So you never miss an offer'),
    ];
    return SdPage(
      title: 'Permissions',
      onBack: () => backOr(context, Routes.riderHome),
      actions: [
        SdButton(
          label: 'Allow all',
          variant: SdButtonVariant.dark,
          loading: _busy,
          onPressed: () async {
            setState(() => _busy = true);
            // TODO(permissions): request geolocator, camera and messaging
            // permissions here; this mock grants them.
            await ref.read(riderApiProvider).grantPermissions();
            if (context.mounted) await _afterStep(context, ref);
          },
        ),
      ],
      children: [
        const SdStepProgress(step: 4, total: 4, label: 'Permissions'),
        const SizedBox(height: 18),
        const SdTitleBlock(title: 'A few permissions', subtitle: 'Riding needs these. You can change them later in your phone’s settings.'),
        const SizedBox(height: 16),
        SdGroup(children: [for (final (i, t, s) in items) SdListRow(icon: i, title: t, subtitle: s, trailing: const SizedBox.shrink())]),
      ],
    );
  }
}

// ------------------------------------------------------------------ ready

class SetupReadyScreen extends ConsumerWidget {
  const SetupReadyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SdPage(
      title: '',
      actions: [
        SdButton(
          label: 'Go online',
          onPressed: () async {
            await ref.read(sessionProvider.notifier).markRiderReady();
            ref.read(onlineProvider.notifier).set(true);
            if (context.mounted) context.go(Routes.riderHome);
          },
        ),
        SdButton(
          label: 'Not now',
          variant: SdButtonVariant.outline,
          onPressed: () async {
            await ref.read(sessionProvider.notifier).markRiderReady();
            if (context.mounted) context.go(Routes.riderHome);
          },
        ),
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
              child: const SdIcon(SdIcons.bike, size: 36, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text('You’re ready to ride', style: SdText.display, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          'Go online to start receiving offers. You’re paid the fare minus 3.5% the moment each PIN matches.',
          style: SdText.body,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
