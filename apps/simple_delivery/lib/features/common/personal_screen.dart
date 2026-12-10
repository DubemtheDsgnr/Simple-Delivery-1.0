import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';

/// Read only account details. Name and email changes go through support
/// because they're tied to identity checks.
class PersonalScreen extends ConsumerWidget {
  const PersonalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final u = s.user;
    return SdPage(
      title: 'Personal details',
      onBack: () => backOr(context, s.isRiderMode ? Routes.riderSettings : Routes.settings),
      children: [
        if (u != null) ...[
          Center(child: SdAvatar(initials: u.initials, size: 84, background: SdColors.primary, foreground: Colors.white)),
          const SizedBox(height: 18),
          SdCard(
            child: Column(
              children: [
                SdKeyValue('First name', u.firstName),
                if (u.middleName != null) SdKeyValue('Middle name', u.middleName!),
                SdKeyValue('Last name', u.lastName),
                SdKeyValue('Email', u.email),
                SdKeyValue('Phone', u.phone ?? 'Not added'),
                SdKeyValue('Account ID', u.id),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('To change your name or email, contact support. They’re linked to your identity checks.', style: SdText.caption),
        ],
      ],
    );
  }
}
