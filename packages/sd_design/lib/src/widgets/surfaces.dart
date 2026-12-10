import 'package:flutter/material.dart';

import '../icons.dart';
import '../tokens.dart';
import '../typography.dart';

/// White card, 1px hairline, 14px corners.
class SdCard extends StatelessWidget {
  const SdCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = SdColors.card,
    this.borderColor = SdColors.border,
    this.radius = SdRadii.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: borderColor == null ? BorderSide.none : BorderSide(color: borderColor!),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// Small rounded tag, e.g. "Verified · ±4 m" or "In transit".
class SdBadge extends StatelessWidget {
  const SdBadge(this.text, {super.key, this.background = SdColors.mintSoft, this.foreground = SdColors.primaryDeep});

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(text, style: SdText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: foreground)),
      ),
    );
  }
}

/// Rounded square holding an icon, used in rows and permission lists.
class SdIconTile extends StatelessWidget {
  const SdIconTile(this.icon, {super.key, this.size = 40, this.background = SdColors.mintSoft, this.foreground = SdColors.primary});

  final String icon;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(10)),
      alignment: Alignment.center,
      child: SdIcon(icon, size: size * 0.45, color: foreground),
    );
  }
}

/// 44px round back button with a hairline border.
class SdBackButton extends StatelessWidget {
  const SdBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
      child: Material(
        color: SdColors.card,
        shape: const CircleBorder(side: BorderSide(color: SdColors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: const SizedBox.square(
            dimension: SdSizes.touchTarget,
            child: Center(child: SdIcon(SdIcons.back, size: 18, strokeWidth: 2.4, color: SdColors.ink)),
          ),
        ),
      ),
    );
  }
}

/// Dashed outline, as on "Upload photo" and the demo fill buttons.
class SdDashedBorder extends StatelessWidget {
  const SdDashedBorder({super.key, required this.child, this.color = SdColors.dashed, this.radius = SdRadii.card});

  final Widget child;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _DashPainter(color, radius), child: child);
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.radius);
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius((Offset.zero & size).deflate(0.5), Radius.circular(radius));
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color || old.radius != radius;
}

/// Development helper that fills a form with demo data. Only shown when
/// [visible] is true; pass `kDebugMode` so it never ships to users.
class SdDevFillButton extends StatelessWidget {
  const SdDevFillButton({super.key, required this.label, required this.onPressed, required this.visible});

  final String label;
  final VoidCallback onPressed;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SdDashedBorder(
        child: SizedBox(
          height: 40,
          width: double.infinity,
          child: TextButton(
            onPressed: onPressed,
            child: Text(label, style: SdText.label.copyWith(color: SdColors.primaryDeep)),
          ),
        ),
      ),
    );
  }
}
