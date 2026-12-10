import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_design/sd_design.dart';

import '../../../core/router.dart';
import '../signup_controller.dart';
import '../widgets/signup_header.dart';

/// Step 2 of 5: 6 digit email code with a 45 second resend cooldown.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  static const _length = 6;
  static const _cooldown = 45;

  String _code = '';
  bool _wrong = false;
  bool _checking = false;
  int _resendIn = _cooldown;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendIn = _cooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendIn <= 1) t.cancel();
      setState(() => _resendIn = (_resendIn - 1).clamp(0, _cooldown));
    });
  }

  void _type(String digit) {
    if (_checking || _code.length >= _length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _code += digit;
      _wrong = false;
    });
    if (_code.length == _length) _verify();
  }

  void _delete() {
    if (_checking || _code.isEmpty) return;
    setState(() {
      _code = _code.substring(0, _code.length - 1);
      _wrong = false;
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final digits = (data?.text ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < _length) {
      if (mounted) SdToast.show(context, 'No $_length digit code on your clipboard');
      return;
    }
    setState(() {
      _code = digits.substring(0, _length);
      _wrong = false;
    });
    _verify();
  }

  Future<void> _verify() async {
    setState(() => _checking = true);
    try {
      await ref.read(signupProvider.notifier).verifyOtp(_code);
      if (mounted) context.push(Routes.password);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == ApiErrorCodes.otpInvalid) {
        HapticFeedback.heavyImpact();
        setState(() => _wrong = true);
      } else {
        showApiError(context, e);
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    try {
      await ref.read(signupProvider.notifier).resendOtp();
      if (!mounted) return;
      setState(() {
        _code = '';
        _wrong = false;
      });
      _startCooldown();
      SdToast.show(context, 'A new code is on its way');
    } on ApiException catch (e) {
      if (mounted) showApiError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(signupProvider);
    final ctrl = ref.read(signupProvider.notifier);
    final rider = ctrl.isRider;
    final email = ctrl.contact;

    return SdFormScaffold(
      header: SignupHeader(step: 2, rider: rider, onBack: () => context.pop()),
      children: [
        SdTitleBlock(
          title: 'Enter OTP',
          subtitleRich: TextSpan(
            text: 'An OTP has been sent to ',
            children: [TextSpan(text: email, style: const TextStyle(color: SdColors.ink, fontWeight: FontWeight.w700))],
          ),
        ),
        const SizedBox(height: 18),
        SdOtpBoxes(value: _code, length: _length, error: _wrong),
        const SizedBox(height: 10),
        if (_wrong)
          Text(
            'That code is incorrect. Check it and try again.',
            style: SdText.label.copyWith(color: SdColors.error),
          ),
        if (_checking) const LinearProgressIndicator(minHeight: 2, color: SdColors.primary, backgroundColor: SdColors.mintSoft),
        const SizedBox(height: 6),
        _ResendRow(secondsLeft: _resendIn, onResend: _resend),
        if (kDebugMode) ...[
          const SizedBox(height: 6),
          Text('Mock API code: ${MockBackend.demoOtp}', style: SdText.caption.copyWith(color: SdColors.primaryDeep)),
        ],
      ],
      actions: [
        SdKeypad(onDigit: _type, onDelete: _delete, leftKeyLabel: 'Paste', onLeftKey: _paste),
      ],
    );
  }
}

class _ResendRow extends StatelessWidget {
  const _ResendRow({required this.secondsLeft, required this.onResend});

  final int secondsLeft;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final style = SdText.bodySmall.copyWith(fontSize: 13);
    if (secondsLeft > 0) {
      return Text('Resend code in 0:${secondsLeft.toString().padLeft(2, '0')}', style: style);
    }
    return Row(
      children: [
        Text('Didn’t get it? ', style: style),
        TextButton(
          onPressed: onResend,
          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, SdSizes.touchTarget)),
          child: Text('Resend code', style: style.copyWith(color: SdColors.primary, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
