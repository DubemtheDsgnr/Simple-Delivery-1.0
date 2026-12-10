import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../../core/router.dart';
import '../signup_controller.dart';
import '../widgets/signup_header.dart';

/// Step 5 of 5: notification channels and location.
///
/// TODO(permissions): when a toggle is on, request the OS permission on
/// Continue (firebase_messaging for push, geolocator for location).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _busy = false;

  Future<void> _continue() async {
    setState(() => _busy = true);
    try {
      await ref.read(signupProvider.notifier).savePrefs();
      if (mounted) context.go(Routes.created);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(signupProvider.select((s) => s.prefs));
    final ctrl = ref.read(signupProvider.notifier);

    final rows = <(String, String, String, bool, NotificationPrefs Function(bool))>[
      ('Push notifications', 'Incoming packages, rider updates', SdIcons.bell, prefs.push, (v) => prefs.copyWith(push: v)),
      ('SMS backup', 'When push can’t reach you', SdIcons.phone, prefs.sms, (v) => prefs.copyWith(sms: v)),
      ('WhatsApp', 'Handover PINs and receipts', SdIcons.chat, prefs.whatsapp, (v) => prefs.copyWith(whatsapp: v)),
      ('Location', 'Only to capture addresses', SdIcons.pin, prefs.location, (v) => prefs.copyWith(location: v)),
    ];

    return SdFormScaffold(
      header: const SignupHeader(step: 5),
      children: [
        const SdTitleBlock(
          title: 'Stay in the loop',
          subtitle: 'We tell you the moment a package is heading your way, before a rider is even chosen.',
        ),
        const SizedBox(height: 16),
        for (final (label, sub, icon, on, update) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SdCard(
              radius: SdRadii.card,
              padding: const EdgeInsets.all(14),
              onTap: () => ctrl.setPrefs(update(!on)),
              child: Row(
                children: [
                  SdIconTile(icon),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: SdText.subtitle.copyWith(fontSize: 14)),
                        const SizedBox(height: 2),
                        Text(sub, style: SdText.caption.copyWith(fontWeight: FontWeight.w400)),
                      ],
                    ),
                  ),
                  SdToggle(value: on, semanticsLabel: label, onChanged: (v) => ctrl.setPrefs(update(v))),
                ],
              ),
            ),
          ),
      ],
      actions: [SdButton(label: 'Continue', loading: _busy, onPressed: _continue)],
    );
  }
}
