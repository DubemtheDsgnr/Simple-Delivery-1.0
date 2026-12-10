import 'package:flutter/painting.dart';

/// Colour tokens. The first block is the brand palette; the second block is
/// the supporting greys and tints used throughout the designs.
abstract final class SdColors {
  // Brand
  static const primary = Color(0xFF0F7A66);
  static const primaryDeep = Color(0xFF0A5B4C);
  static const ink = Color(0xFF10201C);
  static const background = Color(0xFFF6F8F7);
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFE3E8E6);
  static const mint = Color(0xFFDCEFE8);
  static const accent = Color(0xFFF5B82E); // use sparingly
  static const error = Color(0xFFB3400A);
  static const danger = Color(0xFFB4232F);

  // Supporting
  static const mintSoft = Color(0xFFEAF2EF); // badges, icon tiles
  static const textBody = Color(0xFF4A5A55); // paragraphs
  static const textMuted = Color(0xFF5B6B66); // captions, step text
  static const textLabel = Color(0xFF33433E); // field labels
  static const textHint = Color(0xFF8A9A95);
  static const errorBorder = Color(0xFFD9531E);
  static const disabledFill = Color(0xFFD8E4DF);
  static const disabledText = Color(0xFF5F716B);
  static const track = Color(0xFFDCE3E0); // progress tracks
  static const chipBorder = Color(0xFFD5DEDA);
  static const dashed = Color(0xFFB8D3CA);
  static const toggleOff = Color(0xFFC9D6D0);
  static const inkSoft = Color(0xFF2C3C38); // surfaces on ink cards
  static const onPrimaryLine = Color(0xFF4FB39F); // outline on primary
  static const warnText = Color(0xFF8A6100);
  static const warnBar = Color(0xFFE1A10A);

  // Onboarding slide panels
  static const panelGreen = Color(0xFFE2F3EC);
  static const panelBlue = Color(0xFFE4EEFA);
  static const panelPeach = Color(0xFFFDE9DF);
  static const panelBlock = Color(0xFFC7E5DA);
  static const pinOrange = Color(0xFFE8590C);

  // Rider lane accents (blue), used on the flow map and rider headers.
  static const rider = Color(0xFF2F6FD6);
  static const riderSoft = Color(0xFFE4EEFA);
  static const success = Color(0xFF1C8C5E);
  static const successSoft = Color(0xFFE3F4EC);
  static const warnSoft = Color(0xFFFFF4DA);
  static const dangerSoft = Color(0xFFFBE7E9);
}

abstract final class SdRadii {
  /// Every button is a 32px pill, per the latest design pass.
  static const button = 32.0;
  static const field = 12.0;
  static const card = 14.0;
  static const cardLarge = 16.0;
  static const chip = 10.0;
  static const small = 8.0;
}

abstract final class SdSizes {
  static const buttonHeight = 52.0;
  static const secondaryButtonHeight = 44.0;
  static const fieldHeight = 48.0;
  static const touchTarget = 44.0;
  static const hairline = 1.0;
  static const screenPadding = EdgeInsets.fromLTRB(20, 12, 20, 24);
}

abstract final class SdSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 28.0;
}
