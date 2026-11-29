import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/pricing_service.dart';

/// Errors stop a plan being booked; warnings only flag something worth a look.
enum IssueSeverity { error, warning }

enum IssueCode {
  // Errors
  noParticipants,
  belowMinAge,
  belowMinPax,
  aboveMaxPax,
  vehicleCapacity,
  overlap,
  // Warnings
  overBudget,
  longDay,
  nothingPlanned,
  emptyDay,
  stayGap,
}

/// One problem found in a plan. Screens turn the code into words, so the same
/// issue reads correctly in every language.
class PlanIssue {
  final IssueCode code;
  final int? dayIndex;
  final String? itemId;

  /// The other item, for an overlap.
  final String? otherItemId;
  final String? travellerId;

  /// The limit involved (minimum age, group size, seats, hours), or the amount
  /// over budget.
  final num? limit;

  /// What the plan actually has (people going, hours, nights uncovered).
  final num? actual;

  const PlanIssue(
    this.code, {
    this.dayIndex,
    this.itemId,
    this.otherItemId,
    this.travellerId,
    this.limit,
    this.actual,
  });

  IssueSeverity get severity => code.index <= IssueCode.overlap.index
      ? IssueSeverity.error
      : IssueSeverity.warning;

  bool get isError => severity == IssueSeverity.error;

  @override
  String toString() =>
      'PlanIssue($code day=$dayIndex item=$itemId traveller=$travellerId '
      'limit=$limit actual=$actual)';
}

class PlanValidator {
  PlanValidator._();

  /// A day of more than this many hours for one person gets a warning.
  static const int longDayHours = 10;

  static List<PlanIssue> validate(TripPlan plan, {PlanQuote? quote}) {
    final issues = <PlanIssue>[];
    final party = plan.party;

    for (var d = 0; d < plan.days.length; d++) {
      final day = plan.days[d];
      if (day.items.isEmpty) {
        issues.add(PlanIssue(IssueCode.emptyDay, dayIndex: d));
        continue;
      }
      for (final item in day.items) {
        issues.addAll(_checkItem(item, party, d));
      }
      issues.addAll(_overlaps(day, party, d));
      issues.addAll(_load(day, party, d));
    }

    issues.addAll(_stays(plan));

    final budget = plan.budget;
    if (budget != null) {
      final total = (quote ?? PricingService.current.quote(plan)).total;
      if (total > budget) {
        issues.add(
          PlanIssue(IssueCode.overBudget, limit: budget, actual: total),
        );
      }
    }
    return issues;
  }

  static bool hasErrors(List<PlanIssue> issues) => issues.any((i) => i.isError);

  static Iterable<PlanIssue> _checkItem(
    PlanItem item,
    Party party,
    int day,
  ) sync* {
    final people = item.participants(party);
    final s = item.service;

    if (people.isEmpty) {
      yield PlanIssue(IssueCode.noParticipants, dayIndex: day, itemId: item.id);
      return;
    }

    if (s.minAge != null) {
      for (final t in people) {
        if (t.effectiveAge < s.minAge!) {
          yield PlanIssue(
            IssueCode.belowMinAge,
            dayIndex: day,
            itemId: item.id,
            travellerId: t.id,
            limit: s.minAge,
            actual: t.effectiveAge,
          );
        }
      }
    }

    if (s.isExperience) {
      if (people.length < s.minPax) {
        yield PlanIssue(
          IssueCode.belowMinPax,
          dayIndex: day,
          itemId: item.id,
          limit: s.minPax,
          actual: people.length,
        );
      }
      if (people.length > s.maxPax) {
        yield PlanIssue(
          IssueCode.aboveMaxPax,
          dayIndex: day,
          itemId: item.id,
          limit: s.maxPax,
          actual: people.length,
        );
      }
    }

    final seats = item.vehicle?.capacity;
    if (s.category == ServiceCategory.transport &&
        seats != null &&
        people.length > seats) {
      yield PlanIssue(
        IssueCode.vehicleCapacity,
        dayIndex: day,
        itemId: item.id,
        limit: seats,
        actual: people.length,
      );
    }
  }

  /// Whether two things happen at once. When both have a set start time (a day
  /// out, planned to the half hour) it is the times that decide: back to back
  /// in the same part of the day is fine. Otherwise it is the part of the day.
  static bool _sameTime(PlanItem a, PlanItem b) {
    if (a.startMinutes != null && b.startMinutes != null) {
      final aEnd = a.start + a.service.hours * 60;
      final bEnd = b.start + b.service.hours * 60;
      return a.start < bEnd && b.start < aEnd;
    }
    return a.slot == b.slot ||
        a.slot == DaySlot.fullDay ||
        b.slot == DaySlot.fullDay;
  }

  /// The same person in two things at once. Transport supports the day rather
  /// than filling it, so it never counts; nor does a restaurant: a meal is
  /// fitted around the day, never a clash to fix or flag.
  static Iterable<PlanIssue> _overlaps(
    PlanDay day,
    Party party,
    int index,
  ) sync* {
    final items = [
      for (final i in day.sorted)
        if (i.service.isExperience && i.service.subtype != 'restaurant') i,
    ];
    for (var a = 0; a < items.length; a++) {
      for (var b = a + 1; b < items.length; b++) {
        if (!_sameTime(items[a], items[b])) continue;
        final second = items[b].participants(party).map((t) => t.id).toSet();
        for (final t in items[a].participants(party)) {
          if (second.contains(t.id)) {
            yield PlanIssue(
              IssueCode.overlap,
              dayIndex: index,
              itemId: items[a].id,
              otherItemId: items[b].id,
              travellerId: t.id,
            );
          }
        }
      }
    }
  }

  /// Too much in one day, and people with nothing to do while others are busy.
  static Iterable<PlanIssue> _load(PlanDay day, Party party, int index) sync* {
    final items = [
      for (final i in day.items)
        if (i.service.isExperience) i,
    ];
    if (items.isEmpty) return;

    for (final t in party.travellers) {
      final mine = [
        for (final i in items)
          if (i.participants(party).any((p) => p.id == t.id)) i,
      ];
      if (mine.isEmpty) {
        yield PlanIssue(
          IssueCode.nothingPlanned,
          dayIndex: index,
          travellerId: t.id,
        );
        continue;
      }
      final hours = mine.fold<int>(0, (s, i) => s + i.service.hours);
      if (mine.length > 1 && hours > longDayHours) {
        yield PlanIssue(
          IssueCode.longDay,
          dayIndex: index,
          travellerId: t.id,
          limit: longDayHours,
          actual: hours,
        );
      }
    }
  }

  /// Nights with nowhere to sleep.
  static Iterable<PlanIssue> _stays(TripPlan plan) sync* {
    if (plan.nights == 0) return;
    final covered = <int>{};
    for (final s in plan.stays) {
      for (var n = s.fromNight; n < s.fromNight + s.nights; n++) {
        covered.add(n);
      }
    }
    final missing = [
      for (var n = 0; n < plan.nights; n++)
        if (!covered.contains(n)) n,
    ];
    if (missing.isNotEmpty) {
      yield PlanIssue(IssueCode.stayGap, actual: missing.length);
    }
  }
}
