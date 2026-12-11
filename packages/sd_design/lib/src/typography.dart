import 'package:flutter/painting.dart';

import 'tokens.dart';

/// Inter is bundled in this package; apps reach it through this family name.
const kSdFontFamily = 'packages/sd_design/Inter';

/// Type scale following the Wise (Neptune) scale, set in Inter.
abstract final class SdText {
  static const _base = TextStyle(fontFamily: kSdFontFamily, color: SdColors.ink, height: 1.3);

  /// Onboarding and success titles: Wise title screen, 30/700.
  static final display = _base.copyWith(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.9, height: 1.2);

  /// Screen titles: Wise title subsection, 22/700.
  static final title = _base.copyWith(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4, height: 1.27);

  /// Card titles: Wise title body, 18/600.
  static final headline = _base.copyWith(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: -0.2);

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

  /// Group titles: Wise title group, 14/600 in sentence case, no tracking.
  static final overline = _base.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: SdColors.textBody);

  /// Button text, 16/600.
  static final button = _base.copyWith(fontSize: 16, fontWeight: FontWeight.w600, height: 1);

  /// Field input, 15/500.
  static final input = _base.copyWith(fontSize: 15, fontWeight: FontWeight.w500);

  /// GridCode display, 24/600 tracked out.
  static final code = _base.copyWith(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: 3);
}
