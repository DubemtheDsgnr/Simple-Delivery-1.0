import 'package:flutter/material.dart';

import 'tokens.dart';
import 'typography.dart';

/// Material theme wired to the tokens, so stock widgets (dialogs, sheets,
/// text selection, snack bars) also look right.
abstract final class SdTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: SdColors.primary,
      primary: SdColors.primary,
      onPrimary: Colors.white,
      secondary: SdColors.primaryDeep,
      error: SdColors.error,
      surface: SdColors.card,
      onSurface: SdColors.ink,
    );

    OutlineInputBorder outline(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(SdRadii.field),
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: kSdFontFamily,
      scaffoldBackgroundColor: SdColors.background,
      splashFactory: InkRipple.splashFactory,
      dividerTheme: const DividerThemeData(color: SdColors.border, thickness: 1, space: 1),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: SdColors.primary,
        selectionColor: SdColors.mint,
        selectionHandleColor: SdColors.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SdColors.card,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: SdText.input.copyWith(color: SdColors.textHint, fontWeight: FontWeight.w400),
        border: outline(SdColors.inputBorder),
        enabledBorder: outline(SdColors.inputBorder),
        focusedBorder: outline(SdColors.primary, 1.5),
        errorBorder: outline(SdColors.errorBorder),
        focusedErrorBorder: outline(SdColors.errorBorder, 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SdColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(SdRadii.cardLarge))),
      ),
    );
  }
}
