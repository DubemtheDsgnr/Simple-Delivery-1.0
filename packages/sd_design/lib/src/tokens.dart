import 'package:flutter/painting.dart';

/// Colour tokens. The brand green stays; neutrals, sentiment colours and
/// surfaces follow the Wise design system (Neptune) foundations.
abstract final class SdColors {
  // Brand
  static const primary = Color(0xFF0F7A66);
  static const primaryDeep = Color(0xFF0A5B4C);
  static const ink = Color(0xFF0E0F0C); // Wise content primary
  static const background = Color(0xFFFFFFFF); // Wise screen background
  static const card = Color(0xFFFFFFFF); // sheets, fields, elevated surfaces
  static const surface = Color(0xFFECF5F3); // Wise neutral: brand green at 8% on white
  static const border = Color(0xFFE2E2E1); // Wise border neutral
  static const inputBorder = Color(0xFF868685); // Wise interactive secondary
  static const mint = Color(0xFFDCEFE8);
  static const accent = Color(0xFFF5B82E); // use sparingly
  static const error = Color(0xFFCB272F); // Wise sentiment negative
  static const danger = Color(0xFFCB272F);

  // Supporting
  static const mintSoft = Color(0xFFEAF2EF); // badges, icon tiles
  static const textBody = Color(0xFF454745); // Wise content secondary
  static const textMuted = Color(0xFF6A6C6A); // Wise content tertiary
  static const textLabel = Color(0xFF454745); // field labels
  static const textHint = Color(0xFF868685);
  static const errorBorder = Color(0xFFCB272F);
  static const disabledFill = Color(0xFFD8E4DF);
  static const disabledText = Color(0xFF5F716B);
  static const track = Color(0xFFDCE3E0); // progress tracks
  static const chipBorder = Color(0xFFD5DEDA);
  static const dashed = Color(0xFFB8D3CA);
  static const toggleOff = Color(0xFFC9D6D0);
  static const inkSoft = Color(0xFF2C3C38); // surfaces on ink cards
  static const onPrimaryLine = Color(0xFF4FB39F); // outline on primary
  static const warnText = Color(0xFF4A3B1C); // Wise warning content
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
  static const success = Color(0xFF054D28); // Wise sentiment positive
  static const successSoft = Color(0xFFE2F6D5);
  static const warnSoft = Color(0xFFFFF7D7);
  static const dangerSoft = Color(0xFFFBEAEA);
}

abstract final class SdRadii {
  /// Buttons are full pills (Wise radius full); 32 is more than half of 52.
  static const button = 32.0;
  static const field = 10.0; // Wise radius small
  static const card = 16.0; // Wise radius medium
  static const cardLarge = 24.0; // Wise radius large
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
