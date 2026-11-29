import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/services/plan_validator.dart';
import 'package:luxsav_companion/services/pricing_service.dart';

enum FitKind {
  // Good
  fitsSlot,
  fillsDay,
  // Worth knowing
  alreadyInPlan,
  overBudget,
  // Problems
  clash,
  underAge,
  groupSize,
  vehicleTooSmall,
}

/// One short verdict on adding a service to a day, shown as a chip in the
/// "Add to this day" sheet: "Fits morning", "Not for Leo (12+)", …
class FitTag {
  final FitKind kind;

  /// The name involved: the other activity in a clash, or the traveller.
  final String? name;

  /// An age, a group size, or an amount over budget.
  final num? a;
  final num? b;
  final DaySlot? slot;

  const FitTag(this.kind, {this.name, this.a, this.b, this.slot});

  bool get isGood => kind == FitKind.fitsSlot || kind == FitKind.fillsDay;
  bool get isProblem => kind.index >= FitKind.clash.index;
}

/// Works out whether a service can go on a given day, for whom, and what to
/// suggest when it can't work for everyone.
class PlanFit {
  PlanFit._();

  /// Who should go by default: everyone, or — when someone is under the
  /// minimum age — only the people who can. Null means everyone.
  static Set<String>? defaultWho(TripPlan plan, ServiceItem service) {
    final min = service.minAge;
    if (min == null) return null;
    final eligible = [
      for (final t in plan.party.travellers)
        if (t.effectiveAge >= min) t.id,
    ];
    if (eligible.isEmpty || eligible.length == plan.party.size) return null;
    return eligible.toSet();
  }

  /// The smallest vehicle that seats [people], or the biggest there is.
  static Vehicle? defaultVehicle(ServiceItem service, int people) {
    final seated = service.vehicles.where((v) => v.capacity != null).toList()
      ..sort((a, b) => a.capacity!.compareTo(b.capacity!));
    if (seated.isEmpty) return service.vehicles.firstOrNull;
    return seated.where((v) => v.capacity! >= people).firstOrNull ??
        seated.last;
  }

  /// A ready-to-add item for [service].
  static PlanItem itemFor(
    TripPlan plan,
    ServiceItem service, {
    required DaySlot slot,
    Set<String>? who,
    bool auto = true,
  }) {
    final people = auto ? defaultWho(plan, service) : who;
    final count = people?.length ?? plan.party.size;
    return PlanItem.of(service, slot: slot, who: people).copyWith(
      vehicle: service.category == ServiceCategory.transport
          ? defaultVehicle(service, count)
          : null,
    );
  }

  /// Chips for adding [service] to [day] in [slot]. [who] null means the
  /// default group for that service.
  static List<FitTag> tags(
    TripPlan plan,
    ServiceItem service, {
    required int day,
    required DaySlot slot,
    Set<String>? who,
    bool auto = true,
  }) {
    final item = itemFor(plan, service, slot: slot, who: who, auto: auto);
    final next = PlanOps.addItem(plan, day, item);
    final tags = <FitTag>[];

    for (final issue in PlanValidator.validate(next)) {
      if (!issue.isError) continue;
      if (issue.itemId != item.id && issue.otherItemId != item.id) continue;
      switch (issue.code) {
        case IssueCode.overlap:
          final otherId = issue.itemId == item.id
              ? issue.otherItemId
              : issue.itemId;
          tags.add(
            FitTag(
              FitKind.clash,
              name: PlanOps.find(next, otherId!)?.service.name,
            ),
          );
        case IssueCode.belowMinAge:
          tags.add(
            FitTag(
              FitKind.underAge,
              name: next.party.label(issue.travellerId),
              a: issue.limit,
            ),
          );
        case IssueCode.aboveMaxPax || IssueCode.belowMinPax:
          tags.add(
            FitTag(FitKind.groupSize, a: service.minPax, b: service.maxPax),
          );
        case IssueCode.vehicleCapacity:
          tags.add(const FitTag(FitKind.vehicleTooSmall));
        default:
      }
    }

    final budget = plan.budget;
    if (budget != null) {
      final total = PricingService.current.quote(next).total;
      if (total > budget) {
        tags.add(FitTag(FitKind.overBudget, a: total - budget));
      }
    }
    if (plan.allItems.any((i) => i.service.id == service.id)) {
      tags.add(const FitTag(FitKind.alreadyInPlan));
    }
    if (!tags.any((t) => t.isProblem)) {
      tags.insert(
        0,
        service.isFullDay || slot == DaySlot.fullDay
            ? const FitTag(FitKind.fillsDay)
            : FitTag(FitKind.fitsSlot, slot: slot),
      );
    }

    // One chip per kind and name.
    final seen = <String>{};
    return [
      for (final t in tags)
        if (seen.add('${t.kind}${t.name}')) t,
    ];
  }
}
