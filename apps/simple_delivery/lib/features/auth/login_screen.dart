import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';

/// Login for everyone. Wrong details keep you here with a message; a
/// rider only account opens in rider mode, anyone else in sender mode.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _pw = TextEditingController();
  bool _busy = false;

  /// Shown under the password when the details don't match. You stay here.
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  bool get _ready => _email.text.trim().isNotEmpty && _pw.text.length >= 4;

  Future<void> _login() async {
    setState(() => _busy = true);
    try {
      final session = await ref.read(authApiProvider).login(email: _email.text, password: _pw.text);
      ref.read(sessionProvider.notifier).signIn(session);
      if (!mounted) return;
      context.go(ref.read(sessionProvider).isRiderMode ? Routes.riderHome : Routes.home);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == ApiErrorCodes.invalidCredentials) {
        setState(() => _error = e.message);
      } else {
        showApiError(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SdFormScaffold(
      children: [
        const SizedBox(height: 16),
        const Align(alignment: Alignment.centerLeft, child: SdLogo(width: 128)),
        const SizedBox(height: 36),
        const SdTitleBlock(title: 'Login', subtitle: 'Enter your credentials to access your account'),
        const SizedBox(height: 18),
        AutofillGroup(
          child: Column(
            children: [
              SdTextField(
                label: 'Email Address',
                controller: _email,
                hint: 'Enter your email address',
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => _error = null),
              ),
              const SizedBox(height: 14),
              SdTextField(
                label: 'Password',
                controller: _pw,
                hint: 'Enter your password',
                obscure: true,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                errorText: _error,
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _ready ? _login() : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SdButton(
          label: 'Login',
          enabled: _ready,
          loading: _busy,
          onPressed: _login,
          onDisabledPressed: () => SdToast.show(context, 'Enter your email and password'),
        ),
        SdButton(
          label: 'Forgot password?',
          variant: SdButtonVariant.text,
          height: SdSizes.touchTarget,
          onPressed: () => context.push(Routes.forgot),
        ),
      ],
      actions: [
        if (kDebugMode)
          Row(
            children: [
              Expanded(
                child: SdDevFillButton(
                  label: 'Demo sender',
                  visible: true,
                  onPressed: () => setState(() {
                    _email.text = MockBackend.senderEmail;
                    _pw.text = MockBackend.demoPassword;
                    _error = null;
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SdDevFillButton(
                  label: 'Demo rider',
                  visible: true,
                  onPressed: () => setState(() {
                    _email.text = MockBackend.riderEmail;
                    _pw.text = MockBackend.riderPassword;
                    _error = null;
                  }),
                ),
              ),
            ],
          ),
        SdLinkPrompt(prompt: 'Don’t have an account?', action: 'Sign up', onPressed: () => context.go(Routes.role)),
      ],
    );
  }
}
