import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';

class AppTheme {
  static bool get isLightMode {
    try {
      return Get.find<ThemeController>().isLightMode;
    } catch (e) {
      return true;
    }
  }

  // Colours — the LuxSav brand is fixed (see LuxColors), unlike the kit, which
  // let users pick an accent. Green leads on light surfaces; on dark surfaces the
  // site's own rule applies and gold takes over.
  static Color get primaryColor =>
      isLightMode ? LuxColors.green : LuxColors.gold;

  /// Text and icons placed on [primaryColor].
  static Color get onPrimaryColor =>
      isLightMode ? LuxColors.white : LuxColors.charcoal;

  /// The accent for small text and icons: green on white, gold on dark.
  static Color get accentTextColor =>
      isLightMode ? LuxColors.green : LuxColors.gold;

  static Color get scaffoldBackgroundColor =>
      isLightMode ? LuxColors.white : LuxColors.charcoal;

  static Color get redErrorColor => const Color(0xFFAC0000);

  static Color get backgroundColor =>
      isLightMode ? LuxColors.white : LuxColors.darkSurface;

  static Color get primaryTextColor =>
      isLightMode ? LuxColors.charcoal : LuxColors.white;

  static Color get secondaryTextColor =>
      isLightMode ? LuxColors.muted : LuxColors.mutedOnDark;

  static Color get whiteColor => LuxColors.white;
  static Color get backColor => LuxColors.charcoal;

  static Color get fontcolor =>
      isLightMode ? LuxColors.charcoal : LuxColors.white;

  static ThemeData get getThemeData =>
      isLightMode ? _buildLightTheme() : _buildDarkTheme();

  /// Black and white, for screens inside a `TanovaScope`. Built from the
  /// current LuxSav theme so anything Tanova doesn't override still works.
  static ThemeData get tanovaTheme {
    final brightness = isLightMode ? Brightness.light : Brightness.dark;
    final t = BrandTokens.tanova(brightness);
    final base = getThemeData;
    final text = _buildTextTheme(
      base.textTheme,
      headingFamily: bodyFont,
      headingSpacing: -0.4,
    );
    return _branded(
      base.copyWith(
        primaryColor: t.primary,
        scaffoldBackgroundColor: t.scaffold,
        canvasColor: t.scaffold,
        dividerColor: t.divider,
        dividerTheme: DividerThemeData(color: t.divider),
        textTheme: text,
        primaryTextTheme: text,
        extensions: [t],
      ),
      primary: t.primary,
      onPrimary: t.onPrimary,
      surface: t.surface,
      scaffold: t.scaffold,
      text: t.text,
      textSecondary: t.textSecondary,
      fill: t.fill,
      hairline: t.hairline,
      accent: t.accentText,
      error: t.error,
      snackBackground: t.text,
      snackText: t.scaffold,
    );
  }

  static Color get dividerColor =>
      isLightMode ? LuxColors.border : LuxColors.darkBorder;

  /// luxsav.com cards are flat with a very light edge (rgba(0,0,0,.06)) rather
  /// than the kit's drop shadows.
  static Color get cardBorderColor => isLightMode
      ? LuxColors.charcoal.withValues(alpha: 0.08)
      : LuxColors.darkBorder;

  static Border get hairlineBorder => Border.all(color: cardBorderColor);

  /// luxsav.com type, as the site actually renders it: Cormorant Garamond for
  /// every heading, card name and price (the site loads Playfair Display but
  /// never uses it), and Inter for everything else. Both are bundled in
  /// assets/fonts so text renders with no signal.
  static const String headingFont = 'CormorantGaramond';
  static const String bodyFont = 'Inter';

  static TextTheme _buildTextTheme(
    TextTheme base, {
    String? headingFamily,
    double headingSpacing = 0,
  }) {
    // The site sets large headings at 300–400; Cormorant is delicate, so the
    // smaller mobile title sizes use 500 to stay legible.
    TextStyle heading(TextStyle? s, {FontWeight weight = FontWeight.w400}) =>
        s!.copyWith(
          fontFamily: headingFamily ?? headingFont,
          fontWeight: weight,
          letterSpacing: headingSpacing,
        );
    // The kit's Material defaults add letter spacing to body text; Inter is
    // designed to be set without it, which is how luxsav.com uses it.
    TextStyle body(TextStyle? s, {FontWeight? weight}) =>
        s!.copyWith(fontFamily: bodyFont, fontWeight: weight, letterSpacing: 0);

    return base.copyWith(
      displayLarge: heading(base.displayLarge),
      displayMedium: heading(base.displayMedium),
      displaySmall: heading(base.displaySmall),
      headlineLarge: heading(base.headlineLarge),
      headlineMedium: heading(base.headlineMedium),
      headlineSmall: heading(base.headlineSmall),
      // Screen titles (TextStyles.title) read from titleLarge, so they get the
      // serif; item titles and section labels (TextStyles.bold) stay in Inter.
      titleLarge: heading(base.titleLarge, weight: FontWeight.w500),
      titleMedium: body(base.titleMedium, weight: FontWeight.w600),
      titleSmall: body(base.titleSmall, weight: FontWeight.w500),
      bodyLarge: body(base.bodyLarge),
      bodyMedium: body(base.bodyMedium),
      bodySmall: body(base.bodySmall),
      labelLarge: body(base.labelLarge, weight: FontWeight.w500),
      labelMedium: body(base.labelMedium, weight: FontWeight.w500),
      labelSmall: body(base.labelSmall, weight: FontWeight.w500),
    );
  }

  /// Every Material component (switches, pickers, snackbars, menus, chips,
  /// progress) in the brand's colours, so nothing falls back to a default
  /// purple, black or grey. LuxSav and Tanova both go through here.
  static ThemeData _branded(
    ThemeData base, {
    required Color primary,
    required Color onPrimary,
    required Color surface,
    required Color scaffold,
    required Color text,
    required Color textSecondary,
    required Color fill,
    required Color hairline,
    required Color accent,
    required Color error,
    required Color snackBackground,
    required Color snackText,
  }) {
    Color pick(Set<WidgetState> s, Color on, Color off) =>
        s.contains(WidgetState.selected) ? on : off;
    final scheme = base.colorScheme.copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: accent,
      onSecondary: onPrimary,
      tertiary: accent,
      surface: surface,
      onSurface: text,
      onSurfaceVariant: textSecondary,
      surfaceTint: Colors.transparent,
      surfaceContainerHighest: fill,
      surfaceContainerHigh: fill,
      surfaceContainer: surface,
      surfaceContainerLow: surface,
      primaryContainer: fill,
      onPrimaryContainer: primary,
      secondaryContainer: fill,
      onSecondaryContainer: text,
      outline: hairline,
      outlineVariant: hairline,
      error: error,
      inverseSurface: snackBackground,
      onInverseSurface: snackText,
      inversePrimary: accent,
    );
    return base.copyWith(
      colorScheme: scheme,
      // Keep the Android title position without changing iOS navigation.
      appBarTheme: base.appBarTheme.copyWith(centerTitle: false),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => pick(s, onPrimary, textSecondary),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => pick(s, primary, fill),
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => pick(s, Colors.transparent, hairline),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => pick(s, primary, Colors.transparent),
        ),
        checkColor: WidgetStatePropertyAll(onPrimary),
        side: BorderSide(color: textSecondary, width: 1.4),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => pick(s, primary, textSecondary),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: fill,
        circularTrackColor: fill,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionColor: primary.withValues(alpha: 0.22),
        selectionHandleColor: primary,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: snackBackground,
        contentTextStyle: TextStyle(color: snackText, fontFamily: bodyFont),
        actionTextColor: accent,
        behavior: SnackBarBehavior.floating,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        textStyle: TextStyle(color: text, fontFamily: bodyFont, fontSize: 14.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: hairline),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: hairline,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: primary,
        headerForegroundColor: onPrimary,
        rangeSelectionBackgroundColor: primary.withValues(alpha: 0.14),
        todayBorder: BorderSide(color: primary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: fill,
        selectedColor: primary,
        side: BorderSide(color: hairline),
        labelStyle: TextStyle(color: text, fontFamily: bodyFont),
        secondaryLabelStyle: TextStyle(color: onPrimary, fontFamily: bodyFont),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
      iconTheme: IconThemeData(color: text),
    );
  }

  static ThemeData _buildLightTheme() {
    final ColorScheme colorScheme = const ColorScheme.light().copyWith(
      primary: primaryColor,
      onPrimary: onPrimaryColor,
      secondary: accentTextColor,
      surface: backgroundColor,
      error: redErrorColor,
    );
    // Built as on Android whatever the phone, so an iPhone gets exactly what
    // an Android phone gets: the same text styles and the same tap ripple
    // (these are fixed when a theme is made, from the platform it is made for).
    final ThemeData base = ThemeData(
      brightness: Brightness.light,
      platform: TargetPlatform.android,
    );

    return _branded(
      base.copyWith(
        colorScheme: colorScheme,
        primaryColor: primaryColor,
        scaffoldBackgroundColor: scaffoldBackgroundColor,
        dividerColor: dividerColor,
        dividerTheme: DividerThemeData(color: dividerColor),
        canvasColor: scaffoldBackgroundColor,
        buttonTheme: _buttonThemeData(colorScheme),
        dialogTheme: _dialogTheme(),
        cardTheme: _cardTheme(),
        textTheme: _buildTextTheme(base.textTheme),
        primaryTextTheme: _buildTextTheme(base.textTheme),
        platform: TargetPlatform.iOS,
        visualDensity: VisualDensity.standard,
        extensions: [BrandTokens.luxsav()],
      ),
      primary: LuxColors.green,
      onPrimary: LuxColors.white,
      surface: LuxColors.white,
      scaffold: LuxColors.white,
      text: LuxColors.charcoal,
      textSecondary: LuxColors.muted,
      fill: LuxColors.tint,
      hairline: LuxColors.border,
      accent: LuxColors.green,
      error: redErrorColor,
      snackBackground: LuxColors.charcoal,
      snackText: LuxColors.white,
    );
  }

  static ThemeData _buildDarkTheme() {
    final ColorScheme colorScheme = const ColorScheme.dark().copyWith(
      primary: primaryColor,
      onPrimary: onPrimaryColor,
      secondary: accentTextColor,
      surface: backgroundColor,
      error: redErrorColor,
    );
    // Built as on Android whatever the phone, so an iPhone gets exactly what
    // an Android phone gets: the same text styles and the same tap ripple
    // (these are fixed when a theme is made, from the platform it is made for).
    final ThemeData base = ThemeData(
      brightness: Brightness.dark,
      platform: TargetPlatform.android,
    );

    return _branded(
      base.copyWith(
        colorScheme: colorScheme,
        primaryColor: primaryColor,
        scaffoldBackgroundColor: scaffoldBackgroundColor,
        dividerColor: dividerColor,
        dividerTheme: DividerThemeData(color: dividerColor),
        canvasColor: scaffoldBackgroundColor,
        buttonTheme: _buttonThemeData(colorScheme),
        dialogTheme: _dialogTheme(),
        cardTheme: _cardTheme(),
        textTheme: _buildTextTheme(base.textTheme),
        primaryTextTheme: _buildTextTheme(base.textTheme),
        platform: TargetPlatform.iOS,
        visualDensity: VisualDensity.standard,
        extensions: [BrandTokens.luxsav()],
      ),
      primary: LuxColors.gold,
      onPrimary: LuxColors.charcoal,
      surface: LuxColors.darkSurface,
      scaffold: LuxColors.charcoal,
      text: LuxColors.white,
      textSecondary: LuxColors.mutedOnDark,
      fill: LuxColors.darkBorder,
      hairline: LuxColors.darkBorder,
      accent: LuxColors.gold,
      error: const Color(0xFFFF8A80),
      snackBackground: LuxColors.tint,
      snackText: LuxColors.charcoal,
    );
  }

  static ButtonThemeData _buttonThemeData(ColorScheme colorScheme) {
    return ButtonThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LuxRadius.control),
      ),
      colorScheme: colorScheme,
      textTheme: ButtonTextTheme.primary,
    );
  }

  static DialogThemeData _dialogTheme() {
    return DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      elevation: 0,
      backgroundColor: backgroundColor,
    );
  }

  static CardThemeData _cardTheme() {
    return CardThemeData(
      clipBehavior: Clip.antiAlias,
      color: backgroundColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LuxRadius.card),
        side: BorderSide(color: cardBorderColor),
      ),
      elevation: 0,
      margin: const EdgeInsets.all(0),
    );
  }

  static BoxDecoration get mapCardDecoration => BoxDecoration(
    color: AppTheme.scaffoldBackgroundColor,
    borderRadius: const BorderRadius.all(Radius.circular(24.0)),
    border: hairlineBorder,
  );
  static BoxDecoration get buttonDecoration => BoxDecoration(
    color: AppTheme.primaryColor,
    borderRadius: const BorderRadius.all(Radius.circular(24.0)),
    border: hairlineBorder,
  );
  static BoxDecoration get searchBarDecoration => BoxDecoration(
    color: AppTheme.scaffoldBackgroundColor,
    borderRadius: const BorderRadius.all(Radius.circular(38)),
    border: hairlineBorder,
  );

  static BoxDecoration get boxDecoration => BoxDecoration(
    color: AppTheme.scaffoldBackgroundColor,
    borderRadius: const BorderRadius.all(Radius.circular(16.0)),
    border: hairlineBorder,
  );
}

enum ThemeModeType { system, dark, light }
