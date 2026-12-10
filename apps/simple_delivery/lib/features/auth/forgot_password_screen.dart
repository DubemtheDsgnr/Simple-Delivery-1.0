import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';

enum _Step { contact, code, password, done }

/// Forgot password: email or phone → 6 digit code → new password → done.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _contact = TextEditingController();
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  _Step _step = _Step.contact;
  String? _resetId;
  String _code = '';
  bool _wrong = false;
  bool _busy = false;

  AuthApi get _auth => ref.read(authApiProvider);

  @override
  void dispose() {
    for (final c in [_contact, _pw, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == ApiErrorCodes.otpInvalid) {
        setState(() => _wrong = true);
      } else {
        showApiError(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() {
    switch (_step) {
      case _Step.contact || _Step.done:
        context.go(Routes.login);
      case _Step.code:
        setState(() => _step = _Step.contact);
      case _Step.password:
        setState(() => _step = _Step.code);
    }
  }

  void _type(String d) {
    if (_busy || _code.length >= 6) return;
    setState(() {
      _code += d;
      _wrong = false;
    });
    if (_code.length == 6) {
      _run(() async {
        await _auth.verifyResetOtp(_resetId!, _code);
        if (mounted) setState(() => _step = _Step.password);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_step) {
      _Step.contact => SdPage(
          title: 'Reset password',
          onBack: _back,
          actions: [
            SdButton(
              label: 'Send code',
              loading: _busy,
              enabled: _contact.text.trim().length >= 5,
              onDisabledPressed: () => SdToast.show(context, 'Enter your email or phone number'),
              onPressed: () => _run(() async {
                _resetId = await _auth.startPasswordReset(_contact.text);
                if (mounted) setState(() => _step = _Step.code);
              }),
            ),
          ],
          children: [
            const SdTitleBlock(title: 'Forgot your password?', subtitle: 'Enter the email or phone number on your account and we’ll send a 6 digit code.'),
            const SizedBox(height: 18),
            SdTextField(
              label: 'Email or phone number',
              controller: _contact,
              hint: 'you@email.com',
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      _Step.code => SdPage(
          title: 'Reset password',
          onBack: _back,
          children: [
            SdTitleBlock(
              title: 'Enter the code',
              subtitleRich: TextSpan(
                text: 'We sent a code to ',
                children: [TextSpan(text: _contact.text.trim(), style: const TextStyle(color: SdColors.ink, fontWeight: FontWeight.w700))],
              ),
            ),
            const SizedBox(height: 18),
            SdOtpBoxes(value: _code, error: _wrong),
            if (_wrong) ...[
              const SizedBox(height: 10),
              Text('That code is incorrect. Check it and try again.', style: SdText.label.copyWith(color: SdColors.error)),
            ],
            if (kDebugMode) ...[
              const SizedBox(height: 10),
              Text('Demo code: ${MockBackend.demoOtp}', style: SdText.caption),
            ],
            const SizedBox(height: 18),
            SdKeypad(
              onDigit: _type,
              onDelete: () => setState(() {
                if (_code.isNotEmpty) _code = _code.substring(0, _code.length - 1);
                _wrong = false;
              }),
            ),
          ],
        ),
      _Step.password => SdPage(
          title: 'Reset password',
          onBack: _back,
          actions: [
            SdButton(
              label: 'Save new password',
              loading: _busy,
              enabled: PasswordStrength(_pw.text).isStrong && _pw.text == _confirm.text,
              onDisabledPressed: () => SdToast.show(
                context,
                PasswordStrength(_pw.text).isStrong ? 'Passwords don’t match' : 'Make the password stronger first',
              ),
              onPressed: () => _run(() async {
                await _auth.setNewPassword(_resetId!, _pw.text);
                if (mounted) setState(() => _step = _Step.done);
              }),
            ),
          ],
          children: [
            const SdTitleBlock(title: 'Create a new password', subtitle: 'At least 8 characters with a mix of letters and numbers.'),
            const SizedBox(height: 18),
            SdTextField(label: 'New password', controller: _pw, obscure: true, hint: 'New password', onChanged: (_) => setState(() {})),
            const SizedBox(height: 12),
            SdStrengthMeter(score: PasswordStrength(_pw.text).score, label: PasswordStrength(_pw.text).label, isEmpty: _pw.text.isEmpty),
            const SizedBox(height: 12),
            SdTextField(
              label: 'Confirm password',
              controller: _confirm,
              obscure: true,
              hint: 'Type it again',
              errorText: _confirm.text.isNotEmpty && _confirm.text != _pw.text ? 'Passwords don’t match' : null,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      _Step.done => SdPage(
          title: '',
          actions: [SdButton(label: 'Back to login', onPressed: () => context.go(Routes.login))],
          children: [
            const SizedBox(height: 60),
            const Center(child: SdIconTile(SdIcons.lock, size: 84)),
            const SizedBox(height: 22),
            Text('Password updated', style: SdText.display, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('Log in with your new password.', style: SdText.body, textAlign: TextAlign.center),
          ],
        ),
    };
  }
}
