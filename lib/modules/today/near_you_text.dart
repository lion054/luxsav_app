import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/weather_service.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// The words on the Near You card, from the rules in [NearYouService].
class NearYouText {
  NearYouText._();

  static String headline(NearYouMood m, String city) => switch (m) {
    NearYouMood.morning => Loc.alized.nu_morning_h(city),
    NearYouMood.afternoon => Loc.alized.nu_afternoon_h(city),
    NearYouMood.late => Loc.alized.nu_late_h(city),
    NearYouMood.evening => Loc.alized.nu_evening_h(city),
    NearYouMood.tomorrow => Loc.alized.nu_tomorrow_h(city),
    NearYouMood.rain => Loc.alized.nu_rain_h(city),
    NearYouMood.heat => Loc.alized.nu_heat_h(city),
    NearYouMood.cold => Loc.alized.nu_cold_h(city),
    NearYouMood.storm => Loc.alized.nu_storm_h(city),
  };

  /// "3 h 20 min", "3 h", "45 min".
  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0 && m > 0) return Loc.alized.nu_dur_hm(h, m);
    if (h > 0) return Loc.alized.nu_dur_h(h);
    return Loc.alized.nu_dur_m(m.clamp(0, 59));
  }

  /// The place's clock, in the phone's 12 or 24 hour style.
  static String clock(DateTime wall, {required bool use24}) =>
      DateFormat(use24 ? 'HH:mm' : 'h:mm a').format(wall);

  /// Sunrise, then sunset (tomorrow's once today is over).
  static (String, String) sunLines(
    WeatherSnapshot w,
    DateTime placeNow,
    NearYouMood mood, {
    required bool use24,
  }) {
    String t(DateTime d) => clock(d, use24: use24);
    final next =
        mood == NearYouMood.tomorrow || w.daylightLeft(placeNow) == null;
    final day = next ? (w.tomorrow ?? w.today) : w.today;
    return (
      Loc.alized.nu_sunrise_line(t(day.sunrise)),
      Loc.alized.nu_sunset_line(t(day.sunset)),
    );
  }

  static String condition(WeatherCondition c, {bool isDay = true}) =>
      switch (c) {
        WeatherCondition.sunny =>
          isDay ? Loc.alized.wx_sunny : Loc.alized.wx_clear,
        WeatherCondition.partlyCloudy => Loc.alized.wx_partly_cloudy,
        WeatherCondition.cloudy => Loc.alized.wx_cloudy,
        WeatherCondition.foggy => Loc.alized.wx_foggy,
        WeatherCondition.rainy => Loc.alized.wx_rainy,
        WeatherCondition.snowy => Loc.alized.wx_snowy,
        WeatherCondition.stormy => Loc.alized.wx_stormy,
      };

  /// One sentence on what kind of day it is, by the portal's weather rules.
  static String why(NearYouMood mood) => switch (mood) {
    NearYouMood.storm => Loc.alized.nu_why_storm,
    NearYouMood.rain => Loc.alized.nu_why_rain,
    NearYouMood.heat => Loc.alized.nu_why_heat,
    NearYouMood.cold => Loc.alized.nu_why_cold,
    _ => Loc.alized.nu_why_outdoor,
  };

  static String reason(PickReason r) => switch (r) {
    PickReason.rain => Loc.alized.pick_rain,
    PickReason.cold => Loc.alized.pick_cold,
    PickReason.heat => Loc.alized.pick_heat,
    PickReason.sunset => Loc.alized.pick_sunset,
    PickReason.fitsTime => Loc.alized.pick_fits_time,
    PickReason.interest => Loc.alized.pick_interest,
    PickReason.near => Loc.alized.pick_near,
  };

  /// "2 h" or "40 min", for "Updated 2 h ago".
  static String ago(Duration d) => d.inHours >= 1
      ? Loc.alized.nu_dur_h(d.inHours)
      : Loc.alized.nu_dur_m(d.inMinutes.clamp(1, 59));
}

/// The line-icon for each weather condition, day or night.
class WeatherGlyph {
  WeatherGlyph._();

  static IconData of(WeatherCondition c, {bool isDay = true}) => switch (c) {
    WeatherCondition.sunny =>
      isDay ? PhosphorIconsLight.sun : PhosphorIconsLight.moon,
    WeatherCondition.partlyCloudy =>
      isDay ? PhosphorIconsLight.cloudSun : PhosphorIconsLight.cloudMoon,
    WeatherCondition.cloudy => PhosphorIconsLight.cloud,
    WeatherCondition.foggy => PhosphorIconsLight.cloudFog,
    WeatherCondition.rainy => PhosphorIconsLight.cloudRain,
    WeatherCondition.snowy => PhosphorIconsLight.cloudSnow,
    WeatherCondition.stormy => PhosphorIconsLight.cloudLightning,
  };

  /// True to the sky, not the brand: a warm gold sun, grey cloud, blue rain.
  /// Used only where the icon stands alone as the point of the row (the
  /// current-weather glyph, the hourly strip); headings and labels stay in
  /// the brand's own colours.
  static Color colorOf(WeatherCondition c, {bool isDay = true}) => switch (c) {
    WeatherCondition.sunny =>
      isDay ? const Color(0xFFF5A623) : const Color(0xFF8E9BC4),
    WeatherCondition.partlyCloudy =>
      isDay ? const Color(0xFFEDA83B) : const Color(0xFF8E9BC4),
    WeatherCondition.cloudy => const Color(0xFF98A2AC),
    WeatherCondition.foggy => const Color(0xFFB7BDC3),
    WeatherCondition.rainy => const Color(0xFF5B8DBE),
    WeatherCondition.snowy => const Color(0xFF8FC3E8),
    WeatherCondition.stormy => const Color(0xFF6E6478),
  };
}
