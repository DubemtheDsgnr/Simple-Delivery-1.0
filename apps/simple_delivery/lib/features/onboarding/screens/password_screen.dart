import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../../core/router.dart';
import '../signup_controller.dart';
import '../widgets/signup_header.dart';

/// Step 3 of 5: password with live strength checks. Creates the account.
class PasswordScreen extends ConsumerStatefulWidget {
  const PasswordScreen({super.key});

  @override
  ConsumerState<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends ConsumerState<PasswordScreen> {
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _pw.dispose();
    _confirm.dispose();
    super.dispose();
  }

  PasswordStrength get _strength => PasswordStrength(_pw.text);
  bool get _mismatch => _confirm.text.isNotEmpty && _confirm.text != _pw.text;
  bool get _ok => _strength.isStrong && _pw.text == _confirm.text;

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await ref.read(signupProvider.notifier).setPassword(_pw.text);
      // The account now exists, so the user can't step back into signup.
      // Senders go on to capture their home address; riders are done and
      // finish rider setup from Home.
      if (mounted) context.go(ref.read(signupProvider.notifier).isRider ? Routes.created : Routes.address);
    } on ApiException catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _strength;
    final checks = [
      ('At least 8 characters', s.hasLength),
      ('Uppercase letter', s.hasUpper),
      ('Lowercase letter', s.hasLower),
      ('Number or symbol', s.hasNumberOrSymbol),
    ];

    return SdFormScaffold(
      header: SignupHeader(step: 3, rider: ref.read(signupProvider.notifier).isRider, onBack: () => context.pop()),
      children: [
        const SdTitleBlock(title: 'Create Password', subtitle: 'At least 8 characters with a mix of letters and numbers.'),
        const SizedBox(height: 16),
        AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SdTextField(
                label: 'Password',
                controller: _pw,
                hint: 'Create a password',
                obscure: true,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              SdStrengthMeter(score: s.score, label: s.label, isEmpty: _pw.text.isEmpty),
              const SizedBox(height: 12),
              for (final (label, ok) in checks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      SdIcon(ok ? SdIcons.check : SdIcons.dot, size: 15, strokeWidth: 3, color: ok ? SdColors.primary : SdColors.disabledText),
                      const SizedBox(width: 8),
                      Text(label, style: SdText.caption.copyWith(fontSize: 12.5, color: ok ? SdColors.primary : SdColors.disabledText)),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              SdTextField(
                label: 'Confirm Password',
                controller: _confirm,
                hint: 'Type it again',
                obscure: true,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.done,
                errorText: _mismatch ? 'Passwords don’t match' : null,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _ok ? _submit() : null,
              ),
            ],
          ),
        ),
      ],
      actions: [
        SdDevFillButton(
          label: 'Fill demo password',
          visible: kDebugMode,
          onPressed: () => setState(() {
            _pw.text = 'Simple2026!';
            _confirm.text = 'Simple2026!';
          }),
        ),
        SdButton(
          label: 'Proceed',
          enabled: _ok,
          loading: _busy,
          onPressed: _submit,
          onDisabledPressed: () => SdToast.show(
            context,
            s.isStrong ? 'Passwords don’t match' : 'Make the password stronger first',
          ),
        ),
      ],
    );
  }
}
