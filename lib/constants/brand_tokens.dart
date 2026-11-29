import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/themes.dart';

/// The colours and type that change between LuxSav (green and gold) and Tanova
/// (black and white). Screens read these through `context.brand`, so the same
/// shared widgets look right in either brand, and a [TanovaScope] can switch a
/// whole screen, including its sheets and dialogs, without forking any widget.
@immutable
class BrandTokens extends ThemeExtension<BrandTokens> {
  const BrandTokens({
    required this.isTanova,
    required this.primary,
    required this.onPrimary,
    required this.accentText,
    required this.scaffold,
    required this.surface,
    required this.text,
    required this.textSecondary,
    required this.hairline,
    required this.divider,
    required this.fill,
    required this.ink,
    required this.onInk,
    required this.accent,
    required this.onAccent,
    required this.error,
    required this.avatarTones,
  });

  final bool isTanova;

  /// Buttons, selected states, links.
  final Color primary;
  final Color onPrimary;

  /// Small labels and icons that carry the brand's accent (green on white in
  /// LuxSav; a muted ink in Tanova).
  final Color accentText;

  final Color scaffold;
  final Color surface;
  final Color text;
  final Color textSecondary;

  /// Card edges.
  final Color hairline;
  final Color divider;

  /// Quiet fills behind chips and inputs (a light green tint in LuxSav, light grey in Tanova).
  final Color fill;

  /// Solid badges (day numbers, avatars) and the text on them.
  final Color ink;
  final Color onInk;

  /// A highlight fill (gold in LuxSav) and the text on it.
  final Color accent;
  final Color onAccent;

  final Color error;

  /// Background and foreground for each traveller avatar, in party order.
  final List<(Color, Color)> avatarTones;

  Border get hairlineBorder => Border.all(color: hairline);

  /// LuxSav's green and gold, following light or dark mode.
  factory BrandTokens.luxsav() => BrandTokens(
    isTanova: false,
    primary: AppTheme.primaryColor,
    onPrimary: AppTheme.onPrimaryColor,
    accentText: AppTheme.accentTextColor,
    scaffold: AppTheme.scaffoldBackgroundColor,
    surface: AppTheme.backgroundColor,
    text: AppTheme.primaryTextColor,
    textSecondary: AppTheme.secondaryTextColor,
    hairline: AppTheme.cardBorderColor,
    divider: AppTheme.dividerColor,
    fill: AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface,
    ink: LuxColors.green,
    onInk: LuxColors.white,
    accent: LuxColors.gold,
    onAccent: LuxColors.green,
    error: AppTheme.redErrorColor,
    avatarTones: const [
      (LuxColors.green, LuxColors.gold),
      (LuxColors.gold, LuxColors.green),
      (LuxColors.greenHover, LuxColors.white),
      (LuxColors.charcoal, LuxColors.gold),
      (LuxColors.tint, LuxColors.green),
      (LuxColors.muted, LuxColors.white),
      (LuxColors.border, LuxColors.charcoal),
    ],
  );

  /// Tanova: black on white, or white on black. Nothing else.
  factory BrandTokens.tanova(Brightness brightness) {
    final light = brightness == Brightness.light;
    final ink = light ? Colors.black : Colors.white;
    final paper = light ? Colors.white : Colors.black;
    return BrandTokens(
      isTanova: true,
      primary: ink,
      onPrimary: paper,
      accentText: light ? const Color(0xFF595959) : const Color(0xFFB3B3B3),
      scaffold: paper,
      surface: light ? Colors.white : const Color(0xFF0D0D0D),
      text: ink,
      textSecondary: light ? const Color(0xFF6B6B6B) : const Color(0xFFA6A6A6),
      hairline: ink.withValues(alpha: light ? 0.12 : 0.16),
      divider: ink.withValues(alpha: light ? 0.10 : 0.14),
      fill: light ? const Color(0xFFF2F2F2) : const Color(0xFF1A1A1A),
      ink: ink,
      onInk: paper,
      accent: ink,
      onAccent: paper,
      error: light ? const Color(0xFFAC0000) : const Color(0xFFFF6B6B),
      avatarTones: light
          ? const [
              (Color(0xFF000000), Color(0xFFFFFFFF)),
              (Color(0xFF3D3D3D), Color(0xFFFFFFFF)),
              (Color(0xFF6B6B6B), Color(0xFFFFFFFF)),
              (Color(0xFF9A9A9A), Color(0xFF000000)),
              (Color(0xFFC9C9C9), Color(0xFF000000)),
              (Color(0xFFE6E6E6), Color(0xFF000000)),
              (Color(0xFF1F1F1F), Color(0xFFFFFFFF)),
            ]
          : const [
              (Color(0xFFFFFFFF), Color(0xFF000000)),
              (Color(0xFFCFCFCF), Color(0xFF000000)),
              (Color(0xFF9A9A9A), Color(0xFF000000)),
              (Color(0xFF6B6B6B), Color(0xFFFFFFFF)),
              (Color(0xFF444444), Color(0xFFFFFFFF)),
              (Color(0xFF2B2B2B), Color(0xFFFFFFFF)),
              (Color(0xFFE6E6E6), Color(0xFF000000)),
            ],
    );
  }

  @override
  BrandTokens copyWith() => this;

  @override
  BrandTokens lerp(ThemeExtension<BrandTokens>? other, double t) =>
      t < 0.5 || other is! BrandTokens ? this : other;
}

extension BrandContext on BuildContext {
  /// The current brand's colours. LuxSav unless a [TanovaScope] is above.
  BrandTokens get brand =>
      Theme.of(this).extension<BrandTokens>() ?? BrandTokens.luxsav();
}
