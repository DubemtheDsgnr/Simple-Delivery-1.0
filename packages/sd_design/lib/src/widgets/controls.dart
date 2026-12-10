import 'package:flutter/material.dart';

import '../tokens.dart';
import '../typography.dart';

/// 50×30 switch with a white knob, green when on.
class SdToggle extends StatelessWidget {
  const SdToggle({super.key, required this.value, required this.onChanged, required this.semanticsLabel});

  final bool value;
  final ValueChanged<bool> onChanged;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: semanticsLabel,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 50,
            height: 30,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: value ? SdColors.primary : SdColors.toggleOff,
              borderRadius: BorderRadius.circular(15),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: const SizedBox.square(
                dimension: 22,
                child: DecoratedBox(decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum SdChipStyle {
  /// Ink fill when selected (address labels, filters).
  dark,

  /// Mint fill with green outline when selected (categories).
  mint,
}

class SdChip extends StatelessWidget {
  const SdChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.style = SdChipStyle.dark,
    this.height = 34,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final SdChipStyle style;
  final double height;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color border) = switch ((style, selected)) {
      (SdChipStyle.dark, true) => (SdColors.ink, Colors.white, SdColors.ink),
      (SdChipStyle.mint, true) => (SdColors.mintSoft, SdColors.primaryDeep, SdColors.primary),
      (_, false) => (SdColors.card, SdColors.textLabel, SdColors.chipBorder),
    };
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SdRadii.small), side: BorderSide(color: border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: height,
            constraints: const BoxConstraints(minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: Text(label, style: SdText.label.copyWith(color: fg)),
          ),
        ),
      ),
    );
  }
}

/// Large selectable card with icon, title and subtitle (account type).
class SdChoiceCard extends StatelessWidget {
  const SdChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : SdColors.ink;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? SdColors.ink : SdColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SdRadii.card),
          side: BorderSide(color: selected ? SdColors.ink : SdColors.border, width: selected ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 128),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: fg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconTheme.merge(data: IconThemeData(color: fg), child: icon),
                    const SizedBox(height: 6),
                    Text(title, style: SdText.subtitle.copyWith(fontSize: 14, color: fg)),
                    const SizedBox(height: 6),
                    Opacity(
                      opacity: .85,
                      child: Text(subtitle, style: SdText.caption.copyWith(fontSize: 11.5, height: 1.35, color: fg)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
