import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../icons.dart';
import '../tokens.dart';
import '../typography.dart';
import 'button.dart';

/// Inner app screen: back button, centred title, scrollable body and an
/// optional pinned bottom action area.
class SdPage extends StatelessWidget {
  const SdPage({
    super.key,
    required this.title,
    required this.children,
    this.onBack,
    this.actions = const [],
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 20),
    this.background = SdColors.background,
  });

  final String title;
  final List<Widget> children;

  /// Null hides the back button (for tab roots).
  final VoidCallback? onBack;
  final List<Widget> actions;
  final Widget? trailing;
  final EdgeInsets padding;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child: onBack == null
                          ? null
                          : IconButton(
                              tooltip: 'Back',
                              onPressed: onBack,
                              icon: const SdIcon(SdIcons.back, size: 22, color: SdColors.ink),
                            ),
                    ),
                    Expanded(child: Text(title, textAlign: TextAlign.center, style: SdText.headline)),
                    SizedBox(width: 48, child: trailing),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(padding: padding, children: children),
            ),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(mainAxisSize: MainAxisSize.min, children: _spaced(actions)),
              ),
          ],
        ),
      ),
    );
  }

  static List<Widget> _spaced(List<Widget> w) => [
        for (var i = 0; i < w.length; i++) ...[if (i > 0) const SizedBox(height: 10), w[i]],
      ];
}

/// Muted overline above a group of rows.
class SdSectionLabel extends StatelessWidget {
  const SdSectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Row(
          children: [
            Expanded(child: Text(text.toUpperCase(), style: SdText.overline)),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

/// Green hero card: deep green gradient with faint chevrons, used for the
/// "Send a package" call to action and the rider earnings summary.
class SdHeroCard extends StatelessWidget {
  const SdHeroCard({super.key, required this.child, this.onTap, this.colors = const [SdColors.primary, SdColors.primaryDeep]});

  final Widget child;
  final VoidCallback? onTap;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Material(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SdRadii.cardLarge)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
          ),
          child: Stack(
            children: [
              const Positioned(right: -12, top: -8, bottom: -8, child: SdChevrons(opacity: 0.10, size: 120)),
              Padding(
                padding: const EdgeInsets.all(18),
                child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ink card for money and the active job: white text on near black.
class SdDarkCard extends StatelessWidget {
  const SdDarkCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
        color: SdColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SdRadii.cardLarge)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: padding,
            child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child),
          ),
        ),
      );
}

/// Stacked chevrons, the brand mark's motif.
class SdChevrons extends StatelessWidget {
  const SdChevrons({super.key, this.opacity = 0.12, this.size = 140, this.color = Colors.white});
  final double opacity;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(size: Size(size, size * 1.4), painter: _ChevronPainter(color.withValues(alpha: opacity))),
      );
}

class _ChevronPainter extends CustomPainter {
  _ChevronPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 3; i++) {
      final y = h * (0.18 + i * 0.28);
      final path = Path()
        ..moveTo(w * 0.2, y)
        ..lineTo(w * 0.62, y + h * 0.12)
        ..lineTo(w * 0.2, y + h * 0.24);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_ChevronPainter old) => old.color != color;
}

/// Small figure tile: an icon on solid green, a value and a caption.
class SdStatCard extends StatelessWidget {
  const SdStatCard({super.key, required this.icon, required this.value, required this.label});
  final String icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SdColors.card,
          borderRadius: BorderRadius.circular(SdRadii.card),
          border: Border.all(color: SdColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: SdColors.primary, borderRadius: BorderRadius.circular(9)),
              alignment: Alignment.center,
              child: SdIcon(icon, size: 17, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(value, style: SdText.headline.copyWith(fontSize: 19)),
            const SizedBox(height: 2),
            Text(label, style: SdText.caption),
          ],
        ),
      );
}

/// Friendly empty state for new accounts.
class SdEmptyState extends StatelessWidget {
  const SdEmptyState({super.key, required this.icon, required this.title, required this.message, this.action, this.onAction});
  final String icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
        decoration: BoxDecoration(
          color: SdColors.card,
          borderRadius: BorderRadius.circular(SdRadii.cardLarge),
          border: Border.all(color: SdColors.border),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: SdColors.mintSoft, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: SdIcon(icon, size: 26, color: SdColors.primary),
            ),
            const SizedBox(height: 14),
            Text(title, style: SdText.subtitle, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(message, style: SdText.bodySmall, textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: 16),
              SdButton(label: action!, onPressed: onAction, height: SdSizes.secondaryButtonHeight),
            ],
          ],
        ),
      );
}

/// Live date and time shown at the top of Home once signed in,
/// e.g. "Thursday, 10 December · 9:41 AM". Ticks every minute.
class SdDateTimeBar extends StatefulWidget {
  const SdDateTimeBar({super.key, this.color = SdColors.textMuted, this.now});
  final Color color;

  /// Clock source, for tests.
  final DateTime Function()? now;

  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static String formatDate(DateTime t) => '${_days[t.weekday - 1]}, ${t.day} ${_months[t.month - 1]}';

  static String formatTime(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "Good morning" until noon, "Good afternoon" until 5pm, then evening.
  static String greeting(DateTime t) => t.hour < 12 ? 'Good morning' : (t.hour < 17 ? 'Good afternoon' : 'Good evening');

  @override
  State<SdDateTimeBar> createState() => _SdDateTimeBarState();
}

class _SdDateTimeBarState extends State<SdDateTimeBar> {
  Timer? _timer;

  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  void _schedule() {
    final n = _now;
    final wait = Duration(seconds: 60 - n.second);
    _timer = Timer(wait, () {
      if (!mounted) return;
      setState(() {});
      _schedule();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = _now;
    final style = SdText.caption.copyWith(color: widget.color);
    return Semantics(
      label: '${SdDateTimeBar.formatDate(t)}, ${SdDateTimeBar.formatTime(t)}',
      excludeSemantics: true,
      child: Row(
        children: [
          SdIcon(SdIcons.calendar, size: 14, color: widget.color),
          const SizedBox(width: 6),
          Text(SdDateTimeBar.formatDate(t), style: style),
          const SizedBox(width: 10),
          SdIcon(SdIcons.clock, size: 14, color: widget.color),
          const SizedBox(width: 6),
          Text(SdDateTimeBar.formatTime(t), style: style.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Round initials avatar.
class SdAvatar extends StatelessWidget {
  const SdAvatar({super.key, required this.initials, this.size = 44, this.background = SdColors.mint, this.foreground = SdColors.primaryDeep});
  final String initials;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Text(initials, style: SdText.subtitle.copyWith(color: foreground, fontSize: size * 0.34)),
      );
}

/// Tappable settings style row: icon tile, title, optional subtitle, chevron.
class SdListRow extends StatelessWidget {
  const SdListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.danger = false,
  });

  final String icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? SdColors.danger : SdColors.primary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: danger ? SdColors.dangerSoft : SdColors.mintSoft, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: SdIcon(icon, size: 18, color: fg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SdText.subtitle.copyWith(fontSize: 14.5, color: danger ? SdColors.danger : SdColors.ink)),
                  if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: SdText.caption)],
                ],
              ),
            ),
            trailing ?? const SdIcon(SdIcons.chevronRight, size: 18, color: SdColors.textHint),
          ],
        ),
      ),
    );
  }
}

/// White card grouping [SdListRow]s with hairline dividers.
class SdGroup extends StatelessWidget {
  const SdGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
        color: SdColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SdRadii.card),
          side: const BorderSide(color: SdColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, indent: 62, color: SdColors.border),
              children[i],
            ],
          ],
        ),
      );
}

/// Label and value on one line, value right aligned. Used in fare and
/// payout breakdowns.
class SdKeyValue extends StatelessWidget {
  const SdKeyValue(this.label, this.value, {super.key, this.bold = false, this.valueColor});
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final l = bold ? SdText.subtitle : SdText.bodySmall;
    final v = (bold ? SdText.subtitle : SdText.bodySmall.copyWith(color: SdColors.ink, fontWeight: FontWeight.w500))
        .copyWith(color: valueColor);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [Expanded(child: Text(label, style: l)), Text(value, style: v)]),
    );
  }
}

/// Countdown ring for timed decisions: 40s quotes, 30s job offers.
class SdCountdownRing extends StatelessWidget {
  const SdCountdownRing({super.key, required this.remaining, required this.total, this.size = 56, this.color = SdColors.primary});
  final int remaining;
  final int total;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final f = total == 0 ? 0.0 : remaining / total;
    final c = remaining <= 5 ? SdColors.danger : color;
    return Semantics(
      label: '$remaining seconds left',
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(size: Size.square(size), painter: _RingPainter(f, c)),
            Text('${remaining}s', style: SdText.subtitle.copyWith(color: c, fontSize: size * 0.27)),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction, this.color);
  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(3, 3, size.width - 6, size.height - 6);
    final track = Paint()
      ..color = SdColors.track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, track);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * fraction.clamp(0, 1), false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.color != color;
}

/// Vertical tracker: Booked, Picked up, In transit, Delivered.
class SdTracker extends StatelessWidget {
  const SdTracker({super.key, required this.steps, required this.current});
  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: i <= current ? SdColors.primary : SdColors.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: i <= current ? SdColors.primary : SdColors.chipBorder, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: i < current || (i == current && i == steps.length - 1)
                          ? const SdIcon(SdIcons.check, size: 12, color: Colors.white, strokeWidth: 3)
                          : null,
                    ),
                    if (i < steps.length - 1)
                      Container(width: 2, height: 26, color: i < current ? SdColors.primary : SdColors.track),
                  ],
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    steps[i],
                    style: SdText.bodySmall.copyWith(
                      color: i <= current ? SdColors.ink : SdColors.textHint,
                      fontWeight: i == current ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
        ],
      );
}

/// Bottom sheet that asks before something final, such as logging out.
/// Returns true when the person confirms.
Future<bool> showSdConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  String icon = SdIcons.logout,
  bool danger = true,
}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: SdColors.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: SdColors.track, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: danger ? SdColors.dangerSoft : SdColors.mintSoft, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: SdIcon(icon, size: 24, color: danger ? SdColors.danger : SdColors.primary),
            ),
            const SizedBox(height: 14),
            Text(title, style: SdText.headline, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(message, style: SdText.bodySmall, textAlign: TextAlign.center),
            const SizedBox(height: 22),
            _DangerButton(label: confirmLabel, danger: danger, onPressed: () => Navigator.of(context).pop(true)),
            const SizedBox(height: 10),
            SdButton(label: cancelLabel, variant: SdButtonVariant.outline, onPressed: () => Navigator.of(context).pop(false)),
          ],
        ),
      ),
    ),
  );
  return ok ?? false;
}

class _DangerButton extends StatelessWidget {
  const _DangerButton({required this.label, required this.onPressed, required this.danger});
  final String label;
  final VoidCallback onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: SdSizes.buttonHeight,
        width: double.infinity,
        child: Material(
          color: danger ? SdColors.danger : SdColors.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SdRadii.button)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Center(child: Text(label, style: SdText.button.copyWith(color: Colors.white))),
          ),
        ),
      );
}

/// Full width logout button for the bottom of Settings: red outline,
/// 52px, 32px corners. Pair with [showSdConfirmSheet].
class SdLogoutButton extends StatelessWidget {
  const SdLogoutButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: SdSizes.buttonHeight,
        width: double.infinity,
        child: Material(
          color: SdColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SdRadii.button),
            side: const BorderSide(color: SdColors.danger),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SdIcon(SdIcons.logout, size: 19, color: SdColors.danger),
                const SizedBox(width: 8),
                Text('Log out', style: SdText.button.copyWith(color: SdColors.danger)),
              ],
            ),
          ),
        ),
      );
}

/// A one second ticker counting down from [seconds]. Rebuilds [builder]
/// each tick and calls [onDone] once at zero.
class SdCountdown extends StatefulWidget {
  const SdCountdown({super.key, required this.seconds, required this.builder, this.onDone});
  final int seconds;
  final Widget Function(BuildContext context, int remaining) builder;
  final VoidCallback? onDone;

  @override
  State<SdCountdown> createState() => _SdCountdownState();
}

class _SdCountdownState extends State<SdCountdown> {
  late int _left = widget.seconds;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left = math.max(0, _left - 1));
      if (_left == 0) {
        t.cancel();
        widget.onDone?.call();
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _left);
}
