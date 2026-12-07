import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/services/plan_untangle.dart';

/// How a Tanova option is flagged on the results screen.
enum PackageBadge { topPick, bestValue }

/// One of Tanova's generated trip options. luxsav.com builds five per search
/// (`SearchController@tanova`, packages 1..5); the traveller picks one and can
/// then edit it freely. It becomes a saved plan when they save it.
class TanovaOption {
  final int number;
  final PackageBadge? badge;
  final PlanStyle style;
  final TripPlan plan;

  const TanovaOption({
    required this.number,
    required this.badge,
    required this.style,
    required this.plan,
  });

  PlanQuote get quote => PricingService.current.quote(plan);
  double get total => quote.total;
  double get perPerson => quote.perPerson;

  /// Distinct activity kinds, as the result card shows them.
  List<String> get tags {
    final seen = <String>{};
    final out = <String>[];
    for (final i in plan.allItems) {
      final a = i.service;
      if (!a.isExperience || a.subtype == 'restaurant') continue;
      // The listing's own kind ("River", "Air"); else its sort, in words
      // ("day_trip" reads "Day trip").
      final raw = a.type.isNotEmpty ? a.type : a.subtype.replaceAll('_', ' ');
      if (raw.isEmpty) continue;
      final kind = raw[0].toUpperCase() + raw.substring(1);
      if (seen.add(kind)) out.add(kind);
    }
    return out.take(4).toList();
  }

  /// The experiences in it, in the order they happen (meals left out).
  List<ServiceItem> get highlights => [
    for (final d in plan.days)
      for (final i in d.sorted)
        if (i.service.isExperience && i.service.subtype != 'restaurant')
          i.service,
  ];

  /// What the stay and the experiences each come to, as Tanova priced them.
  double get stayCost => quote.lines
      .where((l) => l.kind == QuoteKind.stay)
      .fold(0, (s, l) => s + l.amount);
  double get experienceCost => quote.lines
      .where((l) => l.kind == QuoteKind.activity)
      .fold(0, (s, l) => s + l.amount);

  /// The real ratings of what is in it, put together: the average score over
  /// every review, and how many there are. Null when none has been reviewed.
  ServiceRating? get rating {
    var reviews = 0;
    var sum = 0.0;
    for (final s in [...highlights, for (final st in plan.stays) st.service]) {
      final r = s.rating;
      if (r == null || r.count == 0) continue;
      reviews += r.count;
      sum += r.score * r.count;
    }
    return reviews == 0 ? null : ServiceRating(sum / reviews, reviews);
  }
}

/// The names luxsav.com gives its five packages, in order, so the app and the
/// website call the same package the same thing.
const packageNames = [
  'The Signature Collection',
  'The Explorer',
  'Intimate Retreat',
  'Classic Highlights',
  'Slow Luxury',
];

/// Builds the five sample options Tanova would return for a search, and
/// re-plans one around what the traveller has locked. Deterministic so the
/// design build is stable; live data replaces this in Step 4.
class TanovaPlanner {
  TanovaPlanner._();

  static const int packageCount = 5;

  static const styles = [
    PlanStyle.balanced,
    PlanStyle.value,
    PlanStyle.adventure,
    PlanStyle.relaxed,
    PlanStyle.explorer,
  ];

  /// Whether the whole party can do [service] together: nobody under its
  /// minimum age, and a group size it accepts.
  static bool fits(ServiceItem service, Party party) =>
      party.size >= service.minPax &&
      party.size <= service.maxPax &&
      party.travellers.every(
        (t) => service.minAge == null || t.effectiveAge >= service.minAge!,
      );

  static List<ServiceItem> _activities(Destination d) => Catalogue.services(
    category: ServiceCategory.activity,
    destinationId: d.id,
  );

  static List<TanovaOption> build({
    required Destination destination,
    required int days,
    required Party party,
    required double budget,
    DateTime? start,
    PlanStyle? preferred,
  }) {
    final all = _activities(destination);
    final stays = Catalogue.services(
      category: ServiceCategory.stay,
      destinationId: destination.id,
    );
    final transport = Catalogue.services(
      category: ServiceCategory.transport,
      destinationId: destination.id,
    );
    final first = start ?? DateTime.now().add(const Duration(days: 30));
    final startDate = DateTime(first.year, first.month, first.day);
    final nights = days > 1 ? days - 1 : 0;

    // The traveller's preferred style (from what they told us about how they
    // like to travel) goes first and is the Top Pick.
    final order = [
      if (preferred != null) preferred,
      for (final s in styles)
        if (s != preferred) s,
    ];

    return [
      for (var n = 1; n <= packageCount; n++)
        () {
          final style = order[n - 1];
          final stay = nights == 0 || stays.isEmpty
              ? null
              : stays[(n - 1) % stays.length];
          var plan = TripPlan(
            id: PlanIds.next('plan-'),
            title:
                '${days == 1 ? '1 Day' : '$days Days'} ${destination.name} Explorer',
            destination: destination,
            startDate: startDate,
            party: party,
            days: _days(
              days: days,
              style: style,
              party: party,
              all: all,
              locked: List.generate(days, (_) => const []),
            ),
            stays: [
              if (stay != null)
                PlanStay(
                  service: stay,
                  rooms: party.suggestedRooms,
                  nights: nights,
                ),
            ],
            budget: budget,
            style: style,
          );
          // Getting about, chosen the way a stay is: what the style suggests.
          final byMode = _transportFor(style, transport);
          if (nights > 0 && byMode != null) {
            plan = PlanOps.setTransport(
              plan,
              byMode,
              days: style == PlanStyle.explorer ? 2 : days,
            );
          }
          return TanovaOption(
            number: n,
            badge: n == 1
                ? PackageBadge.topPick
                : style == PlanStyle.value
                ? PackageBadge.bestValue
                : null,
            style: style,
            plan: PlanUntangle.apply(
              PlanOps.trimToBudget(plan, cheaperStay: true),
            ),
          );
        }(),
    ];
  }

  /// Simple transfers for a lean trip, a car with a driver for an easy one, a
  /// car to drive for an adventurous one.
  static ServiceItem? _transportFor(PlanStyle style, List<ServiceItem> all) {
    final mode = switch (style) {
      PlanStyle.balanced || PlanStyle.value => TransportMode.transfer,
      PlanStyle.relaxed || PlanStyle.explorer => TransportMode.withDriver,
      PlanStyle.adventure => TransportMode.selfDrive,
    };
    // Prefer a hire car to "own transport", which is free and not a booking.
    final options = all.where((s) => s.transportMode == mode).toList()
      ..sort((a, b) => b.price.compareTo(a.price));
    return options.firstOrNull;
  }

  /// Re-plans everything the traveller hasn't locked, keeping locked
  /// activities where they are and the plan's style. [variation] changes which
  /// activities come up, so asking again gives something new.
  static TripPlan replan(TripPlan plan, {int variation = 1}) {
    final style = plan.style ?? PlanStyle.balanced;
    // Locked activities stay, and so does transport: it isn't what Tanova picks.
    final kept = [
      for (final d in plan.days)
        [
          for (final i in d.items)
            if (i.locked || !i.service.isExperience) i,
        ],
    ];
    // Ideas parked in the tray aren't offered again.
    final used = {for (final i in plan.unscheduled) i.service.id};
    final fresh = _days(
      days: plan.dayCount,
      style: style,
      party: plan.party,
      all: _activities(plan.destination),
      locked: kept,
      used: used,
      variation: variation,
    );
    return PlanOps.trimToBudget(
      plan.copyWith(
        style: style,
        days: [
          for (var d = 0; d < plan.days.length; d++)
            plan.days[d].copyWith(items: fresh[d].items),
        ],
      ),
    );
  }

  static int _hash(String s) =>
      s.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x7fffffff);

  static int _thrill(ServiceItem s) => s.thrill.rank;

  /// Puts the pool in the order this style wants to use it.
  static List<ServiceItem> _ranked(List<ServiceItem> pool, PlanStyle style) {
    final list = [...pool];
    int byHash(ServiceItem a, ServiceItem b) =>
        _hash(a.id).compareTo(_hash(b.id));
    switch (style) {
      case PlanStyle.balanced:
        list.sort(byHash);
      case PlanStyle.value:
        list.sort((a, b) {
          final c = a.price.compareTo(b.price);
          return c != 0 ? c : byHash(a, b);
        });
      case PlanStyle.adventure:
        list.sort((a, b) {
          final c = _thrill(b).compareTo(_thrill(a));
          return c != 0 ? c : byHash(a, b);
        });
      case PlanStyle.relaxed:
        list.sort((a, b) {
          final c = _thrill(a).compareTo(_thrill(b));
          return c != 0 ? c : byHash(a, b);
        });
      case PlanStyle.explorer:
        // Spread across kinds: one of each type before any repeats.
        final byType = <String, List<ServiceItem>>{};
        for (final s in list..sort(byHash)) {
          (byType[s.type] ??= []).add(s);
        }
        final mixed = <ServiceItem>[];
        for (var round = 0; mixed.length < list.length; round++) {
          for (final group in byType.values) {
            if (round < group.length) mixed.add(group[round]);
          }
        }
        return mixed;
    }
    return list;
  }

  /// The days of a plan. [locked] are items already on each day (kept as they
  /// are); the rest of each day is filled to suit [style].
  static List<PlanDay> _days({
    required int days,
    required PlanStyle style,
    required Party party,
    required List<ServiceItem> all,
    required List<List<PlanItem>> locked,
    Set<String> used = const {},
    int variation = 0,
  }) {
    var ranked = _ranked(all.where((s) => fits(s, party)).toList(), style);
    if (variation > 0 && ranked.isNotEmpty) {
      final shift = (variation * 3) % ranked.length;
      ranked = [...ranked.skip(shift), ...ranked.take(shift)];
    }
    final taken = {
      ...used,
      for (final l in locked)
        for (final i in l) i.service.id,
    };

    // The first unused activity whose usual time suits [slot].
    ServiceItem? pick(DaySlot slot) {
      for (final s in ranked) {
        if (taken.contains(s.id)) continue;
        final ok = switch (slot) {
          DaySlot.fullDay => s.slot == DaySlot.fullDay,
          DaySlot.evening => s.slot == DaySlot.evening,
          // Half-day things can move between morning and afternoon.
          _ =>
            s.slot == slot ||
                s.slot == DaySlot.morning ||
                s.slot == DaySlot.afternoon,
        };
        if (ok) return s;
      }
      return null;
    }

    // Adults do the thrilling thing; the children, and one adult with them,
    // do something gentle at the same time.
    List<PlanItem>? split(List<PlanItem> items) {
      for (final t in all) {
        if (taken.contains(t.id) ||
            t.minAge == null ||
            t.thrill == Thrill.easy ||
            t.slot == DaySlot.evening ||
            t.slot == DaySlot.fullDay) {
          continue;
        }
        final eligible = [
          for (final x in party.travellers)
            if (x.effectiveAge >= t.minAge!) x,
        ];
        if (eligible.length < 2 || eligible.length == party.size) continue;
        final goers = eligible.sublist(0, eligible.length - 1);
        if (goers.length < t.minPax || goers.length > t.maxPax) continue;
        final rest = [
          for (final x in party.travellers)
            if (!goers.contains(x)) x,
        ];
        for (final e in ranked) {
          if (taken.contains(e.id) ||
              e.id == t.id ||
              e.thrill != Thrill.easy ||
              e.slot == DaySlot.evening ||
              e.slot == DaySlot.fullDay ||
              rest.length < e.minPax ||
              rest.length > e.maxPax ||
              rest.any((x) => e.minAge != null && x.effectiveAge < e.minAge!)) {
            continue;
          }
          taken.addAll([t.id, e.id]);
          return [
            PlanItem.of(
              t,
              slot: DaySlot.morning,
              who: {for (final x in goers) x.id},
            ),
            PlanItem.of(
              e,
              slot: DaySlot.morning,
              who: {for (final x in rest) x.id},
            ),
          ];
        }
      }
      return null;
    }

    final canSplit =
        party.children > 0 &&
        style != PlanStyle.relaxed &&
        style != PlanStyle.value;
    var splitDone = false;

    final result = <PlanDay>[];
    for (var d = 0; d < days; d++) {
      final items = [...locked[d]];

      bool free(DaySlot slot) {
        if (items.any((i) => i.slot == DaySlot.fullDay)) return false;
        return slot == DaySlot.fullDay
            ? items.isEmpty
            : !items.any((i) => i.slot == slot);
      }

      void add(DaySlot slot) {
        if (!free(slot)) return;
        final s = pick(slot);
        if (s == null) return;
        taken.add(s.id);
        items.add(PlanItem.of(s, slot: slot));
      }

      final arrival = d == 0 && days > 1;
      final departure = d == days - 1 && days > 1;
      if (arrival) {
        add(DaySlot.evening);
      } else if (departure) {
        add(DaySlot.morning);
      } else if (style == PlanStyle.relaxed) {
        add(DaySlot.morning);
      } else if (d % 3 == 2 &&
          style != PlanStyle.value &&
          free(DaySlot.fullDay)) {
        // Every third day is a big day out.
        add(DaySlot.fullDay);
        if (items.isEmpty) {
          add(DaySlot.morning);
          add(DaySlot.afternoon);
        }
      } else {
        if (canSplit && !splitDone && free(DaySlot.morning)) {
          final pair = split(items);
          if (pair != null) {
            items.addAll(pair);
            splitDone = true;
          }
        }
        add(DaySlot.morning);
        add(DaySlot.afternoon);
        if (style == PlanStyle.explorer) add(DaySlot.evening);
      }
      result.add(PlanDay(items: items));
    }
    return result;
  }
}
