import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/services/weather_service.dart';

/// What the card leads with, from the place's clock and the weather. The
/// weather wins: rain, heat, cold and storms change the headline; otherwise it
/// is the time of day.
enum NearYouMood {
  morning,
  afternoon,
  late,
  evening,
  tomorrow,
  rain,
  heat,
  cold,
  storm,
}

/// Why a pick was chosen, shown as one short line under it.
enum PickReason { rain, cold, heat, sunset, fitsTime, interest, near }

class NearYouPick {
  const NearYouPick({
    required this.service,
    required this.reason,
    required this.score,
    this.distanceKm,
  });

  final ServiceItem service;
  final PickReason reason;
  final double score;

  /// Straight-line distance, only when both positions are known. Never quoted
  /// for a service whose position is approximate.
  final double? distanceKm;
}

/// The stretch of today (or tomorrow) still worth planning, in the place's
/// own wall-clock time.
class PlanWindow {
  const PlanWindow({
    required this.start,
    required this.end,
    required this.outdoorEnd,
    required this.tomorrow,
  });

  final DateTime start;

  /// Nothing should run past this (evening activities end by 22:00).
  final DateTime end;

  /// Outdoor things should finish by here: sunset less a margin.
  final DateTime outdoorEnd;

  /// The window is tomorrow's, because today is over.
  final bool tomorrow;

  Duration get length => end.difference(start);
}

class NearYouService {
  NearYouService._();

  /// After this the card plans tomorrow instead.
  static const tomorrowFromMinutes = 20 * 60 + 30;

  /// The time to get ready before anything starts.
  static const getReady = Duration(minutes: 30);
  static const sunsetMargin = Duration(minutes: 30);
  static const dayEndsHour = 22;

  static int _minutes(DateTime t) => t.hour * 60 + t.minute;

  /// Whether today is over and the card should plan tomorrow.
  static bool isTomorrow(WeatherSnapshot w, DateTime placeNow) =>
      _minutes(placeNow) >= tomorrowFromMinutes && w.tomorrow != null;

  /// The weather to plan against: today's, or tomorrow's once today is over
  /// (or when [tomorrow] says so).
  static DayWeather dayFor(
    WeatherSnapshot w,
    DateTime placeNow, {
    bool? tomorrow,
  }) => (tomorrow ?? isTomorrow(w, placeNow)) && w.tomorrow != null
      ? w.tomorrow!
      : w.today;

  static NearYouMood moodFor(WeatherSnapshot w, DateTime placeNow) {
    final tomorrow = isTomorrow(w, placeNow);
    final d = dayFor(w, placeNow);
    if (d.condition == WeatherCondition.stormy) return NearYouMood.storm;
    if (d.rainProb > WeatherRules.rainyAbove) return NearYouMood.rain;
    if (d.hiC > WeatherRules.hotAbove) return NearYouMood.heat;
    if (d.hiC < WeatherRules.coldBelow) return NearYouMood.cold;
    if (tomorrow) return NearYouMood.tomorrow;
    final m = _minutes(placeNow);
    if (m < 11 * 60 + 30) return NearYouMood.morning;
    if (m < 16 * 60) return NearYouMood.afternoon;
    final lateUntil = w.today.sunset.subtract(sunsetMargin);
    return placeNow.isBefore(lateUntil)
        ? NearYouMood.late
        : NearYouMood.evening;
  }

  /// From now (rounded up to the half hour, after time to get ready), or from
  /// 08:00 tomorrow.
  static PlanWindow windowFor(
    WeatherSnapshot w,
    DateTime placeNow, {
    bool? tomorrow,
  }) {
    final isNext = (tomorrow ?? isTomorrow(w, placeNow)) && w.tomorrow != null;
    final d = dayFor(w, placeNow, tomorrow: isNext);
    tomorrow = isNext;
    DateTime at(DateTime day, int h, [int m = 0]) =>
        DateTime.utc(day.year, day.month, day.day, h, m);

    var start = tomorrow ? at(d.date, 8) : placeNow.add(getReady);
    if (!tomorrow) {
      final over = start.minute % 30;
      if (over != 0 || start.second != 0) {
        start = DateTime.utc(
          start.year,
          start.month,
          start.day,
          start.hour,
          start.minute - over + 30,
        );
      }
    }
    return PlanWindow(
      start: start,
      end: at(d.date, dayEndsHour),
      outdoorEnd: d.sunset.subtract(sunsetMargin),
      tomorrow: tomorrow,
    );
  }

  static final _indoor = RegExp(
    r'museum|aquarium|histor|cultur|culinary|wine|theme park|entertainment|snow|gallery|library|cooking',
    caseSensitive: false,
  );
  static final _water = RegExp(
    r'water|beach|boat|cruise|river|swim|snorkel|diving|kayak|raft|marine|dhow|fishing|sundowner',
    caseSensitive: false,
  );

  /// The portal's indoor types, plus aquariums, entertainment and indoor snow.
  static bool isIndoor(ServiceItem s) =>
      s.subtype == 'restaurant' || _indoor.hasMatch('${s.type} ${s.name}');

  /// The portal's water types, plus boats, cruises and marine trips.
  static bool isWater(ServiceItem s) => _water.hasMatch('${s.type} ${s.name}');

  /// Every activity that fits [window] in [day]'s weather, best first, each with
  /// a reason. The card takes the top few; the day planner lays them out.
  static List<NearYouPick> scored({
    required Destination destination,
    required PlanWindow window,
    required DayWeather day,
    GeoPoint? from,
    Set<String> interests = const {},
  }) {
    final fit = day.fit;
    final patterns = [
      for (final i in interests)
        if (Catalogue.interestWords[i] case final w?)
          RegExp(w, caseSensitive: false),
    ];

    final scored = <NearYouPick>[];
    for (final s in Catalogue.services(
      category: ServiceCategory.activity,
      destinationId: destination.id,
    )) {
      if (s.hours <= 0) continue;
      final indoor = isIndoor(s);
      final water = isWater(s);
      final evening = s.slot == DaySlot.evening;

      // It has to fit in what is left of the day.
      final ends = window.start.add(Duration(hours: s.hours));
      final latest = indoor || evening ? window.end : window.outdoorEnd;
      if (ends.isAfter(latest)) continue;

      var score = 10.0;
      PickReason? reason;

      switch (fit) {
        case WeatherFit.indoor:
          if (indoor) {
            score += 40;
            reason =
                day.hiC < WeatherRules.coldBelow &&
                    day.rainProb <= WeatherRules.rainyAbove
                ? PickReason.cold
                : PickReason.rain;
          } else {
            score -= 30;
          }
        case WeatherFit.water:
          if (water) {
            score += 40;
            reason = PickReason.heat;
          }
        case WeatherFit.outdoor:
          if (!indoor) score += 10;
      }

      if (evening && !window.tomorrow) {
        final untilSunset = day.sunset.difference(window.start);
        if (untilSunset < const Duration(hours: 3)) {
          score += 25;
          reason ??= PickReason.sunset;
        }
      }

      final hits = patterns
          .where((p) => p.hasMatch('${s.name} ${s.type}'))
          .length;
      if (hits > 0) {
        score += 15.0 * hits.clamp(1, 2);
        reason ??= PickReason.interest;
      }

      double? km;
      if (from != null && s.location != null && !s.locationApprox) {
        km = from.distanceKm(s.location!);
        score -= (km * 1.5).clamp(0, 30);
        if (km < 5) reason ??= PickReason.near;
      }

      // Something that simply fits the time is still worth showing.
      score += 5;
      scored.add(
        NearYouPick(
          service: s,
          reason: reason ?? PickReason.fitsTime,
          score: score,
          distanceKm: km,
        ),
      );
    }

    scored.sort((a, b) {
      final c = b.score.compareTo(a.score);
      return c != 0 ? c : a.service.name.compareTo(b.service.name);
    });
    return scored;
  }

  /// Activities that suit this moment, best first, each with a reason.
  static List<NearYouPick> picks({
    required Destination destination,
    required WeatherSnapshot weather,
    required DateTime placeNow,
    GeoPoint? from,
    Set<String> interests = const {},
    int limit = 3,
    bool? tomorrow,
  }) {
    final scored = NearYouService.scored(
      destination: destination,
      window: windowFor(weather, placeNow, tomorrow: tomorrow),
      day: dayFor(weather, placeNow, tomorrow: tomorrow),
      from: from,
      interests: interests,
    );

    // A spread of kinds: one of each type first, then fill up.
    final out = <NearYouPick>[];
    final seen = <String>{};
    for (final p in scored) {
      if (out.length == limit) break;
      if (seen.add(p.service.type)) out.add(p);
    }
    for (final p in scored) {
      if (out.length == limit) break;
      if (!out.contains(p)) out.add(p);
    }
    return out;
  }

  /// The single best sunset/evening pick, if one fits — independent of the
  /// capped, spread-across-kinds list [picks] returns, so "Tonight" always
  /// finds the golden-hour activity when there is one, even if it wouldn't
  /// have survived that cut.
  static NearYouPick? sunsetPick({
    required Destination destination,
    required WeatherSnapshot weather,
    required DateTime placeNow,
    GeoPoint? from,
    Set<String> interests = const {},
  }) {
    final all = scored(
      destination: destination,
      window: windowFor(weather, placeNow),
      day: dayFor(weather, placeNow),
      from: from,
      interests: interests,
    );
    for (final p in all) {
      if (p.reason == PickReason.sunset) return p;
    }
    return null;
  }

  /// The picks for the card. If today has run down and fewer than two things
  /// still fit, it offers the best for tomorrow instead, and says so.
  static NearYouSuggestion suggest({
    required Destination destination,
    required WeatherSnapshot weather,
    required DateTime placeNow,
    GeoPoint? from,
    Set<String> interests = const {},
    int limit = 3,
  }) {
    final today = picks(
      destination: destination,
      weather: weather,
      placeNow: placeNow,
      from: from,
      interests: interests,
      limit: limit,
    );
    final planningTomorrow = isTomorrow(weather, placeNow);
    if (today.length >= 2 || planningTomorrow || weather.tomorrow == null) {
      return NearYouSuggestion(today, tomorrow: planningTomorrow);
    }
    return NearYouSuggestion(
      picks(
        destination: destination,
        weather: weather,
        placeNow: placeNow,
        from: from,
        interests: interests,
        limit: limit,
        tomorrow: true,
      ),
      tomorrow: true,
    );
  }
}

class NearYouSuggestion {
  const NearYouSuggestion(this.picks, {required this.tomorrow});

  final List<NearYouPick> picks;

  /// These are for tomorrow, not today.
  final bool tomorrow;
}
