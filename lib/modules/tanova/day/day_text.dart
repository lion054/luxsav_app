import 'package:flutter/material.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/today/near_you_text.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// The words for a planned day.
class DayText {
  DayText._();

  static String title(
    DayWhen when,
    bool tomorrow,
    String city, {
    DayTheme? theme,
  }) => theme != null
      ? (tomorrow
            ? Loc.alized.dp_title_theme_tom(occasion(theme), city)
            : Loc.alized.dp_title_theme(occasion(theme), city))
      : tomorrow
      ? switch (when) {
          DayWhen.rest => Loc.alized.dp_title_tom_rest(city),
          DayWhen.morning => Loc.alized.dp_title_tom_morning(city),
          DayWhen.afternoon => Loc.alized.dp_title_tom_afternoon(city),
          DayWhen.evening => Loc.alized.dp_title_tom_evening(city),
          DayWhen.fullDay => Loc.alized.dp_title_tom_full(city),
        }
      : switch (when) {
          DayWhen.rest => Loc.alized.dp_title_today_rest(city),
          DayWhen.morning => Loc.alized.dp_title_today_morning(city),
          DayWhen.afternoon => Loc.alized.dp_title_today_afternoon(city),
          DayWhen.evening => Loc.alized.dp_title_today_evening(city),
          DayWhen.fullDay => Loc.alized.dp_title_today_full(city),
        };

  static String occasion(DayTheme t) => switch (t) {
    DayTheme.nightOut => Loc.alized.dp_th_night_out,
    DayTheme.dinnerDate => Loc.alized.dp_th_dinner_date,
    DayTheme.picnic => Loc.alized.dp_th_picnic,
    DayTheme.event => Loc.alized.dp_th_event,
    DayTheme.familyDay => Loc.alized.dp_th_family,
    DayTheme.celebration => Loc.alized.dp_th_celebration,
    DayTheme.foodie => Loc.alized.dp_th_foodie,
  };

  static String occasionSub(DayTheme t) => switch (t) {
    DayTheme.nightOut => Loc.alized.dp_th_night_out_sub,
    DayTheme.dinnerDate => Loc.alized.dp_th_dinner_date_sub,
    DayTheme.picnic => Loc.alized.dp_th_picnic_sub,
    DayTheme.event => Loc.alized.dp_th_event_sub,
    DayTheme.familyDay => Loc.alized.dp_th_family_sub,
    DayTheme.celebration => Loc.alized.dp_th_celebration_sub,
    DayTheme.foodie => Loc.alized.dp_th_foodie_sub,
  };

  static IconData occasionIcon(DayTheme t) => switch (t) {
    DayTheme.nightOut => PhosphorIconsLight.moonStars,
    DayTheme.dinnerDate => PhosphorIconsLight.wine,
    DayTheme.picnic => PhosphorIconsLight.basket,
    DayTheme.event => PhosphorIconsLight.ticket,
    DayTheme.familyDay => PhosphorIconsLight.usersThree,
    DayTheme.celebration => PhosphorIconsLight.confetti,
    DayTheme.foodie => PhosphorIconsLight.forkKnife,
  };

  static String style(DayStyle s) => switch (s) {
    DayStyle.bestFit => Loc.alized.dp_style_best,
    DayStyle.easiest => Loc.alized.dp_style_easy,
    DayStyle.adventurous => Loc.alized.dp_style_adv,
  };

  static String when(DayWhen w, {required bool tomorrow}) => switch (w) {
    DayWhen.rest =>
      tomorrow ? Loc.alized.dp_when_anytime : Loc.alized.dp_when_now,
    DayWhen.morning => Loc.alized.dp_when_morning,
    DayWhen.afternoon => Loc.alized.dp_when_afternoon,
    DayWhen.evening => Loc.alized.dp_when_evening,
    DayWhen.fullDay => Loc.alized.dp_when_full,
  };

  /// "15:00" or "3:00 PM", as the phone is set.
  static String time(BuildContext context, int minutes) => NearYouText.clock(
    DateTime.utc(2000, 1, 1, minutes ~/ 60 % 24, minutes % 60),
    use24: MediaQuery.alwaysUse24HourFormatOf(context),
  );

  /// "3 h", "1 h 30 min", "45 min".
  static String length(int minutes) =>
      NearYouText.duration(Duration(minutes: minutes));
}
