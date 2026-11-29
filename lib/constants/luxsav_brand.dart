import 'package:flutter/material.dart';

/// LuxSav's colours: green and champagne gold on white, with charcoal text.
/// The green, gold, charcoal and border come from luxsav.com's stylesheet
/// (`public/css/tsoka/tsoka.css`, `:root`). The app is deliberately whiter than
/// the website: backgrounds are pure white, and the quiet fills are a very
/// light tint of the brand green rather than cream or beige.
class LuxColors {
  LuxColors._();

  /// `--lux-primary`. Primary buttons, selected tab, key headers, and accent
  /// text and icons on white.
  static const green = Color(0xFF1F4D3A);

  /// `--lux-primary-hover`. Pressed states.
  static const greenHover = Color(0xFF2E6B53);

  /// `--tsoka-gold`. The accent on dark and green surfaces, and on anything
  /// Tanova suggested. Too pale for text or icons on white: use [green] there.
  static const gold = Color(0xFFD6B87A);

  /// Backgrounds, cards and sheets.
  static const white = Color(0xFFFFFFFF);

  /// A whisper of the brand green: chips, inputs, the weather panel and other
  /// quiet fills on white.
  static const tint = Color(0xFFF2F6F4);

  /// `--lux-text-main`. Text.
  static const charcoal = Color(0xFF1C1C1C);

  /// `--lux-text-secondary`. Secondary text on white (6.4:1).
  static const muted = Color(0xFF5F5F5F);

  /// `--lux-border`. Hairline borders and dividers.
  static const border = Color(0xFFD9D9D9);

  // luxsav.com has no dark mode. These are neutral, so the app's dark mode
  // carries no warm cast; they need design sign-off.
  static const darkSurface = Color(0xFF262626);
  static const darkBorder = Color(0xFF3A3A3A);
  static const mutedOnDark = Color(0xFFA3A3A3);
}

/// Corner radii, from luxsav.com (`--radius-*` and `.tsoka-btn`).
class LuxRadius {
  LuxRadius._();

  /// Buttons and text inputs (`.tsoka-btn` uses 6px).
  static const double control = 6;

  /// Small surfaces: chips, thumbnails (`--radius-md`).
  static const double small = 8;

  /// Cards and sheets (`--radius-lg`).
  static const double card = 16;
}
