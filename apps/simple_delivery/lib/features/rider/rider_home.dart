import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';
import '../sender/sender_home.dart' show HomeHeader;
import 'rider_data.dart';

/// Rider tabs: Home, Delivery (jobs), Earnings, Settings.
class RiderShell extends StatelessWidget {
  const RiderShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: shell,
        bottomNavigationBar: SdBottomTabs(
          items: SdTabs.rider,
          index: shell.currentIndex,
          onSelect: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        ),
      );
}

class RiderHomeTab extends ConsumerWidget {
  const RiderHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final ready = user?.riderReady ?? false;
    final setup = ref.watch(riderSetupProvider).valueOrNull ?? const RiderSetup();
    final online = ref.watch(onlineProvider);
    final wallet = ref.watch(walletProvider).valueOrNull;
    final jobs = ref.watch(riderJobsProvider).valueOrNull ?? const <Delivery>[];

    return Scaffold(
      backgroundColor: SdColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const HomeHeader(riderMode: true),
            const SizedBox(height: 20),
            if (!ready)
              _SetupChecklist(setup: setup)
            else ...[
              _OnlineCard(online: online),
              const SizedBox(height: 12),
              SdHeroCard(
                onTap: () => StatefulNavigationShell.of(context).goBranch(2),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('TODAY’S EARNINGS', style: SdText.overline.copyWith(color: Colors.white70)),
                          const SizedBox(height: 6),
                          Text((wallet?.today ?? Kobo.zero).format(), style: SdText.display.copyWith(color: Colors.white)),
                          const SizedBox(height: 4),
                          Text('This week ${(wallet?.week ?? Kobo.zero).format(decimals: false)}', style: SdText.bodySmall.copyWith(color: Colors.white70)),
                        ],
                      ),
                    ),
                    const SdIcon(SdIcons.chevronRight, color: Colors.white),
                  ],
                ),
              ),
            ],
            const SdSectionLabel('Recent jobs'),
            if (jobs.isEmpty)
              SdEmptyState(
                icon: SdIcons.bike,
                title: 'No jobs yet',
                message: ready ? 'Go online and offers near you will pop up here.' : 'Finish setup to start taking jobs.',
              )
            else
              for (final j in jobs.take(3)) ...[JobTile(job: j), const SizedBox(height: 10)],
          ],
        ),
      ),
    );
  }
}

class _OnlineCard extends ConsumerWidget {
  const _OnlineCard({required this.online});
  final bool online;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SdDarkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: online ? const Color(0xFF3DDC97) : SdColors.textHint, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(online ? 'You’re online' : 'You’re offline', style: SdText.subtitle.copyWith(color: Colors.white))),
              SdToggle(
                value: online,
                semanticsLabel: 'Go online',
                onChanged: (v) => ref.read(onlineProvider.notifier).set(v),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            online ? 'Looking for jobs near you. Keep the app open.' : 'Go online to receive delivery offers.',
            style: SdText.caption.copyWith(color: Colors.white70),
          ),
          if (online) ...[
            const SizedBox(height: 14),
            SdButton(
              label: 'Find my next job',
              variant: SdButtonVariant.inverse,
              height: 46,
              onPressed: () => context.push(Routes.offer),
            ),
          ],
        ],
      ),
    );
  }
}

/// Four steps before a rider can go online.
class _SetupChecklist extends ConsumerWidget {
  const _SetupChecklist({required this.setup});
  final RiderSetup setup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final steps = [
      ('Verify your identity', 'BVN, driver’s licence and a selfie', SdIcons.id, setup.identity, Routes.setupIdentity),
      ('Add your vehicle', 'Type, model and plate number', SdIcons.bike, setup.vehicle, Routes.setupVehicle),
      ('Payout account', 'The bank account you’ll be paid into', SdIcons.bank, setup.payout, Routes.setupPayout),
      ('Allow permissions', 'Location, camera and notifications', SdIcons.shield, setup.permissions, Routes.setupPermissions),
    ];
    final next = steps.where((s) => !s.$4).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SdHeroCard(
          colors: const [SdColors.ink, SdColors.inkSoft],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Finish rider setup', style: SdText.headline.copyWith(color: Colors.white, fontSize: 19)),
              const SizedBox(height: 4),
              Text('${setup.doneCount} of 4 done. Then you can go online and earn.', style: SdText.bodySmall.copyWith(color: Colors.white70)),
              const SizedBox(height: 12),
              SdSegmentBar(count: 4, filled: setup.doneCount, color: SdColors.accent, trackColor: Colors.white24),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SdGroup(
          children: [
            for (final s in steps)
              SdListRow(
                icon: s.$3,
                title: s.$1,
                subtitle: s.$4 ? 'Done' : s.$2,
                trailing: s.$4 ? const SdIcon(SdIcons.check, color: SdColors.success, strokeWidth: 3) : null,
                onTap: s.$4 ? null : () => context.push(s.$5),
              ),
          ],
        ),
        if (next != null) ...[
          const SizedBox(height: 14),
          SdButton(label: 'Continue: ${next.$1}', variant: SdButtonVariant.dark, onPressed: () => context.push(next.$5)),
        ] else ...[
          const SizedBox(height: 14),
          SdButton(label: 'Finish setup', onPressed: () => context.push(Routes.setupReady)),
        ],
      ],
    );
  }
}

class JobTile extends StatelessWidget {
  const JobTile({super.key, required this.job});
  final Delivery job;

  @override
  Widget build(BuildContext context) => SdCard(
        padding: const EdgeInsets.all(14),
        onTap: () => context.push(Routes.riderTrip(job.id)),
        child: Row(
          children: [
            const SdIconTile(SdIcons.bike, background: SdColors.riderSoft, foreground: SdColors.rider),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${job.itemName} to ${job.toLabel}', style: SdText.subtitle.copyWith(fontSize: 14.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text('${job.otherParty} · ${shortWhen(job.createdAt)}', style: SdText.caption),
                ],
              ),
            ),
            Text('+${riderPayout(job.riderFare).format()}', style: SdText.subtitle.copyWith(color: SdColors.success, fontSize: 14)),
          ],
        ),
      );
}

class RiderJobsTab extends ConsumerWidget {
  const RiderJobsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(riderJobsProvider).valueOrNull ?? const <Delivery>[];
    return SdPage(
      title: 'My jobs',
      children: [
        if (jobs.isEmpty)
          const SdEmptyState(icon: SdIcons.bike, title: 'No jobs yet', message: 'Jobs you complete show up here with your payout and rating.')
        else
          for (final j in jobs) ...[JobTile(job: j), const SizedBox(height: 10)],
      ],
    );
  }
}

class RiderTripScreen extends ConsumerWidget {
  const RiderTripScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final j = (ref.watch(riderJobsProvider).valueOrNull ?? const <Delivery>[]).where((d) => d.id == id).firstOrNull;
    return SdPage(
      title: 'Trip summary',
      onBack: () => backOr(context, Routes.riderJobs),
      children: [
        if (j == null)
          const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: SdColors.primary)))
        else ...[
          SdDarkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('YOU EARNED', style: SdText.overline.copyWith(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(riderPayout(j.riderFare).format(), style: SdText.display.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text('${j.itemName} · ${shortWhen(j.createdAt)}', style: SdText.caption.copyWith(color: Colors.white70)),
              ],
            ),
          ),
          const SdSectionLabel('Details'),
          SdCard(
            child: Column(
              children: [
                SdKeyValue('Pickup', j.fromLabel),
                SdKeyValue('Drop off', j.toLabel),
                SdKeyValue('Sender', j.otherParty),
                SdKeyValue('Job ID', j.id),
              ],
            ),
          ),
          const SdSectionLabel('Payout'),
          SdCard(
            child: Column(
              children: [
                SdKeyValue('Fare', j.riderFare.format()),
                SdKeyValue('Commission (3.5%)', '-${j.riderFare.percentBp(FareRules.riderCommissionBp).format()}'),
                const Divider(height: 18, color: SdColors.border),
                SdKeyValue('Paid to wallet', riderPayout(j.riderFare).format(), bold: true, valueColor: SdColors.success),
              ],
            ),
          ),
          if (j.rating != null) ...[
            const SdSectionLabel('Sender’s rating'),
            Row(children: [for (var i = 1; i <= 5; i++) Icon(i <= j.rating! ? Icons.star_rounded : Icons.star_outline_rounded, color: SdColors.accent, size: 28)]),
          ],
        ],
      ],
    );
  }
}
