import 'package:flutter/painting.dart';

import 'tokens.dart';

/// Inter is bundled in this package; apps reach it through this family name.
const kSdFontFamily = 'packages/sd_design/Inter';

/// Type scale taken from the designs (sizes in logical px).
abstract final class SdText {
  static const _base = TextStyle(fontFamily: kSdFontFamily, color: SdColors.ink, height: 1.3);

  /// Onboarding and success titles, 24/600, tight tracking.
  static final display = _base.copyWith(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.6, height: 1.15);

  /// Screen titles, 22/600.
  static final title = _base.copyWith(fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.5);

  /// Card titles, 17/600.
  static final headline = _base.copyWith(fontSize: 17, fontWeight: FontWeight.w600);

  /// List and row titles, 15/600.
  static final subtitle = _base.copyWith(fontSize: 15, fontWeight: FontWeight.w600);

  /// Paragraphs, 14.5/400 at 1.55.
  static final body = _base.copyWith(fontSize: 14.5, height: 1.55, color: SdColors.textBody);

  /// Secondary paragraph, 13.5/400.
  static final bodySmall = _base.copyWith(fontSize: 13.5, height: 1.5, color: SdColors.textBody);

  /// Field labels, 12.5/600.
  static final label = _base.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: SdColors.textLabel);

  /// Captions and helper text, 12/500.
  static final caption = _base.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: SdColors.textMuted);

  /// All-caps overlines, 11/600 with tracking.
  static final overline = _base.copyWith(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1, color: SdColors.textMuted);

  /// Button text, 16/600.
  static final button = _base.copyWith(fontSize: 16, fontWeight: FontWeight.w600, height: 1);

  /// Field input, 15/500.
  static final input = _base.copyWith(fontSize: 15, fontWeight: FontWeight.w500);

  /// GridCode display, 24/600 tracked out.
  static final code = _base.copyWith(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: 3);
}
