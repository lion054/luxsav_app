import 'dart:math' as math;

import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/services/weather_service.dart';

/// Which part of the day the traveller wants planned.
enum DayWhen {
  /// From now (or 08:00 tomorrow) to the end of the day.
  rest,
  morning,
  afternoon,
  evening,
  fullDay,
}

/// A meal the day can be built around.
enum MealKind { lunch, dinner }

/// What the day is for, beyond when it is. Each occasion leans the day
/// towards the right things (through the same interest words the rest of the
/// app scores with), can cap how physical it is, and can ask for a restaurant
/// for lunch, dinner or both.
enum DayTheme {
  nightOut(DayWhen.evening, {MealKind.dinner}, {'nightlife'}, Thrill.thrill),
  dinnerDate(DayWhen.evening, {MealKind.dinner}, {'romantic'}, Thrill.easy),
  picnic(DayWhen.afternoon, {MealKind.lunch}, {'picnic'}, Thrill.easy),
  event(DayWhen.rest, {}, {'event'}, Thrill.thrill),
  familyDay(DayWhen.fullDay, {MealKind.lunch}, {'family'}, Thrill.easy),
  celebration(
    DayWhen.evening,
    {MealKind.dinner},
    {'romantic', 'nightlife'},
    Thrill.moderate,
  ),
  foodie(
    DayWhen.rest,
    {MealKind.lunch, MealKind.dinner},
    {'food'},
    Thrill.thrill,
  );

  const DayTheme(this.when, this.meals, this.interests, this.maxThrill);

  /// The part of the day it usually happens in.
  final DayWhen when;
  final Set<MealKind> meals;

  /// Interest words (see `Catalogue.interestWords`) it leans towards.
  final Set<String> interests;

  /// The most thrilling thing it will include.
  final Thrill maxThrill;
}

/// How a day option leans, in the words the traveller sees.
enum DayStyle { bestFit, easiest, adventurous }

class DayRequest {
  const DayRequest({
    required this.destination,
    required this.party,
    this.tomorrow = false,
    this.when = DayWhen.rest,
    this.interests = const {},
    this.budget,
    this.from,
    this.title = '',
    this.theme,
  });

  final Destination destination;
  final Party party;
  final bool tomorrow;
  final DayWhen when;
  final Set<String> interests;

  /// For the whole party, in US dollars. Null for no limit.
  final double? budget;

  /// Where the traveller is, when known (for "nearest").
  final GeoPoint? from;
  final String title;

  /// The occasion, if the traveller picked one.
  final DayTheme? theme;

  DayRequest copyWith({bool? tomorrow, DayWhen? when, String? title}) =>
      DayRequest(
        destination: destination,
        party: party,
        tomorrow: tomorrow ?? this.tomorrow,
        when: when ?? this.when,
        interests: interests,
        budget: budget,
        from: from,
        title: title ?? this.title,
        theme: theme,
      );
}

/// One stop of a day option: the item, when it ends, how the traveller gets
/// there, and whether the weather is against it.
class DayStop {
  const DayStop({
    required this.item,
    required this.endMinutes,
    required this.rainPercent,
    required this.rainy,
    this.travelBefore,
  });

  final PlanItem item;
  final int endMinutes;

  /// The most rain chance during the stop.
  final int rainPercent;

  /// Outdoors, with more rain than the portal's rule allows.
  final bool rainy;

  /// From the stop before. Null for the first stop.
  final TravelLeg? travelBefore;

  int get startMinutes => item.start;
}

class DayOption {
  const DayOption({
    required this.style,
    required this.plan,
    required this.stops,
    required this.total,
    required this.travelMinutes,
  });

  final DayStyle style;
  final TripPlan plan;
  final List<DayStop> stops;

  /// For the whole party.
  final double total;
  final int travelMinutes;

  int get rainyStops => stops.where((s) => s.rainy).length;
  bool get hasUnknownTravel =>
      stops.any((s) => s.travelBefore != null && !s.travelBefore!.known);
}

/// Lays out one day from what fits the time left, the weather and the daylight.
/// Deterministic for a given input, so it can be tested and stays stable.
class DayPlanner {
  DayPlanner._();

  static const maxStops = 3;
  static const minWindow = Duration(minutes: 90);

  static int minutesOf(DateTime t) => t.hour * 60 + t.minute;

  /// The part of the day to plan, in the place's clock, or null when there is
  /// too little of it left.
  static PlanWindow? windowFor({
    required WeatherSnapshot weather,
    required DateTime placeNow,
    required DayWhen when,
    required bool tomorrow,
  }) {
    final useTomorrow = tomorrow && weather.tomorrow != null;
    final day = useTomorrow ? weather.tomorrow! : weather.today;
    DateTime at(int h, [int m = 0]) =>
        DateTime.utc(day.date.year, day.date.month, day.date.day, h, m);

    var (startH, endH) = switch (when) {
      DayWhen.rest => (8, NearYouService.dayEndsHour),
      DayWhen.morning => (7, 13),
      DayWhen.afternoon => (12, 18),
      DayWhen.evening => (17, NearYouService.dayEndsHour),
      DayWhen.fullDay => (7, 19),
    };
    var start = at(startH);
    final end = at(endH);

    if (!useTomorrow) {
      // Today: nothing can start before now, with time to get ready.
      final earliest = NearYouService.windowFor(
        weather,
        placeNow,
        tomorrow: false,
      ).start;
      if (when == DayWhen.rest || earliest.isAfter(start)) start = earliest;
    }

    final window = PlanWindow(
      start: start,
      end: end,
      outdoorEnd: day.sunset.subtract(NearYouService.sunsetMargin),
      tomorrow: useTomorrow,
    );
    return window.length >= minWindow ? window : null;
  }

  /// The most rain chance between [startMin] and [endMin] on [date].
  static int rainDuring(
    WeatherSnapshot weather,
    DateTime date,
    int startMin,
    int endMin,
  ) {
    var worst = 0;
    for (final h in weather.hours) {
      if (h.time.year != date.year ||
          h.time.month != date.month ||
          h.time.day != date.day) {
        continue;
      }
      final m = h.time.hour * 60;
      // The hour [m, m+60) overlaps the stop.
      if (m + 60 > startMin && m < endMin && h.rainProb > worst) {
        worst = h.rainProb;
      }
    }
    return worst;
  }

  /// Up to three options, one per style, that differ from each other. Empty
  /// when nothing fits.
  static List<DayOption> build(
    DayRequest request,
    WeatherSnapshot weather,
    DateTime placeNow,
  ) {
    final window = windowFor(
      weather: weather,
      placeNow: placeNow,
      when: request.when,
      tomorrow: request.tomorrow,
    );
    if (window == null) return const [];
    final day = request.tomorrow && weather.tomorrow != null
        ? weather.tomorrow!
        : weather.today;

    final theme = request.theme;
    final ranked = [
      for (final p in NearYouService.scored(
        destination: request.destination,
        window: window,
        day: day,
        from: request.from,
        interests: {...request.interests, ...?theme?.interests},
      ))
        if (TanovaPlanner.fits(p.service, request.party) &&
            (theme == null || p.service.thrill.within(theme.maxThrill)))
          p,
    ];
    final hasMeals =
        theme != null &&
        theme.meals.isNotEmpty &&
        Catalogue.restaurantsFor(request.destination.id).isNotEmpty;
    // A dinner date can be just dinner, so no activity is not the end of it.
    if (ranked.isEmpty && !hasMeals) return const [];

    // Where to eat, in a new order for each plan, so plans don't keep sending
    // everyone to the same few tables; the styles each take a different one
    // from this order.
    final eateries = hasMeals
        ? (Catalogue.restaurantsFor(request.destination.id)..shuffle(rotation))
        : const <Restaurant>[];

    final options = <DayOption>[];
    final seen = <String>{};
    for (final style in DayStyle.values) {
      // If a style lands on the same stops as an earlier one, skip the best
      // pick and try again, so the options differ.
      for (var skip = 0; skip < 4; skip++) {
        // Meals are anchors: they take their time first, and the activities
        // fit around them.
        final meals = hasMeals
            ? _meals(request, eateries, window, style, skip)
            : const <PlanItem>[];
        final services = ranked.isEmpty
            ? meals
            : _choose(
                ranked,
                style,
                window,
                day,
                skip,
                reserved: meals,
                limit: hasMeals
                    ? meals.length + (style == DayStyle.easiest ? 1 : 2)
                    : null,
              );
        if (services.isEmpty) break;
        final key = ([
          for (final s in services) s.service.id,
        ]..sort()).join('|');
        if (!seen.add(key)) continue;
        options.add(_option(request, weather, window, day, style, services));
        break;
      }
    }
    return options;
  }

  // Choosing and placing ------------------------------------------------------

  static bool _isEvening(ServiceItem s) => s.slot == DaySlot.evening;

  /// The slot a stop falls in when it starts at [start].
  static DaySlot slotAt(ServiceItem s, int start) => _slotFor(s, start);

  static DaySlot _slotFor(ServiceItem s, int start) {
    if (s.slot == DaySlot.fullDay) return DaySlot.fullDay;
    if (start < 12 * 60) return DaySlot.morning;
    if (start < 17 * 60) return DaySlot.afternoon;
    return DaySlot.evening;
  }

  static double _styleScore(NearYouPick p, DayStyle style) {
    final thrill = p.service.thrill.rank;
    return switch (style) {
      DayStyle.bestFit => p.score,
      DayStyle.easiest =>
        p.score - thrill * 15 - (p.service.hours > 4 ? 10 : 0),
      DayStyle.adventurous => p.score + thrill * 14,
    };
  }

  /// The stops for [style], placed in time and sorted.
  static List<PlanItem> _choose(
    List<NearYouPick> ranked,
    DayStyle style,
    PlanWindow window,
    DayWeather day,
    int skip, {
    int? limit,
    List<PlanItem> reserved = const [],
  }) {
    var pool =
        [
          for (final p in ranked)
            if (style != DayStyle.easiest ||
                (p.service.thrill == Thrill.easy &&
                    p.service.slot != DaySlot.fullDay))
              p,
        ]..sort((a, b) {
          final c = _styleScore(b, style).compareTo(_styleScore(a, style));
          return c != 0 ? c : a.service.name.compareTo(b.service.name);
        });
    if (skip > 0) pool = pool.skip(skip).toList();

    limit ??= style == DayStyle.easiest ? 2 : maxStops;
    final chosen = <PlanItem>[...reserved];

    void tryAll({required bool distinctTypes}) {
      final types = {for (final i in chosen) i.service.type};
      for (final p in pool) {
        if (chosen.length == limit) return;
        final s = p.service;
        if (chosen.any((i) => i.service.id == s.id)) continue;
        if (distinctTypes && types.contains(s.type)) continue;
        final at = _place(s, chosen, window, day, style);
        if (at == null) continue;
        chosen.add(
          PlanItem.of(s, slot: _slotFor(s, at)).copyWith(startMinutes: at),
        );
        types.add(s.type);
      }
    }

    tryAll(distinctTypes: true);
    tryAll(distinctTypes: false);
    return chosen..sort((a, b) => a.start.compareTo(b.start));
  }

  /// When a meal can start, best first.
  static const mealStarts = {
    MealKind.lunch: [12 * 60 + 30, 12 * 60, 13 * 60, 13 * 60 + 30],
    MealKind.dinner: [19 * 60, 19 * 60 + 30, 18 * 60 + 30, 20 * 60],
  };

  /// Meals take two hours, unhurried.
  static const mealMinutes = 120;

  /// The restaurant stops the occasion asks for: a table that is open for the
  /// meal, fits the budget, and doesn't clash with the other stops. Each style
  /// leans differently, so the three options don't all eat in the same place.
  /// The order restaurants are tried in; tests seed it.
  static math.Random rotation = math.Random();

  static List<PlanItem> _meals(
    DayRequest request,
    List<Restaurant> everyone,
    PlanWindow window,
    DayStyle style,
    int skip,
  ) {
    final theme = request.theme;
    if (theme == null) return const [];
    final wStart = minutesOf(window.start);
    final wEnd = minutesOf(window.end);
    final budget = request.budget;
    final perMeal = budget == null || theme.meals.isEmpty
        ? null
        : budget * 0.4 / theme.meals.length / request.party.size;

    final out = <PlanItem>[];
    final used = <int>{};
    for (final meal in MealKind.values) {
      if (!theme.meals.contains(meal)) continue;
      for (final t in mealStarts[meal]!) {
        if (t < wStart || t + mealMinutes > wEnd) continue;
        var pool = [
          for (final r in everyone)
            if (!used.contains(r.id) && r.isOpenDuring(t, t + 90)) r,
        ];
        if (pool.isEmpty) continue;
        if (perMeal != null) {
          final fitting = [
            for (final r in pool)
              if (r.priceEstimate == null || r.priceEstimate! <= perMeal) r,
          ];
          if (fitting.isNotEmpty) pool = fitting;
        }
        // The pool keeps the shuffled order; the easiest style still leans
        // to the cheapest it knows a price for.
        if (style == DayStyle.easiest) {
          pool = [
            for (final r in pool)
              if (r.priceEstimate != null) r,
          ]..sort((a, b) => a.priceEstimate!.compareTo(b.priceEstimate!));
          pool.addAll(
            everyone.where(
              (r) =>
                  r.priceEstimate == null &&
                  !used.contains(r.id) &&
                  r.isOpenDuring(t, t + 90),
            ),
          );
        }
        final offset = (style == DayStyle.adventurous ? 1 : 0) + skip;
        final pick = pool[offset % pool.length];
        used.add(pick.id);
        final stop = pick.asStop;
        out.add(
          PlanItem.of(stop, slot: _slotFor(stop, t)).copyWith(startMinutes: t),
        );
        break;
      }
    }
    return out;
  }

  /// A start time for [s] that fits the window, the daylight and the stops
  /// already chosen (with travel between them), or null.
  static int? _place(
    ServiceItem s,
    List<PlanItem> placed,
    PlanWindow window,
    DayWeather day,
    DayStyle style,
  ) {
    final dur = s.hours * 60;
    final wStart = minutesOf(window.start);
    final wEnd = minutesOf(window.end);
    final untilSunset = minutesOf(window.outdoorEnd);
    final indoor = NearYouService.isIndoor(s);
    final limit = indoor || _isEvening(s) ? wEnd : untilSunset.clamp(0, wEnd);
    // Easiest keeps a longer pause between things.
    final pause = style == DayStyle.easiest ? 30 : 0;

    bool free(int t) {
      for (final p in placed) {
        final need =
            Travel.betweenStops(p.service.location, s.location).minutes + pause;
        final pEnd = p.start + p.service.hours * 60;
        if (t < pEnd + need && t + dur + need > p.start) return false;
      }
      return true;
    }

    bool inside(int t) => t >= wStart && t + dur <= limit;

    if (_isEvening(s)) {
      final usual = s.startMinutes;
      return inside(usual) && free(usual) ? usual : null;
    }
    final usual = s.startMinutes;
    if (inside(usual) && free(usual)) return usual;
    for (var t = wStart; t + dur <= limit; t += 30) {
      if (free(t)) return t;
    }
    return null;
  }

  /// The best indoor activity to put where [item] is, at the same time, or
  /// null when none fits (not already in the plan, doable by the whole party,
  /// and finished by 22:00).
  static ServiceItem? indoorAlternative({
    required TripPlan plan,
    required PlanItem item,
    required WeatherSnapshot weather,
  }) {
    final date = plan.startDate;
    final day = weather.days.firstWhere(
      (d) =>
          d.date.year == date.year &&
          d.date.month == date.month &&
          d.date.day == date.day,
      orElse: () => weather.today,
    );
    DateTime at(int minutes) => DateTime.utc(
      date.year,
      date.month,
      date.day,
      minutes ~/ 60,
      minutes % 60,
    );
    final window = PlanWindow(
      start: at(item.start),
      end: at(NearYouService.dayEndsHour * 60),
      outdoorEnd: day.sunset.subtract(NearYouService.sunsetMargin),
      tomorrow: false,
    );
    final inPlan = {for (final i in plan.allItems) i.service.id};
    for (final p in NearYouService.scored(
      destination: plan.destination,
      window: window,
      day: day,
    )) {
      final s = p.service;
      if (inPlan.contains(s.id) ||
          !NearYouService.isIndoor(s) ||
          !TanovaPlanner.fits(s, plan.party)) {
        continue;
      }
      return s;
    }
    return null;
  }

  // Building the option -------------------------------------------------------

  static DayOption _option(
    DayRequest request,
    WeatherSnapshot weather,
    PlanWindow window,
    DayWeather day,
    DayStyle style,
    List<PlanItem> items,
  ) {
    final date = DateTime(day.date.year, day.date.month, day.date.day);
    var plan = _plan(request, date, style, items);

    // Over budget: let the dearest stop go, keeping at least one.
    final budget = request.budget;
    if (budget != null) {
      while (plan.itemCount > 1 &&
          PricingService.current.quote(plan).total > budget) {
        final dearest = plan.days.first.items.reduce(
          (a, b) => a.service.price >= b.service.price ? a : b,
        );
        plan = PlanOps.removeItem(plan, dearest.id);
      }
    }
    return describe(plan, weather, style: style);
  }

  static TripPlan _plan(
    DayRequest request,
    DateTime date,
    DayStyle style,
    List<PlanItem> items,
  ) => TripPlan(
    id: PlanIds.next('plan-'),
    title: request.title,
    destination: request.destination,
    startDate: date,
    party: request.party,
    days: [PlanDay(items: items)],
    budget: request.budget,
    style: switch (style) {
      DayStyle.bestFit => PlanStyle.balanced,
      DayStyle.easiest => PlanStyle.relaxed,
      DayStyle.adventurous => PlanStyle.adventure,
    },
  );

  /// A day option from stops someone else chose (the portal's planner): the
  /// same plan, travel and total as one built here, without choosing again.
  static DayOption fromStops(
    DayRequest request,
    WeatherSnapshot? weather,
    DateTime date,
    DayStyle style,
    List<PlanItem> items,
  ) => describe(_plan(request, date, style, items), weather, style: style);

  /// The stops, travel and total of a one-day plan (also used after edits).
  static DayOption describe(
    TripPlan plan,
    WeatherSnapshot? weather, {
    DayStyle style = DayStyle.bestFit,
  }) {
    final items = plan.days.first.sorted;
    final stops = <DayStop>[];
    var travel = 0;
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      final leg = i == 0
          ? null
          : Travel.betweenStops(
              items[i - 1].service.location,
              it.service.location,
            );
      if (leg != null) travel += leg.minutes;
      final end = it.start + it.service.hours * 60;
      final rain = weather == null
          ? 0
          : rainDuring(weather, plan.startDate, it.start, end);
      stops.add(
        DayStop(
          item: it,
          endMinutes: end,
          rainPercent: rain,
          rainy:
              !NearYouService.isIndoor(it.service) &&
              rain > WeatherRules.rainyAbove,
          travelBefore: leg,
        ),
      );
    }
    return DayOption(
      style: style,
      plan: plan,
      stops: stops,
      total: PricingService.current.quote(plan).total,
      travelMinutes: travel,
    );
  }
}
