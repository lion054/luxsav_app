import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/widgets/addon_tile.dart';

/// Dummy child-rate rules for the template. Real rates are age-banded per
/// supplier and come from the platform; this is the one place to change.
class PricingRules {
  PricingRules._();

  /// Younger than this travels free.
  static const int freeUnderAge = 3;

  /// Younger than this pays [childFactor] of the adult price.
  static const int childUnderAge = 12;
  static const double childFactor = 0.5;

  static double ageFactor(Traveller t) {
    final age = t.effectiveAge;
    if (age < freeUnderAge) return 0;
    if (age < childUnderAge) return childFactor;
    return 1;
  }

  /// How many adult prices a party pays: two adults and a 9-year-old is 2.5.
  static double partyFactor(Party party) =>
      party.travellers.fold(0.0, (sum, t) => sum + ageFactor(t));
}

enum QuoteKind { activity, transport, stay }

/// One line of a quote, with how it splits between travellers.
class QuoteLine {
  final QuoteKind kind;
  final String label;
  final double amount;

  /// Which day it belongs to; null for stays, which span days.
  final int? dayIndex;
  final String? itemId;

  /// What each traveller pays towards this line; adds up to [amount].
  final Map<String, double> byTraveller;

  const QuoteLine({
    required this.kind,
    required this.label,
    required this.amount,
    required this.byTraveller,
    this.dayIndex,
    this.itemId,
  });
}

class PlanQuote {
  final List<QuoteLine> lines;
  final int partySize;

  const PlanQuote(this.lines, this.partySize);

  double get total => lines.fold(0, (s, l) => s + l.amount);

  double get perPerson => partySize > 0 ? total / partySize : total;

  double byKind(QuoteKind kind) =>
      lines.where((l) => l.kind == kind).fold(0, (s, l) => s + l.amount);

  double forDay(int dayIndex) => lines
      .where((l) => l.dayIndex == dayIndex)
      .fold(0, (s, l) => s + l.amount);

  /// What one traveller pays for the items on one day.
  double forDayTraveller(int dayIndex, String id) => lines
      .where((l) => l.dayIndex == dayIndex)
      .fold(0, (s, l) => s + (l.byTraveller[id] ?? 0));

  /// What one traveller pays across the whole plan: their own activities plus
  /// their share of shared costs (stays, transport).
  double forTraveller(String id) =>
      lines.fold(0, (s, l) => s + (l.byTraveller[id] ?? 0));

  /// What one traveller pays for one activity (zero if they are not on it).
  double forItemTraveller(String itemId, String id) => lines
      .where((l) => l.itemId == itemId)
      .fold(0, (s, l) => s + (l.byTraveller[id] ?? 0));

  double forItem(String itemId) =>
      lines.where((l) => l.itemId == itemId).fold(0, (s, l) => s + l.amount);
}

/// The single place a plan's price is worked out. The template computes it
/// locally; with live data an API-backed implementation replaces
/// [PricingService.current] and no screen changes.
abstract class PricingService {
  static PricingService current = LocalPricingService();

  PlanQuote quote(TripPlan plan);

  /// What [item] costs for the people doing it.
  double itemPrice(PlanItem item, Party party);
}

class LocalPricingService implements PricingService {
  @override
  PlanQuote quote(TripPlan plan) {
    final party = plan.party;
    final lines = <QuoteLine>[];

    for (var d = 0; d < plan.days.length; d++) {
      for (final item in plan.days[d].sorted) {
        lines.add(_itemLine(item, party, d));
      }
    }
    for (final stay in plan.stays) {
      final amount = stay.nightly * stay.rooms * stay.nights;
      lines.add(
        QuoteLine(
          kind: QuoteKind.stay,
          label: stay.service.name,
          amount: amount,
          byTraveller: _even(amount, party.travellers),
        ),
      );
    }
    for (final t in plan.transports) {
      lines.add(
        QuoteLine(
          kind: QuoteKind.transport,
          label: t.service.name,
          amount: t.cost,
          byTraveller: _even(t.cost, party.travellers),
        ),
      );
    }
    return PlanQuote(lines, party.size);
  }

  QuoteLine _itemLine(PlanItem item, Party party, int dayIndex) {
    final people = item.participants(party);
    final service = item.service;

    if (service.category == ServiceCategory.transport) {
      final amount = people.isEmpty
          ? 0.0
          : service.price + (item.vehicle?.extra ?? 0);
      return QuoteLine(
        kind: QuoteKind.transport,
        label: service.name,
        amount: amount,
        dayIndex: dayIndex,
        itemId: item.id,
        byTraveller: _even(amount, people),
      );
    }

    // Activities and packages are priced per person, by age: a child pays the
    // experience's own child price when it has one. Add-ons are charged for
    // each guest, or once and shared.
    final once = item.addons
        .where((a) => !a.perPerson)
        .fold(0.0, (s, a) => s + a.price);
    // A per-person add-on taken by only some of the party is shared by all.
    final each =
        item.addons
            .where((a) => a.perPerson)
            .fold(
              0.0,
              (s, a) =>
                  s +
                  a.price * AddonChoice.takers(a, people.length, item.extraQty),
            ) /
        (people.isEmpty ? 1 : people.length);
    final shares = {
      for (final t in people)
        t.id:
            (service.childPrice != null &&
                    PricingRules.ageFactor(t) > 0 &&
                    PricingRules.ageFactor(t) < 1
                ? service.childPrice!
                : service.price * PricingRules.ageFactor(t)) +
            each +
            once / people.length,
    };
    return QuoteLine(
      kind: QuoteKind.activity,
      label: service.name,
      amount: shares.values.fold(0, (s, v) => s + v),
      dayIndex: dayIndex,
      itemId: item.id,
      byTraveller: shares,
    );
  }

  @override
  double itemPrice(PlanItem item, Party party) =>
      _itemLine(item, party, 0).amount;

  static Map<String, double> _even(double amount, List<Traveller> people) => {
    if (people.isNotEmpty)
      for (final t in people) t.id: amount / people.length,
  };
}
