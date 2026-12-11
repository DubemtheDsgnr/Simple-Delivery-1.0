import 'package:flutter/material.dart';

import '../icons.dart';
import '../tokens.dart';
import '../typography.dart';

/// Row of code boxes. The next empty box gets the green focus border;
/// [error] turns every box orange.
class SdOtpBoxes extends StatelessWidget {
  const SdOtpBoxes({super.key, required this.value, this.length = 6, this.error = false, this.height = 50});

  final String value;
  final int length;
  final bool error;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Code, ${value.length} of $length digits entered',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: _box(i)),
          ],
        ],
      ),
    );
  }

  Widget _box(int i) {
    final ch = i < value.length ? value[i] : '';
    final Color border;
    if (error) {
      border = SdColors.errorBorder;
    } else if (i == value.length) {
      border = SdColors.primary;
    } else if (ch.isNotEmpty) {
      border = SdColors.dashed;
    } else {
      border = SdColors.inputBorder;
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: SdColors.card,
        borderRadius: BorderRadius.circular(SdRadii.field),
        border: Border.all(color: border, width: 2),
      ),
      child: Text(
        ch,
        style: SdText.title.copyWith(fontSize: 20, color: error ? SdColors.error : SdColors.primary),
      ),
    );
  }
}

/// 3×4 number pad from the OTP and PIN screens. [leftKeyLabel] is the
/// optional bottom-left key (for example "Paste").
class SdKeypad extends StatelessWidget {
  const SdKeypad({
    super.key,
    required this.onDigit,
    required this.onDelete,
    this.leftKeyLabel,
    this.onLeftKey,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final String? leftKeyLabel;
  final VoidCallback? onLeftKey;

  @override
  Widget build(BuildContext context) {
    Widget keyCap({required Widget child, required VoidCallback? onTap, String? semantics}) => Expanded(
          child: Semantics(
            button: true,
            label: semantics,
            child: Material(
              color: SdColors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(SdRadii.field),
                side: const BorderSide(color: SdColors.inputBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: SizedBox(height: 48, child: Center(child: child)),
              ),
            ),
          ),
        );

    Widget digit(String d) => keyCap(
          onTap: () => onDigit(d),
          child: Text(d, style: SdText.title.copyWith(fontSize: 21, letterSpacing: 0)),
        );

    Widget row(List<Widget> keys) => Row(
          children: [
            for (var i = 0; i < keys.length; i++) ...[if (i > 0) const SizedBox(width: 8), keys[i]],
          ],
        );

    return Column(
      children: [
        row([digit('1'), digit('2'), digit('3')]),
        const SizedBox(height: 8),
        row([digit('4'), digit('5'), digit('6')]),
        const SizedBox(height: 8),
        row([digit('7'), digit('8'), digit('9')]),
        const SizedBox(height: 8),
        row([
          leftKeyLabel == null
              ? const Expanded(child: SizedBox(height: 48))
              : keyCap(
                  onTap: onLeftKey,
                  child: Text(leftKeyLabel!, style: SdText.label.copyWith(fontSize: 13, color: SdColors.primary, fontWeight: FontWeight.w700)),
                ),
          digit('0'),
          keyCap(
            onTap: onDelete,
            semantics: 'Delete',
            child: const SdIcon(SdIcons.deleteKey, size: 22, color: SdColors.ink),
          ),
        ]),
      ],
    );
  }
}
