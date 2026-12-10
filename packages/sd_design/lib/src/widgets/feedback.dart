import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../tokens.dart';
import '../typography.dart';

/// Ink toast with an accent dot, 2.6 seconds, as in the designs.
/// Call `SdToast.show(context, 'Photo added')`.
abstract final class SdToast {
  static OverlayEntry? _current;
  static Timer? _timer;

  static void show(BuildContext context, String message, {double bottom = 32}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _timer?.cancel();
    _current?.remove();

    final entry = OverlayEntry(
      builder: (ctx) => Positioned(
        left: 20,
        right: 20,
        bottom: bottom + MediaQuery.of(ctx).padding.bottom,
        child: _ToastBody(message: message),
      ),
    );
    _current = entry;
    overlay.insert(entry);
    _timer = Timer(const Duration(milliseconds: 2600), () {
      if (_current == entry) {
        entry.remove();
        _current = null;
      }
    });
    SemanticsService.sendAnnouncement(View.of(context), message, Directionality.of(context));
  }
}

class _ToastBody extends StatelessWidget {
  const _ToastBody({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      ),
      child: Material(
        color: SdColors.ink,
        borderRadius: BorderRadius.circular(SdRadii.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const SizedBox.square(
                dimension: 8,
                child: DecoratedBox(decoration: BoxDecoration(color: SdColors.accent, shape: BoxShape.circle)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(message, style: SdText.bodySmall.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Concentric rings with a pulsing outline, used on capture and success.
class SdPulse extends StatefulWidget {
  const SdPulse({super.key, required this.child, this.size = 140, this.active = true, this.color = SdColors.primary});

  final Widget child;
  final double size;
  final bool active;
  final Color color;

  @override
  State<SdPulse> createState() => _SdPulseState();
}

class _SdPulseState extends State<SdPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  bool _reduceMotion = false;

  /// Runs only when active and the user hasn't asked for reduced motion.
  void _sync() {
    final run = widget.active && !_reduceMotion;
    if (run && !_c.isAnimating) _c.repeat();
    if (!run && _c.isAnimating) _c.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    _sync();
  }

  @override
  void didUpdateWidget(SdPulse old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.active && !_reduceMotion)
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value;
                return Transform.scale(
                  scale: 0.7 + 0.8 * t,
                  child: Opacity(
                    opacity: 0.9 * (1 - t),
                    child: Container(
                      width: widget.size,
                      height: widget.size,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: widget.color, width: 2)),
                    ),
                  ),
                );
              },
            ),
          widget.child,
        ],
      ),
    );
  }
}
