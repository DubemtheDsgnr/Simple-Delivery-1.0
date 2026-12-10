import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';
import 'sender_data.dart';
import 'sender_home.dart';

/// Activity: totals and the full history, Sent and Received.
class ActivityTab extends ConsumerStatefulWidget {
  const ActivityTab({super.key});

  @override
  ConsumerState<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends ConsumerState<ActivityTab> {
  DeliveryDirection _dir = DeliveryDirection.sent;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(deliveriesProvider).valueOrNull ?? const <Delivery>[];
    final sent = all.where((d) => d.direction == DeliveryDirection.sent).toList();
    final spent = sent.where((d) => d.status == DeliveryStatus.delivered).fold(Kobo.zero, (a, d) => a + d.total);
    final list = all.where((d) => d.direction == _dir).toList();
    return SdPage(
      title: 'Activity',
      children: [
        Row(
          children: [
            Expanded(child: SdStatCard(icon: SdIcons.send, value: '${sent.length}', label: 'Sent')),
            const SizedBox(width: 10),
            Expanded(child: SdStatCard(icon: SdIcons.box, value: '${all.length - sent.length}', label: 'Received')),
            const SizedBox(width: 10),
            Expanded(child: SdStatCard(icon: SdIcons.wallet, value: spent.format(decimals: false), label: 'Spent')),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            SdChip(label: 'Sent', selected: _dir == DeliveryDirection.sent, onTap: () => setState(() => _dir = DeliveryDirection.sent)),
            const SizedBox(width: 8),
            SdChip(label: 'Received', selected: _dir == DeliveryDirection.received, onTap: () => setState(() => _dir = DeliveryDirection.received)),
          ],
        ),
        const SizedBox(height: 14),
        if (list.isEmpty)
          const SdEmptyState(icon: SdIcons.clock, title: 'No activity yet', message: 'Finished deliveries, receipts and ratings show up here.')
        else
          for (final d in list) ...[DeliveryTile(delivery: d), const SizedBox(height: 10)],
      ],
    );
  }
}

/// Trip summary: route, rider, what was paid, rating and "Report an issue".
class TripSummaryScreen extends ConsumerStatefulWidget {
  const TripSummaryScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<TripSummaryScreen> createState() => _TripSummaryScreenState();
}

class _TripSummaryScreenState extends ConsumerState<TripSummaryScreen> {
  int? _stars;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(deliveryByIdProvider(widget.id));
    if (d == null) {
      return SdPage(
        title: 'Trip summary',
        onBack: () => backOr(context, Routes.activity),
        children: const [Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: SdColors.primary)))],
      );
    }
    final stars = _stars ?? d.rating ?? 0;
    final sent = d.direction == DeliveryDirection.sent;
    return SdPage(
      title: 'Trip summary',
      onBack: () => backOr(context, Routes.activity),
      actions: [
        SdButton(label: 'Report an issue', variant: SdButtonVariant.outline, onPressed: () => context.push(Routes.report(d.id))),
      ],
      children: [
        SdHeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.status.label.toUpperCase(), style: SdText.overline.copyWith(color: Colors.white70)),
              const SizedBox(height: 6),
              Text(d.itemName, style: SdText.title.copyWith(color: Colors.white)),
              const SizedBox(height: 4),
              Text('${sent ? 'To' : 'From'} ${d.otherParty} · ${shortWhen(d.createdAt)}', style: SdText.bodySmall.copyWith(color: Colors.white70)),
            ],
          ),
        ),
        const SdSectionLabel('Route'),
        SdCard(
          child: Column(
            children: [
              SdKeyValue('Pickup', d.fromLabel),
              SdKeyValue('Drop off', d.toLabel),
              if (d.riderName != null) SdKeyValue('Rider', d.riderName!),
              SdKeyValue('Delivery ID', d.id),
            ],
          ),
        ),
        if (sent && d.total.value > 0) ...[
          const SdSectionLabel('Payment'),
          SdCard(
            child: Column(
              children: [
                SdKeyValue('Rider fare', d.riderFare.format()),
                SdKeyValue('Fees and VAT', (d.total - d.riderFare).format()),
                const Divider(height: 18, color: SdColors.border),
                SdKeyValue(d.status == DeliveryStatus.refunded ? 'Refunded' : 'Total paid', d.total.format(), bold: true),
              ],
            ),
          ),
        ],
        if (d.status == DeliveryStatus.delivered && d.riderName != null) ...[
          const SdSectionLabel('Rate your rider'),
          SdCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: '$i star${i == 1 ? '' : 's'}',
                    onPressed: () async {
                      setState(() => _stars = i);
                      await ref.read(deliveryApiProvider).rate(d.id, i);
                      if (context.mounted) SdToast.show(context, 'Thanks for rating ${d.riderName}');
                    },
                    icon: Icon(i <= stars ? Icons.star_rounded : Icons.star_outline_rounded, size: 34, color: SdColors.accent),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  static const _reasons = ['Item damaged', 'Item missing', 'Late delivery', 'Rider behaviour', 'Wrong address', 'Something else'];
  final _details = TextEditingController();
  String? _reason;
  bool _busy = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SdPage(
      title: 'Report an issue',
      onBack: () => backOr(context, Routes.activity),
      actions: [
        SdButton(
          label: 'Send report',
          loading: _busy,
          enabled: _reason != null,
          onDisabledPressed: () => SdToast.show(context, 'Pick what went wrong'),
          onPressed: () async {
            setState(() => _busy = true);
            await ref.read(deliveryApiProvider).reportIssue(widget.id, _reason!, _details.text);
            if (!context.mounted) return;
            SdToast.show(context, 'Report sent. Support will reply within 24 hours.');
            backOr(context, Routes.activity);
          },
        ),
      ],
      children: [
        const SdTitleBlock(title: 'What went wrong?', subtitle: 'Tell us and our support team will look into it.'),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final r in _reasons) SdChip(label: r, selected: _reason == r, onTap: () => setState(() => _reason = r))],
        ),
        const SizedBox(height: 16),
        SdTextField(label: 'Details', controller: _details, hint: 'Optional: anything that helps us', textCapitalization: TextCapitalization.sentences),
      ],
    );
  }
}
