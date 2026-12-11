import 'package:flutter/material.dart';

import '../tokens.dart';
import '../typography.dart';

enum SdButtonVariant {
  /// Green fill, white text. The main action on a screen.
  primary,

  /// Ink fill, white text. Rider and "dark card" actions.
  dark,

  /// White fill, primary text. Used on green or ink backgrounds.
  inverse,

  /// Secondary choice. Wise style: soft green fill, no outline.
  outline,

  /// Transparent with a 1px light outline, for use on the green splash.
  outlineOnPrimary,

  /// Text only.
  text,
}

/// 52px tall, 12px corners, no gradients.
///
/// When [enabled] is false the button shows the muted disabled look but
/// still calls [onDisabledPressed], so a screen can explain what's missing
/// (the designs show a toast in that case).
class SdButton extends StatelessWidget {
  const SdButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = SdButtonVariant.primary,
    this.enabled = true,
    this.loading = false,
    this.onDisabledPressed,
    this.icon,
    this.height = SdSizes.buttonHeight,
    this.semanticsLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final SdButtonVariant variant;
  final bool enabled;
  final bool loading;
  final VoidCallback? onDisabledPressed;
  final Widget? icon;
  final double height;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, BorderSide side) = switch (variant) {
      _ when !enabled => (SdColors.disabledFill, SdColors.disabledText, BorderSide.none),
      SdButtonVariant.primary => (SdColors.primary, Colors.white, BorderSide.none),
      SdButtonVariant.dark => (SdColors.ink, Colors.white, BorderSide.none),
      SdButtonVariant.inverse => (Colors.white, SdColors.primary, BorderSide.none),
      SdButtonVariant.outline => (SdColors.mint, SdColors.primaryDeep, BorderSide.none), // Wise secondary: filled, no outline
      SdButtonVariant.outlineOnPrimary => (Colors.transparent, Colors.white, const BorderSide(color: SdColors.onPrimaryLine)),
      SdButtonVariant.text => (Colors.transparent, SdColors.primary, BorderSide.none),
    };

    final VoidCallback? tap = loading ? null : (enabled ? onPressed : onDisabledPressed);
    final textStyle = SdText.button.copyWith(
      color: fg,
      fontSize: variant == SdButtonVariant.text || height < SdSizes.buttonHeight ? 14 : 16,
    );

    return Semantics(
      button: true,
      enabled: enabled && !loading,
      label: semanticsLabel,
      child: SizedBox(
        height: height,
        width: variant == SdButtonVariant.text ? null : double.infinity,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SdRadii.button), side: side),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: tap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: loading
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            IconTheme.merge(data: IconThemeData(color: fg, size: 20), child: icon!),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(label, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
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

/// "Already have an account? Login": muted text with a bold green link.
class SdLinkPrompt extends StatelessWidget {
  const SdLinkPrompt({super.key, required this.prompt, required this.action, required this.onPressed});

  final String prompt;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(minimumSize: const Size(0, SdSizes.touchTarget)),
      child: Text.rich(
        TextSpan(
          text: '$prompt ',
          style: SdText.bodySmall.copyWith(color: SdColors.textLabel, fontWeight: FontWeight.w500),
          children: [
            TextSpan(text: action, style: const TextStyle(color: SdColors.primary, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
