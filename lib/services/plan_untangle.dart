import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/day_planner.dart';

/// Puts a day's experiences one after another when they would happen at the
/// same time for the same people: two two-hour activities both at 08:00
/// become 08:00 and 10:30, so the traveller sees a day that works, not a
/// clash to fix. Restaurants and transport are never moved (a meal is fitted
/// around the day, never a clash). Something that cannot fit before the day
/// ends stays where it was, and is still flagged.
class PlanUntangle {
  PlanUntangle._();

  /// Time to get from one thing to the next.
  static const gapMinutes = 30;

  /// A daytime experience moved later must still finish by this.
  static const dayEnd = 19 * 60;

  /// An evening one by this.
  static const eveningEnd = 23 * 60;

  static TripPlan apply(TripPlan plan) =>
      plan.copyWith(days: [for (final d in plan.days) day(d, plan.party)]);

  static PlanDay day(PlanDay d, Party party) {
    final experiences = [
      for (final i in d.sorted)
        if (i.service.isExperience && i.service.subtype != 'restaurant') i,
    ];
    if (experiences.length < 2) return d;
    // Earliest first; at the same time, the order the day already has.
    final order = {for (final (n, i) in experiences.indexed) i.id: n};
    experiences.sort((a, b) {
      final s = a.start.compareTo(b.start);
      return s != 0 ? s : order[a.id]!.compareTo(order[b.id]!);
    });

    var anyMoved = false;
    final placed = <(PlanItem, Set<String>)>[];
    final changed = <String, PlanItem>{};
    for (final item in experiences) {
      final who = {for (final t in item.participants(party)) t.id};
      final length = _length(item);
      var at = item.start;
      var moved = false;
      // Each move can land on the next thing, so look again until it's clear.
      for (var guard = 0; guard < placed.length + 1; guard++) {
        final hit = placed
            .where(
              (p) =>
                  p.$2.any(who.contains) &&
                  at < p.$1.start + _length(p.$1) &&
                  p.$1.start < at + length,
            )
            .firstOrNull;
        if (hit == null) break;
        at = _roundUp(hit.$1.start + _length(hit.$1) + gapMinutes);
        moved = true;
      }
      final end = item.slot == DaySlot.evening ? eveningEnd : dayEnd;
      if (moved && at + length > end) {
        at = item.start;
        moved = false;
      }
      final next = moved
          ? item.copyWith(
              startMinutes: at,
              slot: item.slot == DaySlot.fullDay
                  ? DaySlot.fullDay
                  : DayPlanner.slotAt(item.service, at),
            )
          // Pinned to its time, so back to back in one part of the day reads
          // as the times say, not as a clash of parts of the day.
          : item.startMinutes == null
          ? item.copyWith(startMinutes: item.start)
          : item;
      anyMoved = anyMoved || moved;
      placed.add((next, who));
      if (!identical(next, item)) changed[item.id] = next;
    }
    // A day with nothing to move is left exactly as it was.
    if (!anyMoved) return d;
    return d.copyWith(items: [for (final i in d.items) changed[i.id] ?? i]);
  }

  // An experience of unknown length is taken as an hour, so it is never
  // stacked on top of another.
  static int _length(PlanItem i) =>
      (i.service.hours < 1 ? 1 : i.service.hours) * 60;

  static int _roundUp(int minutes) => (minutes + 14) ~/ 15 * 15;
}
