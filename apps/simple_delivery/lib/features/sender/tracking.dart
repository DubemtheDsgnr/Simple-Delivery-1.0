import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_core/sd_core.dart';
import 'package:sd_design/sd_design.dart';

import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/ui.dart';
import 'sender_data.dart';

/// Live status for one delivery.
final trackProvider = StreamProvider.autoDispose.family<Delivery, String>((ref, id) {
  return ref.watch(deliveryApiProvider).watch(id);
});

const _steps = ['Booked', 'Picked up', 'In transit', 'Delivered'];

/// Live tracking. Senders see where the rider is; receivers also see the
/// 4 digit PIN to give the rider at the door.
class TrackScreen extends ConsumerWidget {
  const TrackScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trackProvider(id));
    return SdPage(
      title: 'Track delivery',
      onBack: () => backOr(context, Routes.home),
      children: [
        async.when(
          loading: () => const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: SdColors.primary))),
          error: (e, _) => SdEmptyState(icon: SdIcons.alert, title: 'Couldn’t load this delivery', message: e is ApiException ? e.message : 'Try again.'),
          data: (d) => _TrackBody(d: d),
        ),
      ],
    );
  }
}

class _TrackBody extends ConsumerWidget {
  const _TrackBody({required this.d});
  final Delivery d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final receiving = d.direction == DeliveryDirection.received;
    final delivered = d.status == DeliveryStatus.delivered;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MiniMap(progress: switch (d.status) {
          DeliveryStatus.findingRider || DeliveryStatus.riderAssigned => 0.1,
          DeliveryStatus.pickedUp => 0.3,
          DeliveryStatus.inTransit => 0.55,
          DeliveryStatus.nearby => 0.8,
          DeliveryStatus.arriving => 0.95,
          _ => 1.0,
        }),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: Text(d.status.label, style: SdText.headline)),
            SdBadge(d.id),
          ],
        ),
        const SizedBox(height: 4),
        Text('${d.itemName} · ${receiving ? 'from' : 'to'} ${d.otherParty}', style: SdText.bodySmall),
        if (d.status == DeliveryStatus.nearby || d.status == DeliveryStatus.arriving) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: SdColors.warnSoft, borderRadius: BorderRadius.circular(SdRadii.card)),
            child: Row(
              children: [
                const SdIcon(SdIcons.bell, size: 18, color: SdColors.warnText),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    receiving ? 'Your rider is close. Have your PIN ready.' : 'The rider is close to ${d.otherParty}.',
                    style: SdText.label.copyWith(color: SdColors.warnText),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (receiving || delivered) ...[
          const SizedBox(height: 14),
          SdDarkCard(
            child: Column(
              children: [
                Text(delivered ? 'HANDOVER CONFIRMED' : 'YOUR HANDOVER PIN', style: SdText.overline.copyWith(color: const Color(0xFF8FD3C1))),
                const SizedBox(height: 8),
                Text(delivered ? '✓' : d.pin, style: SdText.code.copyWith(color: Colors.white, fontSize: 32, letterSpacing: 10)),
                const SizedBox(height: 6),
                Text(
                  delivered ? 'The rider entered the right PIN.' : 'Only give this to the rider once you have the package.',
                  style: SdText.caption.copyWith(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
        const SdSectionLabel('Progress'),
        SdCard(child: SdTracker(steps: _steps, current: d.status.step)),
        if (d.riderName != null) ...[
          const SdSectionLabel('Rider'),
          SdCard(
            child: Row(
              children: [
                SdAvatar(initials: d.riderName!.split(' ').map((p) => p[0]).take(2).join(), background: SdColors.ink, foreground: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.riderName!, style: SdText.subtitle),
                      if (d.riderVehicle != null) Text(d.riderVehicle!, style: SdText.caption),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Call rider',
                  onPressed: () => SdToast.show(context, 'Calling ${d.riderName}…'),
                  icon: const SdIcon(SdIcons.phone, color: SdColors.primary),
                ),
                IconButton(
                  tooltip: 'Message rider',
                  onPressed: () => SdToast.show(context, 'Chat opens here'),
                  icon: const SdIcon(SdIcons.chat, color: SdColors.primary),
                ),
              ],
            ),
          ),
        ],
        const SdSectionLabel('Route'),
        SdCard(
          child: Column(
            children: [
              _Stop(icon: SdIcons.box, label: 'Pickup', value: d.fromLabel),
              const SizedBox(height: 10),
              _Stop(icon: SdIcons.pin, label: 'Drop off', value: d.toLabel),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (delivered)
          SdButton(label: 'See trip summary', onPressed: () => context.pushReplacement(Routes.trip(d.id)))
        else if (kDebugMode && d.status == DeliveryStatus.arriving)
          SdDevFillButton(
            label: 'Demo: rider enters the right PIN',
            visible: true,
            onPressed: () {
              final api = ref.read(deliveryApiProvider);
              if (api is MockDeliveryApi) api.markDelivered(d.id);
              ref.invalidate(trackProvider(d.id));
              ref.invalidate(deliveriesProvider);
            },
          ),
      ],
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.icon, required this.label, required this.value});
  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SdIconTile(icon, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: SdText.caption),
                Text(value, style: SdText.subtitle.copyWith(fontSize: 14)),
              ],
            ),
          ),
        ],
      );
}

/// A small drawn map: streets, the route and the rider's position on it.
class _MiniMap extends StatelessWidget {
  const _MiniMap({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          height: 180,
          decoration: BoxDecoration(color: SdColors.panelGreen, borderRadius: BorderRadius.circular(SdRadii.cardLarge)),
          clipBehavior: Clip.antiAlias,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeInOut,
            builder: (context, p, _) => CustomPaint(painter: _MapPainter(p), size: Size.infinite),
          ),
        ),
      );
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.p);
  final double p;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final street = Paint()
      ..color = Colors.white
      ..strokeWidth = 10;
    for (var x = 30.0; x < w; x += 70) {
      canvas.drawLine(Offset(x, 0), Offset(x - 20, h), street);
    }
    for (var y = 30.0; y < h; y += 55) {
      canvas.drawLine(Offset(0, y), Offset(w, y + 10), street);
    }
    final route = Path()
      ..moveTo(w * 0.12, h * 0.8)
      ..cubicTo(w * 0.3, h * 0.2, w * 0.6, h * 0.95, w * 0.86, h * 0.22);
    final base = Paint()
      ..color = SdColors.panelBlock
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(route, base);
    final m = route.computeMetrics().first;
    canvas.drawPath(m.extractPath(0, m.length * p), base..color = SdColors.primary);
    canvas.drawCircle(Offset(w * 0.12, h * 0.8), 8, Paint()..color = SdColors.primaryDeep);
    final end = Offset(w * 0.86, h * 0.22);
    canvas.drawCircle(end, 11, Paint()..color = SdColors.pinOrange);
    canvas.drawCircle(end, 4, Paint()..color = Colors.white);
    final pos = m.getTangentForOffset(m.length * math.min(1, p))!.position;
    canvas.drawCircle(pos, 14, Paint()..color = SdColors.ink);
    canvas.drawCircle(pos, 5, Paint()..color = SdColors.accent);
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.p != p;
}
