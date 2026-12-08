import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/tsoka_planner_service.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';

enum TripType { multiDay, dayTrip }

/// A day-trip time window, matching the luxsav.com planner's options.
class DayWindow {
  final String id;
  final String start;
  final String end;
  const DayWindow(this.id, this.start, this.end);
}

/// State for Tanova's planning form.
///
/// Mirrors the luxsav.com planner so both send the same request:
/// trip type first, a LuxSav destination, 1–7 travellers, a budget for the
/// whole party, then a date range (multi-day) or one day plus a time window
/// (day trip). Ported from `luxsav_app` (Riverpod) to GetX.
class TanovaController extends GetxController {
  /// The luxsav.com planner caps parties at 7.
  static const int minTravellers = 1;
  static const int maxTravellers = Party.maxSize;

  /// luxsav.com rejects budgets under US$100.
  static const double minBudget = 100;

  /// Same windows as the website's day-trip chips.
  static const List<DayWindow> dayWindows = [
    DayWindow('morning', '07:00', '13:00'),
    DayWindow('afternoon', '12:00', '18:00'),
    DayWindow('full_day', '07:00', '19:00'),
  ];

  /// What the day-trip form offers: the website's three windows, plus an
  /// evening for the occasions that belong to one.
  static const List<DayWindow> searchWindows = [
    anyTime,
    ...dayWindows,
    DayWindow('evening', '17:00', '22:00'),
  ];

  /// No time in mind: every trip of the day is offered, whatever its length,
  /// and each is booked at its own time.
  static const anyTime = DayWindow('any', '07:00', '22:00');

  TripType tripType = TripType.multiDay;
  Destination? destination;
  String query = '';
  Party party = defaultParty();
  double budget = 1000;
  DateTimeRange? dateRange;
  DateTime? day;
  DayWindow? dayWindow = anyTime;

  /// What the day is for, if they picked an occasion (the same ones Plan my
  /// day offers). Null is "Anything".
  DayTheme? theme;
  bool isBuilding = false;

  /// The last search could not be built because the planner could not be
  /// reached. With the portal in use nothing is made up on the phone instead.
  bool searchFailed = false;

  List<Destination> get destinationResults {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return Catalogue.destinations
        .where(
          (d) =>
              d.name.toLowerCase().contains(q) ||
              d.country.toLowerCase().contains(q),
        )
        .toList();
  }

  /// Who is coming: whoever the traveller last said they are travelling with
  /// (Companions, or the party of their last booking), else what they said in
  /// the welcome questions.
  static Party defaultParty() =>
      AccountController.withAccountLead(_defaultParty());

  static Party _defaultParty() {
    final chosen = Get.isRegistered<TravellersController>()
        ? Get.find<TravellersController>().travellingWith
        : null;
    if (chosen != null) return chosen;
    final group = Get.isRegistered<AccountController>()
        ? Get.find<AccountController>().profile.group
        : null;
    Traveller child(String id, int age) =>
        Traveller(id: id, name: '', kind: TravellerKind.child, age: age);
    return switch (group) {
      'solo' => Party.adults(1),
      'couple' => Party.adults(2),
      'friends' => Party.adults(4),
      'family' => Party([
        ...Party.adults(2).travellers,
        child('c1', 8),
        child('c2', 5),
      ]),
      // One adult unless they said otherwise: priced and booked for one.
      _ => Party.adults(1),
    };
  }

  /// The style to lead with, from how the traveller likes to travel.
  static PlanStyle? get _preferredStyle {
    final pace = Get.isRegistered<AccountController>()
        ? Get.find<AccountController>().profile.pace
        : null;
    return switch (pace) {
      'relaxed' => PlanStyle.relaxed,
      'packed' => PlanStyle.adventure,
      _ => null,
    };
  }

  /// Head count, as the luxsav.com request sends it (`max_pax`, `pax`).
  int get travellers => party.size;

  bool get hasDates => tripType == TripType.multiDay
      ? dateRange != null
      : day != null && dayWindow != null;

  bool get canBuild => destination != null && hasDates;

  void setTripType(TripType type) {
    tripType = type;
    update();
  }

  void search(String value) {
    query = value;
    update();
  }

  void pickDestination(Destination d) {
    destination = d;
    query = '';
    update();
  }

  void clearDestination() {
    destination = null;
    query = '';
    update();
  }

  void setParty(Party value) {
    party = value;
    update();
  }

  void setBudget(double value) {
    budget = value < minBudget ? minBudget : value;
    update();
  }

  /// Set by [buildItineraries] when a live tsokaportal call succeeds. Once
  /// this is non-null, [buildPackages] returns it instead of building from
  /// the local catalogue — the "single switch between snapshot data and live
  /// luxsav.com" MERGE_PLAN.md's Step 4 calls for.
  List<TanovaOption>? _livePackages;

  int get _tripDays => tripType == TripType.multiDay
      // 12→15 Jan is 3 nights and 4 days: both ends count. Trips and Booking
      // already read a range this way.
      ? dateRange!.end.difference(dateRange!.start).inDays + 1
      : 1;

  /// The packages for this search: from tsokaportal when [TsokaTripService]
  /// is live and the last [buildItineraries] call reached it, otherwise the
  /// five built from the local catalogue.
  List<TanovaOption> buildPackages() {
    final live = _livePackages;
    if (live != null && live.isNotEmpty) return live;
    // Against the portal, only the portal's plans are shown.
    if (TsokaTripService.isLive) return const [];

    return TanovaPlanner.build(
      destination: destination!,
      days: _tripDays,
      party: party,
      budget: budget,
      start: tripType == TripType.multiDay ? dateRange!.start : day,
      preferred: _preferredStyle,
    );
  }

  /// Ready-made stay packages at this destination that fit inside the trip:
  /// no longer than its nights, and within the budget for the whole party.
  /// A package whose length the portal doesn't record can't be confirmed to
  /// fit, so it isn't offered. The longest come first, since they use the
  /// dates best, then the cheaper ones. They sit beside the generated
  /// options, so together a search shows eight to ten results.
  List<ServiceItem> fittingPackages() {
    final d = destination;
    if (d == null || tripType != TripType.multiDay || dateRange == null) {
      return const [];
    }
    final nights = _tripDays - 1;
    final perParty = travellers > 0 ? travellers : 1;
    final fit =
        Catalogue.services(
          category: ServiceCategory.package,
          destinationId: d.id,
        ).where((s) {
          final n = s.packageNights;
          if (n == null || n > nights) return false;
          return s.price <= 0 || budget <= 0 || s.price * perParty <= budget;
        }).toList();
    fit.sort((a, b) {
      final c = b.packageNights!.compareTo(a.packageNights!);
      return c != 0 ? c : a.price.compareTo(b.price);
    });
    return fit.take(TanovaPlanner.packageCount).toList();
  }

  /// The most results one search shows: the built options and the ready-made
  /// packages together.
  static const int maxResults = 10;

  /// The built options and the ready-made packages for the results page, at
  /// most [maxResults] between them. Five built options are always kept when
  /// there are that many; the live planner can return more, and they fill
  /// whatever room the packages leave.
  ({List<TanovaOption> built, List<ServiceItem> ready}) results() {
    final ready = fittingPackages();
    final built = buildPackages();
    final room = (maxResults - ready.length).clamp(
      TanovaPlanner.packageCount,
      maxResults,
    );
    return (built: built.take(room).toList(), ready: ready);
  }

  /// Day-trip options that fit the search (party, budget, time window), as
  /// `/api/search/daytrips` would return.
  List<ServiceItem> dayTripOptions() {
    final d = destination!;
    final perParty = travellers > 0 ? travellers : 1;
    // Like luxsav.com, the chosen window caps how long a trip can run: a
    // 07:00-13:00 morning fits six hours, a full day twelve.
    final window = dayWindow?.id == 'any' ? null : dayWindow;
    int? minutes(String hhmm) {
      final p = hhmm.split(':');
      return p.length == 2 ? int.parse(p[0]) * 60 + int.parse(p[1]) : null;
    }

    final from = window == null ? null : minutes(window.start);
    final to = window == null ? null : minutes(window.end);
    final windowHours = from != null && to != null && to > from
        ? (to - from) / 60
        : null;
    final options =
        Catalogue.services(
          category: ServiceCategory.activity,
          destinationId: d.id,
        ).where((s) {
          if (budget > 0 && s.price * perParty > budget) return false;
          final h = s.durationHours;
          if (h != null && (h < 5 || h >= 24)) return false;
          if (windowHours != null && h != null && h > windowHours) return false;
          // An occasion with a limit on thrill only takes what is known to fit.
          if (theme != null && !s.thrill.within(theme!.maxThrill)) {
            return false;
          }
          return true;
        }).toList();
    final t = theme;
    if (t == null) return options;
    // What suits the occasion comes first; the rest keep their order.
    final words = [
      for (final i in t.interests)
        if (Catalogue.interestWords[i] case final w?)
          RegExp(w, caseSensitive: false),
    ];
    int score(ServiceItem s) => words
        .where((p) => p.hasMatch('${s.name} ${s.type} ${s.description}'))
        .length;
    final ranked = [for (var i = 0; i < options.length; i++) (i, options[i])]
      ..sort((a, b) {
        final c = score(b.$2).compareTo(score(a.$2));
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final (_, s) in ranked) s];
  }

  /// Calls tsokaportal (via luxsav.com) when [TsokaTripService] is
  /// configured live; [buildPackages] then returns that result. On any
  /// failure — including "not live" — falls back to the local catalogue
  /// build, with the same short pause a live call would have taken, so the
  /// design build still shows the loading state.
  Future<void> buildItineraries() async {
    isBuilding = true;
    searchFailed = false;
    update();

    if (TsokaTripService.isLive) {
      // Day trips are searched when their results open; only a multi-day trip
      // is generated here.
      if (tripType == TripType.multiDay) {
        _livePackages = await TsokaTripService.generate(
          destination: destination!,
          days: _tripDays,
          party: party,
          budget: budget,
          start: dateRange!.start,
        );
        searchFailed = _livePackages == null;
      }
    } else {
      _livePackages = null;
      await Future.delayed(const Duration(milliseconds: 700));
    }

    isBuilding = false;
    update();
  }

  /// The day trips (and where to eat for the occasion) for this search: the
  /// portal's answer when it is in use, otherwise built from the local
  /// catalogue. Null when the portal could not be reached.
  Future<DayTripResult?> loadDayTrips() async {
    if (!TsokaTripService.isLive) {
      return DayTripResult(dayTripOptions(), mealRestaurants());
    }
    final w = dayWindow?.id == 'any' ? null : dayWindow;
    return TsokaPlannerService.dayTrips(
      destination: destination!,
      party: party,
      budget: budget,
      start: w?.start,
      end: w?.end,
      theme: theme,
    );
  }

  void setDateRange(DateTimeRange range) {
    dateRange = range;
    update();
  }

  void setDay(DateTime value) {
    day = value;
    update();
  }

  void setDayWindow(DayWindow window) {
    dayWindow = window;
    update();
  }

  /// Picks an occasion (or, with null, "Anything"). An occasion tends to
  /// belong to a time of day, so it sets the window to match.
  void setTheme(DayTheme? t) {
    theme = t == theme ? null : t;
    final id = switch (theme?.when) {
      DayWhen.morning => 'morning',
      DayWhen.afternoon => 'afternoon',
      DayWhen.evening => 'evening',
      DayWhen.fullDay => 'full_day',
      _ => null,
    };
    if (id != null) {
      dayWindow = searchWindows.firstWhere((w) => w.id == id);
    }
    update();
  }

  /// Where to eat for the occasion, if it includes a meal: LuxSav's own
  /// restaurants open at that meal, partners first.
  List<Restaurant> mealRestaurants() {
    final t = theme;
    final d = destination;
    if (t == null || t.meals.isEmpty || d == null) return const [];
    final found = <Restaurant>[];
    for (final meal in MealKind.values) {
      if (!t.meals.contains(meal)) continue;
      final start = DayPlanner.mealStarts[meal]!.first;
      for (final r in Catalogue.restaurantsFor(d.id)) {
        if (!found.contains(r) && r.isOpenDuring(start, start + 90)) {
          found.add(r);
        }
      }
    }
    // A different few each time, never the same list.
    found.shuffle(DayPlanner.rotation);
    return found.take(8).toList();
  }

  /// The request luxsav.com expects, in its own field names and formats.
  /// Budget is the exact total the traveller entered, for the whole party.
  Map<String, String> get platformRequest {
    final d = destination!;
    final platformDate = TsokaTripService.platformDate;
    if (tripType == TripType.multiDay) {
      return {
        'endpoint': 'POST /results',
        'place_id': '${d.id}',
        'place_name': '${d.name}, ${d.country}',
        'daterange':
            '${platformDate.format(dateRange!.start)} - ${platformDate.format(dateRange!.end)}',
        'max_pax': '$travellers',
        'budget': budget.round().toString(),
      };
    }
    return {
      'endpoint': 'GET /daytrips',
      'q': d.name,
      'pax': '$travellers',
      'budget': budget.round().toString(),
      'date': platformDate.format(day!),
      'start': dayWindow!.start,
      'end': dayWindow!.end,
    };
  }
}
