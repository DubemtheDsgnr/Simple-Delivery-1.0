import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';
import 'sender_data.dart';

/// Sender and receiver tabs: Home, Delivery, Activity, Settings.
class SenderShell extends StatelessWidget {
  const SenderShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: shell,
        bottomNavigationBar: SdBottomTabs(
          items: SdTabs.sender,
          index: shell.currentIndex,
          onSelect: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        ),
      );
}

/// Date and time, greeting, avatar and bell. Shared by both Homes.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key, this.riderMode = false});
  final bool riderMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SdDateTimeBar(),
        const SizedBox(height: 14),
        Row(
          children: [
            SdAvatar(
              initials: user?.initials ?? '',
              size: 46,
              background: riderMode ? SdColors.ink : SdColors.primary,
              foreground: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(SdDateTimeBar.greeting(now), style: SdText.caption.copyWith(fontSize: 12.5, color: SdColors.textBody, fontWeight: FontWeight.w400)),
                  Text(user?.firstName ?? '', style: SdText.headline.copyWith(fontSize: 19)),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: 'Notifications',
              child: Material(
                color: SdColors.card,
                shape: const CircleBorder(side: BorderSide(color: SdColors.border)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => SdToast.show(context, 'No new notifications', bottom: 100),
                  child: const SizedBox.square(dimension: 46, child: Center(child: SdIcon(SdIcons.bell, color: SdColors.ink))),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class SenderHomeTab extends ConsumerWidget {
  const SenderHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final deliveries = ref.watch(deliveriesProvider);
    final code = user?.homeAddress?.code.value;
    final list = deliveries.valueOrNull ?? const <Delivery>[];
    final active = list.where((d) => d.status.isActive).toList();
    final recent = list.where((d) => !d.status.isActive).take(3).toList();

    return Scaffold(
      backgroundColor: SdColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: SdColors.primary,
          onRefresh: () => ref.refresh(deliveriesProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              const HomeHeader(),
              const SizedBox(height: 20),
              SdHeroCard(
                onTap: () => context.push(Routes.sendItem),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Send a package', style: SdText.headline.copyWith(color: Colors.white, fontSize: 19)),
                          const SizedBox(height: 4),
                          Text(
                            'To a GridCode or a street address. Riders bid, you pick.',
                            style: SdText.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(SdRadii.button)),
                            child: Text('Start a delivery', style: SdText.label.copyWith(color: SdColors.primary, fontSize: 13.5)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(16)),
                      alignment: Alignment.center,
                      child: const SdIcon(SdIcons.send, size: 26, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _AddressCard(code: code),
              if (active.isNotEmpty) ...[
                const SdSectionLabel('In progress'),
                for (final d in active) ...[DeliveryTile(delivery: d), const SizedBox(height: 10)],
              ],
              SdSectionLabel(
                'Recent',
                trailing: recent.isEmpty
                    ? null
                    : GestureDetector(
                        onTap: () => StatefulNavigationShell.of(context).goBranch(2),
                        child: Text('See all', style: SdText.label.copyWith(color: SdColors.primary)),
                      ),
              ),
              if (deliveries.isLoading && list.isEmpty)
                const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: SdColors.primary)))
              else if (recent.isEmpty && active.isEmpty)
                SdEmptyState(
                  icon: SdIcons.box,
                  title: 'No deliveries yet',
                  message: 'When you send or receive a package it shows up here, with live tracking and the handover PIN.',
                  action: 'Send your first package',
                  onAction: () => context.push(Routes.sendItem),
                )
              else
                for (final d in recent) ...[DeliveryTile(delivery: d), const SizedBox(height: 10)],
            ],
          ),
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.code});
  final String? code;

  @override
  Widget build(BuildContext context) {
    if (code == null) {
      return SdCard(
        onTap: () => context.push(Routes.addresses),
        child: Row(
          children: [
            const SdIconTile(SdIcons.pin),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Get your GridCode', style: SdText.subtitle.copyWith(fontSize: 14.5)),
                  const SizedBox(height: 2),
                  Text('Capture your home so parcels find you', style: SdText.caption),
                ],
              ),
            ),
            const SdIcon(SdIcons.chevronRight, size: 18, color: SdColors.textHint),
          ],
        ),
      );
    }
    return SdDarkCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your Simple Address', style: SdText.overline.copyWith(color: const Color(0xFF8FD3C1))),
                const SizedBox(height: 6),
                Text(code!, style: SdText.code.copyWith(color: Colors.white, fontSize: 22)),
              ],
            ),
          ),
          Material(
            color: SdColors.inkSoft,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SdRadii.button)),
            child: InkWell(
              customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SdRadii.button)),
              onTap: () {
                Clipboard.setData(ClipboardData(text: code!));
                SdToast.show(context, 'GridCode copied', bottom: 100);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const SdIcon(SdIcons.copy, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                    Text('Copy', style: SdText.label.copyWith(color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One delivery in a list. Active ones open live tracking; finished ones
/// open the trip summary.
class DeliveryTile extends StatelessWidget {
  const DeliveryTile({super.key, required this.delivery});
  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final d = delivery;
    final sent = d.direction == DeliveryDirection.sent;
    final (Color bg, Color fg) = switch (d.status) {
      DeliveryStatus.delivered => (SdColors.successSoft, SdColors.success),
      DeliveryStatus.refunded => (SdColors.dangerSoft, SdColors.danger),
      _ => (SdColors.warnSoft, SdColors.warnText),
    };
    return SdCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push(d.status.isActive ? Routes.track(d.id) : Routes.trip(d.id)),
      child: Row(
        children: [
          SdIconTile(
            sent ? SdIcons.arrowUpRight : SdIcons.arrowDownLeft,
            background: sent ? SdColors.mintSoft : SdColors.riderSoft,
            foreground: sent ? SdColors.primary : SdColors.rider,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.itemName, style: SdText.subtitle.copyWith(fontSize: 14.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(
                  '${sent ? 'To' : 'From'} ${d.otherParty} · ${shortWhen(d.createdAt)}',
                  style: SdText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SdBadge(d.status.label, background: bg, foreground: fg),
        ],
      ),
    );
  }
}

/// Delivery tab: everything sent and received, split in two.
class DeliveriesTab extends ConsumerStatefulWidget {
  const DeliveriesTab({super.key});

  @override
  ConsumerState<DeliveriesTab> createState() => _DeliveriesTabState();
}

class _DeliveriesTabState extends ConsumerState<DeliveriesTab> {
  DeliveryDirection _dir = DeliveryDirection.sent;

  @override
  Widget build(BuildContext context) {
    final list = (ref.watch(deliveriesProvider).valueOrNull ?? const <Delivery>[]).where((d) => d.direction == _dir).toList();
    return SdPage(
      title: 'Deliveries',
      trailing: IconButton(
        tooltip: 'Send a package',
        onPressed: () => context.push(Routes.sendItem),
        icon: const SdIcon(SdIcons.plus, color: SdColors.primary),
      ),
      children: [
        Row(
          children: [
            for (final d in DeliveryDirection.values) ...[
              SdChip(
                label: d == DeliveryDirection.sent ? 'Sent' : 'Received',
                selected: _dir == d,
                onTap: () => setState(() => _dir = d),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          SdEmptyState(
            icon: _dir == DeliveryDirection.sent ? SdIcons.send : SdIcons.box,
            title: _dir == DeliveryDirection.sent ? 'Nothing sent yet' : 'Nothing received yet',
            message: _dir == DeliveryDirection.sent
                ? 'Send a package and follow it here from pickup to handover.'
                : 'Share your GridCode. Packages heading to you show up here with their PIN.',
            action: _dir == DeliveryDirection.sent ? 'Send a package' : null,
            onAction: () => context.push(Routes.sendItem),
          )
        else
          for (final d in list) ...[DeliveryTile(delivery: d), const SizedBox(height: 10)],
      ],
    );
  }
}
