import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';

/// Asks first, then logs out and returns to Login. Shared by both lanes.
Future<void> confirmLogout(BuildContext context, WidgetRef ref) async {
  final ok = await showSdConfirmSheet(
    context,
    title: 'Log out of Simple Delivery?',
    message: 'You’ll need your email and password to log back in.',
    confirmLabel: 'Log out',
  );
  if (!ok || !context.mounted) return;
  final router = GoRouter.of(context);
  await ref.read(sessionProvider.notifier).signOut();
  router.go(Routes.login);
}

/// Profile summary card at the top of both Settings tabs.
class ProfileCard extends ConsumerWidget {
  const ProfileCard({super.key, this.rider = false});
  final bool rider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(currentUserProvider);
    if (u == null) return const SizedBox.shrink();
    return SdCard(
      onTap: () => context.push(Routes.personal),
      child: Row(
        children: [
          SdAvatar(initials: u.initials, size: 54, background: rider ? SdColors.ink : SdColors.primary, foreground: Colors.white),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.fullName, style: SdText.headline),
                const SizedBox(height: 2),
                Text(u.email, style: SdText.caption),
                const SizedBox(height: 6),
                SdBadge(
                  rider ? 'Rider mode' : 'Sender and receiver',
                  background: rider ? SdColors.riderSoft : SdColors.mintSoft,
                  foreground: rider ? SdColors.rider : SdColors.primaryDeep,
                ),
              ],
            ),
          ),
          const SdIcon(SdIcons.chevronRight, size: 18, color: SdColors.textHint),
        ],
      ),
    );
  }
}

/// The switch card. Going to rider mode the first time leads into setup.
class SwitchModeCard extends ConsumerStatefulWidget {
  const SwitchModeCard({super.key, required this.to});
  final AppMode to;

  @override
  ConsumerState<SwitchModeCard> createState() => _SwitchModeCardState();
}

class _SwitchModeCardState extends ConsumerState<SwitchModeCard> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final toRider = widget.to == AppMode.rider;
    final u = ref.watch(currentUserProvider);
    final subtitle = toRider
        ? (u?.riderReady ?? false) ? 'Go online and take jobs near you' : 'Set up your rider profile and start earning'
        : 'Send packages and receive them at your GridCode';
    return SdDarkCard(
      onTap: _busy
          ? null
          : () async {
              setState(() => _busy = true);
              final router = GoRouter.of(context);
              await ref.read(sessionProvider.notifier).switchTo(widget.to);
              router.go(toRider ? Routes.riderHome : Routes.home);
            },
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: toRider ? SdColors.rider : SdColors.primary, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: const SdIcon(SdIcons.swap, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(toRider ? 'Switch to Rider' : 'Switch to Sender', style: SdText.subtitle.copyWith(color: Colors.white)),
                const SizedBox(height: 2),
                Text(subtitle, style: SdText.caption.copyWith(color: Colors.white70)),
              ],
            ),
          ),
          _busy
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const SdIcon(SdIcons.chevronRight, size: 18, color: Colors.white70),
        ],
      ),
    );
  }
}

class SenderSettingsTab extends ConsumerWidget {
  const SenderSettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(currentUserProvider);
    return SdPage(
      title: 'Settings',
      children: [
        const ProfileCard(),
        const SizedBox(height: 12),
        const SwitchModeCard(to: AppMode.rider),
        const SdSectionLabel('Account'),
        SdGroup(
          children: [
            SdListRow(icon: SdIcons.user, title: 'Personal details', subtitle: 'Name, email and phone', onTap: () => context.push(Routes.personal)),
            SdListRow(
              icon: SdIcons.pin,
              title: 'Saved addresses',
              subtitle: u?.homeAddress?.code.value ?? 'Add your home GridCode',
              onTap: () => context.push(Routes.addresses),
            ),
            SdListRow(icon: SdIcons.card, title: 'Payment cards', subtitle: 'Cards for paying riders', onTap: () => context.push(Routes.cards)),
          ],
        ),
        const SdSectionLabel('Support'),
        SdGroup(
          children: [
            SdListRow(icon: SdIcons.help, title: 'Help and support', subtitle: 'FAQs, chat and call us', onTap: () => context.push(Routes.help)),
            SdListRow(icon: SdIcons.shield, title: 'Privacy and safety', onTap: () => context.push(Routes.help)),
          ],
        ),
        const SizedBox(height: 24),
        SdLogoutButton(onPressed: () => confirmLogout(context, ref)),
        const SizedBox(height: 12),
        Center(child: Text('Simple Delivery 1.0.0', style: SdText.caption)),
      ],
    );
  }
}

/// Saved addresses: the home GridCode, captured where you stand.
class AddressesScreen extends ConsumerStatefulWidget {
  const AddressesScreen({super.key});

  @override
  ConsumerState<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends ConsumerState<AddressesScreen> {
  bool _busy = false;

  Future<void> _capture() async {
    setState(() => _busy = true);
    try {
      final fix = await ref.read(locationServiceProvider).currentFix();
      final api = ref.read(addressApiProvider);
      final a = await api.captureAddress(latitude: fix.latitude, longitude: fix.longitude, accuracyMetres: fix.accuracyMetres);
      await api.saveHomeAddress(a);
      final u = ref.read(currentUserProvider);
      if (u != null) ref.read(sessionProvider.notifier).updateUser(u.copyWith(homeAddress: a));
      if (mounted) SdToast.show(context, 'Home saved as ${a.code.value}');
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final home = ref.watch(currentUserProvider)?.homeAddress;
    return SdPage(
      title: 'Saved addresses',
      onBack: () => backOr(context, Routes.settings),
      actions: [
        SdButton(
          label: home == null ? 'Capture my home here' : 'Recapture my home',
          variant: home == null ? SdButtonVariant.primary : SdButtonVariant.outline,
          loading: _busy,
          onPressed: _capture,
        ),
      ],
      children: [
        if (home == null)
          const SdEmptyState(
            icon: SdIcons.pin,
            title: 'No home address yet',
            message: 'Stand at your front door and capture it. You’ll get an 8 character GridCode to share.',
          )
        else
          SdCard(
            child: Row(
              children: [
                const SdIconTile(SdIcons.home),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${home.label.text} · ${home.code.value}', style: SdText.subtitle),
                      const SizedBox(height: 2),
                      Text(home.description, style: SdText.caption),
                    ],
                  ),
                ),
                SdBadge('±${home.accuracyMetres.round()} m'),
              ],
            ),
          ),
      ],
    );
  }
}
