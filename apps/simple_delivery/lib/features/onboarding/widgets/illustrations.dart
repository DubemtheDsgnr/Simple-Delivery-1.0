import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sd_design/sd_design.dart';

/// Loops [builder] with a 0 to 1 value. Holds still at 0.35 when the
/// device asks for reduced motion.
class LoopingArt extends StatefulWidget {
  const LoopingArt({super.key, required this.builder, this.period = const Duration(milliseconds: 3200)});
  final Widget Function(BuildContext context, double t) builder;
  final Duration period;

  @override
  State<LoopingArt> createState() => _LoopingArtState();
}

class _LoopingArtState extends State<LoopingArt> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c
        ..stop()
        ..value = 0.35;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: _c, builder: (c, _) => widget.builder(c, _c.value));
}

/// The six onboarding scenes, drawn in code so they stay sharp and light.
enum SlideScene { gridcode, send, quotes, track, pin, earn }

class SlideArt extends StatelessWidget {
  const SlideArt({super.key, required this.scene});
  final SlideScene scene;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1.05,
        child: Container(
          decoration: BoxDecoration(color: SdColors.mintSoft, borderRadius: BorderRadius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: LoopingArt(
            builder: (context, t) => CustomPaint(painter: _ScenePainter(scene, t)),
          ),
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene, this.t);
  final SlideScene scene;
  final double t;

  static const green = SdColors.primary;
  static const deep = SdColors.primaryDeep;
  static const ink = SdColors.ink;
  static const amber = SdColors.accent;

  Paint fill(Color c) => Paint()..color = c;
  Paint stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  double wave(double phase) => (math.sin((t + phase) * math.pi * 2) + 1) / 2;

  @override
  void paint(Canvas canvas, Size size) {
    // Work in a 300 x 286 box, scaled to fit.
    final s = math.min(size.width / 300, size.height / 286);
    canvas
      ..save()
      ..translate((size.width - 300 * s) / 2, (size.height - 286 * s) / 2)
      ..scale(s);
    _grid(canvas);
    switch (scene) {
      case SlideScene.gridcode:
        _gridcode(canvas);
      case SlideScene.send:
        _send(canvas);
      case SlideScene.quotes:
        _quotes(canvas);
      case SlideScene.track:
        _track(canvas);
      case SlideScene.pin:
        _pin(canvas);
      case SlideScene.earn:
        _earn(canvas);
    }
    canvas.restore();
  }

  void _grid(Canvas c) {
    final p = stroke(const Color(0xFFCFE6DD), 1);
    for (var x = 0.0; x <= 300; x += 30) {
      c.drawLine(Offset(x, 0), Offset(x, 286), p);
    }
    for (var y = 0.0; y <= 286; y += 30) {
      c.drawLine(Offset(0, y), Offset(300, y), p);
    }
  }

  void _pinShape(Canvas c, Offset at, double r, Color color) {
    final path = Path()
      ..addOval(Rect.fromCircle(center: at, radius: r))
      ..moveTo(at.dx - r * 0.7, at.dy + r * 0.7)
      ..lineTo(at.dx, at.dy + r * 2)
      ..lineTo(at.dx + r * 0.7, at.dy + r * 0.7)
      ..close();
    c.drawPath(path, fill(color));
    c.drawCircle(at, r * 0.42, fill(Colors.white));
  }

  void _label(Canvas c, String text, Offset center, {double size = 18, Color color = Colors.white, FontWeight weight = FontWeight.w700, double spacing = 2}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontFamily: kSdFontFamily, fontSize: size, color: color, fontWeight: weight, letterSpacing: spacing)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _gridcode(Canvas c) {
    // Pulse rings around the pin, then the code card.
    for (var i = 0; i < 3; i++) {
      final k = (t + i / 3) % 1;
      c.drawCircle(const Offset(150, 118), 20 + k * 70, stroke(green.withValues(alpha: (1 - k) * 0.5), 2));
    }
    final bob = wave(0) * 6;
    _pinShape(c, Offset(150, 96 - bob), 24, green);
    final card = RRect.fromRectAndRadius(const Rect.fromLTWH(70, 190, 160, 52), const Radius.circular(14));
    c.drawRRect(card, fill(ink));
    final shown = (t * 16).floor().clamp(0, 9);
    _label(c, 'NSKQ-4B7D'.substring(0, shown), const Offset(150, 216), size: 20, spacing: 3);
  }

  void _send(Canvas c) {
    // Box slides into the phone, phone shows a tick.
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(170, 60, 86, 166), const Radius.circular(16)), fill(ink));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(178, 74, 70, 138), const Radius.circular(10)), fill(Colors.white));
    final k = Curves.easeInOut.transform((t * 1.4).clamp(0, 1));
    final x = 30 + k * 150;
    final box = Rect.fromLTWH(x, 128, 56, 46);
    c.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(8)), fill(amber));
    c.drawLine(Offset(x + 28, 128), Offset(x + 28, 174), stroke(const Color(0xFFD99A12), 4));
    if (t > 0.72) {
      final a = ((t - 0.72) / 0.28).clamp(0.0, 1.0);
      c.drawCircle(const Offset(213, 110), 18 * a, fill(green));
      c.drawPath(Path()..moveTo(205, 110)..lineTo(211, 116)..lineTo(222, 104), stroke(Colors.white, 3.5));
    }
    for (var i = 0; i < 3; i++) {
      c.drawLine(Offset(x - 14 - i * 12, 140 + i * 9), Offset(x - 30 - i * 12, 140 + i * 9), stroke(green.withValues(alpha: 0.5), 3));
    }
  }

  void _quotes(Canvas c) {
    // Three rider quote cards rise one after another.
    const prices = ['₦2,450', '₦2,300', '₦2,600'];
    for (var i = 0; i < 3; i++) {
      final k = Curves.easeOut.transform(((t * 1.6) - i * 0.22).clamp(0, 1));
      final y = 44 + i * 70 + (1 - k) * 30;
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(46, y, 208, 56), const Radius.circular(14));
      c.drawRRect(r, fill(Colors.white.withValues(alpha: k)));
      c.drawRRect(r, stroke(i == 1 ? green : const Color(0xFFD5DEDA), i == 1 ? 2.5 : 1.2));
      c.drawCircle(Offset(76, y + 28), 14, fill(i == 1 ? green : const Color(0xFFCFE6DD)));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(98, y + 18, 70, 8), const Radius.circular(4)), fill(const Color(0xFFDCE3E0)));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(98, y + 32, 44, 7), const Radius.circular(4)), fill(const Color(0xFFE8EEEB)));
      _label(c, prices[i], Offset(214, y + 28), size: 14, color: ink, spacing: 0);
    }
  }

  void _track(Canvas c) {
    final route = Path()
      ..moveTo(50, 236)
      ..cubicTo(70, 150, 140, 210, 160, 140)
      ..cubicTo(178, 80, 230, 110, 246, 58);
    c.drawPath(route, stroke(const Color(0xFFB8D3CA), 8));
    final m = route.computeMetrics().first;
    final k = Curves.easeInOut.transform(t);
    c.drawPath(m.extractPath(0, m.length * k), stroke(green, 8));
    final pos = m.getTangentForOffset(m.length * k)!.position;
    c.drawCircle(const Offset(50, 236), 9, fill(deep));
    _pinShape(c, const Offset(246, 40), 16, SdColors.pinOrange);
    c.drawCircle(pos, 16, fill(ink));
    c.drawCircle(pos, 6, fill(amber));
  }

  void _pin(Canvas c) {
    // Phone with a four digit PIN filling in, then a padlock opens.
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(60, 40, 180, 206), const Radius.circular(22)), fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(60, 40, 180, 206), const Radius.circular(22)), stroke(const Color(0xFFD5DEDA), 1.5));
    const digits = '4827';
    final shown = (t * 6).floor().clamp(0, 4);
    for (var i = 0; i < 4; i++) {
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(82 + i * 36.0, 150, 30, 40), const Radius.circular(8));
      c.drawRRect(r, i < shown ? fill(green) : stroke(const Color(0xFFD5DEDA), 1.5));
      if (i < shown) _label(c, digits[i], Offset(97 + i * 36.0, 170), size: 17, spacing: 0);
    }
    final open = t > 0.75 ? ((t - 0.75) / 0.25).clamp(0.0, 1.0) : 0.0;
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(126, 92, 48, 38), const Radius.circular(8)), fill(open > 0 ? green : ink));
    final shackle = Path()
      ..moveTo(136, 92)
      ..lineTo(136, 80 - open * 8)
      ..arcToPoint(Offset(164, 80 - open * 8), radius: const Radius.circular(14))
      ..lineTo(164, 92 - open * 10);
    c.drawPath(shackle, stroke(open > 0 ? green : ink, 6));
  }

  void _earn(Canvas c) {
    // Rider bike rolls along, coins pop up.
    final x = 40 + Curves.easeInOut.transform(t) * 120;
    c.drawLine(const Offset(20, 222), const Offset(280, 222), stroke(const Color(0xFFB8D3CA), 4));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 10, 150, 36, 28), const Radius.circular(6)), fill(amber));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, 174, 96, 30), const Radius.circular(12)), fill(ink));
    for (final dx in [18.0, 80.0]) {
      c.drawCircle(Offset(x + dx, 208), 13, fill(ink));
      c.drawCircle(Offset(x + dx, 208), 13, stroke(Colors.white, 3));
    }
    for (var i = 0; i < 3; i++) {
      final k = (t * 1.5 + i * 0.3) % 1;
      final cx = 190.0 + i * 28;
      final cy = 140 - k * 70;
      c.drawCircle(Offset(cx, cy), 13, fill(amber.withValues(alpha: 1 - k)));
      _label(c, '₦', Offset(cx, cy), size: 13, color: ink.withValues(alpha: 1 - k), spacing: 0);
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.t != t || old.scene != scene;
}

/// The "Create an Account" hero: a rider rolls along a dashed route from
/// a parcel to a GridCode pin while a tick pops on the phone.
class AccountTypeArt extends StatelessWidget {
  const AccountTypeArt({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: 210,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [SdColors.primary, SdColors.primaryDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(SdRadii.cardLarge),
        ),
        clipBehavior: Clip.antiAlias,
        child: LoopingArt(
          period: const Duration(milliseconds: 4200),
          builder: (context, t) => FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(width: 350, height: 210, child: CustomPaint(painter: _AccountArtPainter(t))),
          ),
        ),
      ),
    );
  }
}

class _AccountArtPainter extends CustomPainter {
  _AccountArtPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // Faint chevrons.
    final chev = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = 20.0 + i * 60;
      canvas.drawPath(Path()..moveTo(270, y)..lineTo(320, y + 25)..lineTo(270, y + 50), chev);
    }

    final white = Paint()..color = Colors.white;
    final green = Paint()..color = SdColors.primary;
    final ink = Paint()..color = SdColors.ink;
    final amber = Paint()..color = SdColors.accent;

    final route = Path()
      ..moveTo(40, 170)
      ..cubicTo(110, 170, 120, 100, 175, 104)
      ..cubicTo(230, 108, 240, 70, 292, 70);
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final m = route.computeMetrics().first;
    final offset = t * 14;
    for (var d = -offset; d < m.length; d += 14) {
      if (d + 5 > 0) canvas.drawPath(m.extractPath(math.max(0, d), d + 5), dash);
    }

    // Parcel at the start.
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 150, 36, 30), const Radius.circular(6)), amber);

    // Pin at the end, bobbing.
    final bob = math.sin(t * math.pi * 2) * 4;
    canvas.drawCircle(Offset(292, 54 + bob), 17, white);
    canvas.drawPath(Path()..moveTo(280, 62 + bob)..lineTo(304, 62 + bob)..lineTo(292, 82 + bob)..close(), white);
    canvas.drawCircle(Offset(292, 54 + bob), 7, green);

    // Phone with checklist; the tick pops each loop.
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(150, 20, 52, 100), const Radius.circular(10)), white);
    for (var i = 0; i < 3; i++) {
      final on = t > 0.15 + i * 0.15;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(159, 34.0 + i * 16, 34, 8), const Radius.circular(3)), on ? green : (Paint()..color = const Color(0xFFDCE3E0)));
    }
    final pop = t > 0.6 ? Curves.elasticOut.transform(((t - 0.6) / 0.4).clamp(0.0, 1.0)) : 0.0;
    if (pop > 0) {
      canvas.drawCircle(const Offset(176, 96), 13 * pop, amber);
      canvas.drawPath(
        Path()..moveTo(170, 96)..lineTo(175, 101)..lineTo(183, 91),
        Paint()
          ..color = SdColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }

    // Rider on a bike riding the route.
    final pos = m.getTangentForOffset(m.length * Curves.easeInOut.transform(t))!;
    canvas.save();
    canvas.translate(pos.position.dx, pos.position.dy);
    canvas.rotate(-pos.angle * 0.4);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-18, -30, 18, 14), const Radius.circular(4)), amber);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-24, -18, 46, 18), const Radius.circular(7)), ink);
    final rim = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (final x in [-14.0, 14.0]) {
      canvas.drawCircle(Offset(x, 2), 7, ink);
      canvas.drawCircle(Offset(x, 2), 7, rim);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AccountArtPainter old) => old.t != t;
}
