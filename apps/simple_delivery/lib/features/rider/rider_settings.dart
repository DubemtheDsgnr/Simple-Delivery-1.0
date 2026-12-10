import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/router.dart';
import '../sender/sender_settings.dart' show ProfileCard, SwitchModeCard, confirmLogout;
import 'rider_data.dart';

class RiderSettingsTab extends ConsumerWidget {
  const RiderSettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(riderSetupProvider).valueOrNull ?? const RiderSetup();
    String state(bool done) => done ? 'Verified' : 'Not set up';
    return SdPage(
      title: 'Settings',
      children: [
        const ProfileCard(rider: true),
        const SizedBox(height: 12),
        const SwitchModeCard(to: AppMode.sender),
        const SdSectionLabel('Rider profile'),
        SdGroup(
          children: [
            SdListRow(icon: SdIcons.id, title: 'Identity', subtitle: state(setup.identity), onTap: setup.identity ? null : () => context.push(Routes.setupIdentity)),
            SdListRow(icon: SdIcons.bike, title: 'Vehicle', subtitle: state(setup.vehicle), onTap: () => context.push(Routes.setupVehicle)),
            SdListRow(icon: SdIcons.bank, title: 'Payout account', subtitle: state(setup.payout), onTap: () => context.push(Routes.setupPayout)),
          ],
        ),
        const SdSectionLabel('Account'),
        SdGroup(
          children: [
            SdListRow(icon: SdIcons.user, title: 'Personal details', onTap: () => context.push(Routes.personal)),
            SdListRow(icon: SdIcons.help, title: 'Help and support', onTap: () => context.push(Routes.help)),
          ],
        ),
        const SizedBox(height: 24),
        SdLogoutButton(onPressed: () => confirmLogout(context, ref)),
      ],
    );
  }
}
