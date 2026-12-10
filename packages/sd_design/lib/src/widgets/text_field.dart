import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../icons.dart';
import '../tokens.dart';
import '../typography.dart';

/// Label above, 48px input with 12px corners, error line below.
class SdTextField extends StatefulWidget {
  const SdTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.errorText,
    this.required = false,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.focusNode,
    this.enabled = true,
    this.monospaceCode = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? errorText;
  final bool required;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final FocusNode? focusNode;
  final bool enabled;

  /// Bold, tracked-out text for GridCode entry.
  final bool monospaceCode;

  @override
  State<SdTextField> createState() => _SdTextFieldState();
}

class _SdTextFieldState extends State<SdTextField> {
  late bool _hidden = widget.obscure;

  static OutlineInputBorder _border(Color c, double w) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(SdRadii.field),
        borderSide: BorderSide(color: c, width: w),
      );

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final style = widget.monospaceCode
        ? SdText.input.copyWith(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 2)
        : SdText.input;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: widget.label,
            children: [
              if (widget.required) const TextSpan(text: ' *', style: TextStyle(color: SdColors.error)),
            ],
          ),
          style: SdText.label,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          enabled: widget.enabled,
          obscureText: _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          inputFormatters: widget.inputFormatters,
          textCapitalization: widget.textCapitalization,
          style: style,
          decoration: InputDecoration(
            hintText: widget.hint,
            // SdTextField draws its own error line, so only the border changes here.
            enabledBorder: hasError ? _border(SdColors.errorBorder, 1) : null,
            focusedBorder: hasError ? _border(SdColors.errorBorder, 1.5) : null,
            constraints: const BoxConstraints(minHeight: SdSizes.fieldHeight),
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _hidden = !_hidden),
                    icon: SdIcon(_hidden ? SdIcons.eye : SdIcons.eyeOff, size: 18, color: SdColors.textMuted),
                  )
                : null,
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(widget.errorText!, style: SdText.caption.copyWith(color: SdColors.error, fontSize: 11.5)),
        ],
      ],
    );
  }
}

/// Upper-cases and inserts the dash as the user types a GridCode.
class GridCodeInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final clean = newValue.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final capped = clean.length > 8 ? clean.substring(0, 8) : clean;
    final text = capped.length <= 4 ? capped : '${capped.substring(0, 4)}-${capped.substring(4)}';
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
