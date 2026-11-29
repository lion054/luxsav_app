import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/weather_service.dart';

/// The next thing on a booked day, and when to set off for it.
class LiveStop {
  const LiveStop({
    required this.item,
    required this.startMinutes,
    required this.endMinutes,
    required this.inProgress,
    required this.leave,
    required this.leaveByMinutes,
    this.rainPercent = 0,
  });

  final PlanItem item;
  final int startMinutes;
  final int endMinutes;

  /// It has already started and not yet ended.
  final bool inProgress;

  /// How the traveller gets there. Unknown when a position is missing.
  final TravelLeg leave;

  /// Start time, less the journey and a margin.
  final int leaveByMinutes;

  /// The rain chance during an outdoor stop when it is above the rule, else 0.
  final int rainPercent;

  bool get rainy => rainPercent > 0;
}

/// Where a booked trip stands today: what is next, what comes later, and
/// whether the day is over.
class LiveDay {
  const LiveDay({
    required this.plan,
    required this.dayIndex,
    required this.next,
    required this.later,
  });

  final TripPlan plan;
  final int dayIndex;

  /// Null when everything today is done.
  final LiveStop? next;
  final List<PlanItem> later;

  bool get done => next == null;

  /// The time to allow for getting ready and parking, on top of the journey.
  static const margin = 10;

  /// Today's state for [plan], or null when it is not booked or today is not
  /// one of its days. [me] is the traveller's position, when known: the
  /// journey is measured from there, else from the stop before, else it is
  /// only a margin.
  static LiveDay? of(
    TripPlan plan,
    DateTime placeNow, {
    GeoPoint? me,
    WeatherSnapshot? weather,
  }) {
    if (plan.status != PlanStatus.booked) return null;
    final today = DateTime.utc(placeNow.year, placeNow.month, placeNow.day);
    final start = DateTime.utc(
      plan.startDate.year,
      plan.startDate.month,
      plan.startDate.day,
    );
    final index = today.difference(start).inDays;
    if (index < 0 || index >= plan.dayCount) return null;

    final nowMin = DayPlanner.minutesOf(placeNow);
    final items = plan.days[index].sorted;
    int end(PlanItem i) => i.start + i.service.hours * 60;

    final upcoming = [
      for (final i in items)
        if (end(i) > nowMin) i,
    ];
    if (upcoming.isEmpty) {
      return LiveDay(plan: plan, dayIndex: index, next: null, later: const []);
    }

    final first = upcoming.first;
    final before = items.indexOf(first) - 1;
    final origin = me ?? (before >= 0 ? items[before].service.location : null);
    final leg = Travel.betweenStops(origin, first.service.location);
    final rain = weather == null || NearYouService.isIndoor(first.service)
        ? 0
        : DayPlanner.rainDuring(
            weather,
            plan.dateOf(index),
            first.start,
            end(first),
          );

    return LiveDay(
      plan: plan,
      dayIndex: index,
      next: LiveStop(
        item: first,
        startMinutes: first.start,
        endMinutes: end(first),
        inProgress: first.start <= nowMin,
        leave: leg,
        leaveByMinutes: first.start - leg.minutes - margin,
        rainPercent: rain > WeatherRules.rainyAbove ? rain : 0,
      ),
      later: upcoming.skip(1).take(2).toList(),
    );
  }
}
