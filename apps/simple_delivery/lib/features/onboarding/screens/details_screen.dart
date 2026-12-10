import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../../core/providers.dart';
import '../../../core/router.dart';
import '../signup_controller.dart';
import '../widgets/signup_header.dart';

/// Step 1 of 5: optional photo, names and email.
class DetailsScreen extends ConsumerStatefulWidget {
  const DetailsScreen({super.key});

  @override
  ConsumerState<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends ConsumerState<DetailsScreen> {
  late final _first = TextEditingController(text: ref.read(signupProvider).firstName);
  late final _middle = TextEditingController(text: ref.read(signupProvider).middleName);
  late final _last = TextEditingController(text: ref.read(signupProvider).lastName);
  late final _email = TextEditingController(text: ref.read(signupProvider).email);
  late final _phone = TextEditingController(text: ref.read(signupProvider).phone);

  bool get _rider => ref.read(signupProvider.notifier).isRider;

  /// Errors only show after the first submit attempt, as in the design.
  bool _tried = false;
  bool _busy = false;
  String? _serverEmailError;

  @override
  void dispose() {
    for (final c in [_first, _middle, _last, _email, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  String? get _firstErr => Validators.requiredName(_first.text, 'First name');
  String? get _lastErr => Validators.requiredName(_last.text, 'Last name');
  String? get _emailErr => _serverEmailError ?? Validators.email(_email.text);
  String? get _phoneErr =>
      !_rider ? null : (_phone.text.replaceAll(RegExp(r'\D'), '').length < 11 ? 'Enter your 11 digit phone number' : null);
  bool get _photoMissing => _rider && ref.read(signupProvider).photoPath == null;

  Future<void> _pickPhoto() async {
    final path = await ref.read(mediaServiceProvider).pickProfilePhoto();
    if (path == null || !mounted) return;
    ref.read(signupProvider.notifier).setPhoto(path);
    SdToast.show(context, 'Photo added');
  }

  void _fillDemo() {
    setState(() {
      _first.text = 'Emeka';
      _last.text = 'Obi';
      _email.text = 'emeka.obi${DateTime.now().millisecondsSinceEpoch % 1000}@email.com';
      if (_rider) _phone.text = '0803 555 0192';
      _serverEmailError = null;
    });
    ref.read(signupProvider.notifier).setPhoto('mock://profile.jpg');
  }

  Future<void> _submit() async {
    setState(() {
      _tried = true;
      _serverEmailError = null;
    });
    if (_photoMissing) SdToast.show(context, 'Riders need a clear profile photo');
    if (_firstErr != null || _lastErr != null || _emailErr != null || _phoneErr != null || _photoMissing) return;

    setState(() => _busy = true);
    try {
      await ref.read(signupProvider.notifier).submitDetails(
            firstName: _first.text,
            middleName: _middle.text,
            lastName: _last.text,
            email: _email.text,
            phone: _phone.text,
          );
      if (mounted) context.push(Routes.verify);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == ApiErrorCodes.emailTaken) {
        setState(() => _serverEmailError = e.message);
      } else {
        showApiError(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = ref.watch(signupProvider.select((s) => s.photoPath));
    final initials = '${_first.text.isEmpty ? '' : _first.text[0]}${_last.text.isEmpty ? '' : _last.text[0]}'.toUpperCase();

    return SdFormScaffold(
      // Back always returns to "Choose your role", never the onboarding slides.
      header: SignupHeader(step: 1, rider: _rider, onBack: () => context.go(Routes.role)),
      children: [
        SdTitleBlock(
          title: _rider ? 'Rider Details' : 'Personal Details',
          subtitle: _rider
              ? 'Your name, phone and a clear photo. Senders see these when you accept a job.'
              : 'Start with the basics: your name and email address.',
        ),
        const SizedBox(height: 16),
        _PhotoPicker(
          hasPhoto: photo != null,
          required: _rider,
          error: _tried && _photoMissing,
          initials: initials.isEmpty ? '+' : initials,
          onTap: _pickPhoto,
        ),
        const SizedBox(height: 12),
        AutofillGroup(
          child: Column(
            children: [
              SdTextField(
                label: 'First Name',
                required: true,
                controller: _first,
                hint: 'Enter your first name',
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
                errorText: _tried ? _firstErr : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              SdTextField(
                label: 'Middle Name',
                controller: _middle,
                hint: 'Enter your middle name',
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.middleName],
              ),
              const SizedBox(height: 12),
              SdTextField(
                label: 'Last Name',
                required: true,
                controller: _last,
                hint: 'Enter your last name',
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.familyName],
                errorText: _tried ? _lastErr : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              SdTextField(
                label: 'Email Address',
                required: true,
                controller: _email,
                hint: 'you@email.com',
                keyboardType: TextInputType.emailAddress,
                textInputAction: _rider ? TextInputAction.next : TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                errorText: _tried ? _emailErr : null,
                onChanged: (_) => setState(() => _serverEmailError = null),
                onSubmitted: (_) => _rider ? null : _submit(),
              ),
              if (_rider) ...[
                const SizedBox(height: 12),
                SdTextField(
                  label: 'Phone Number',
                  required: true,
                  controller: _phone,
                  hint: '0803 000 0000',
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  errorText: _tried ? _phoneErr : null,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ],
          ),
        ),
      ],
      actions: [
        SdDevFillButton(label: 'Fill demo details', onPressed: _fillDemo, visible: kDebugMode),
        SdButton(
          label: _rider ? 'Verify my phone' : 'Proceed to account details',
          variant: _rider ? SdButtonVariant.dark : SdButtonVariant.primary,
          loading: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.hasPhoto, required this.initials, required this.onTap, this.required = false, this.error = false});

  final bool hasPhoto;
  final bool required;
  final bool error;
  final String initials;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hasPhoto ? SdColors.primary : const Color(0xFFEEF2F0),
      ),
      child: Text(
        hasPhoto ? initials : '+',
        style: SdText.subtitle.copyWith(fontSize: 17, color: hasPhoto ? Colors.white : const Color(0xFF7D8C87)),
      ),
    );

    return SdCard(
      padding: const EdgeInsets.all(14),
      radius: SdRadii.card,
      borderColor: error ? SdColors.errorBorder : SdColors.border,
      onTap: onTap,
      child: Row(
        children: [
          hasPhoto
              ? avatar
              : SdDashedBorder(color: const Color(0xFFB9CBC4), radius: 26, child: avatar),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(hasPhoto ? 'Profile photo uploaded' : (required ? 'Add a profile photo (required)' : 'Add a profile photo (optional)'), style: SdText.subtitle.copyWith(fontSize: 14)),
                const SizedBox(height: 3),
                Text(
                  hasPhoto ? 'Change photo' : 'Upload photo',
                  style: SdText.label.copyWith(color: SdColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
