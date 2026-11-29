import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/pricing_service.dart';

/// Every way a plan can be edited, as pure functions: a plan in, a new plan
/// out. The editor's controller wraps these with undo, and the "Add to trip"
/// sheets call them directly, so a plan changes the same way everywhere.
class PlanOps {
  PlanOps._();

  static PlanItem? find(TripPlan p, String id) {
    for (final i in p.allItems) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Which day an item is on, or null when it is unscheduled (or missing).
  static int? dayOf(TripPlan p, String id) {
    for (var d = 0; d < p.days.length; d++) {
      if (p.days[d].items.any((i) => i.id == id)) return d;
    }
    return null;
  }

  static TripPlan _mapItems(TripPlan p, PlanItem Function(PlanItem) f) =>
      p.copyWith(
        days: [
          for (final d in p.days)
            d.copyWith(items: [for (final i in d.items) f(i)]),
        ],
        unscheduled: [for (final i in p.unscheduled) f(i)],
      );

  // Items

  static TripPlan addItem(TripPlan p, int day, PlanItem item) => p.copyWith(
    days: [
      for (var d = 0; d < p.days.length; d++)
        d == day
            ? p.days[d].copyWith(items: [...p.days[d].items, item])
            : p.days[d],
    ],
  );

  static TripPlan addUnscheduled(TripPlan p, PlanItem item) =>
      p.copyWith(unscheduled: [...p.unscheduled, item]);

  static TripPlan removeItem(TripPlan p, String id) => p.copyWith(
    days: [
      for (final d in p.days)
        d.copyWith(
          items: [
            for (final i in d.items)
              if (i.id != id) i,
          ],
        ),
    ],
    unscheduled: [
      for (final i in p.unscheduled)
        if (i.id != id) i,
    ],
  );

  static TripPlan updateItem(
    TripPlan p,
    String id,
    PlanItem Function(PlanItem) change,
  ) => _mapItems(p, (i) => i.id == id ? change(i) : i);

  /// Puts an item on [toDay] in [slot], or in the unscheduled tray when
  /// [toDay] is null.
  static TripPlan moveItem(TripPlan p, String id, {int? toDay, DaySlot? slot}) {
    final item = find(p, id);
    if (item == null) return p;
    final without = removeItem(p, id);
    if (toDay == null) return addUnscheduled(without, item);
    return addItem(
      without,
      toDay.clamp(0, p.days.length - 1),
      item.copyWith(slot: slot ?? item.slot),
    );
  }

  // People

  /// Everyone is "everyone" again once every traveller is ticked, so a
  /// traveller added later joins that activity too.
  static Set<String>? normalizeWho(Set<String>? who, Party party) =>
      who != null && who.containsAll(party.ids) ? null : who;

  /// Changes who is travelling. Anyone who left is taken off their activities;
  /// activities that were for everyone stay for everyone, so newcomers join.
  static TripPlan setParty(TripPlan p, Party party) {
    final keep = party.ids.toSet();
    final oldRooms = p.party.suggestedRooms;
    PlanItem fix(PlanItem i) {
      var who = normalizeWho(i.who, p.party);
      if (who != null) who = who.intersection(keep);
      return i.copyWith(who: who);
    }

    return _mapItems(p, fix).copyWith(
      party: party,
      stays: [
        for (final s in p.stays)
          s.rooms == oldRooms ? s.copyWith(rooms: party.suggestedRooms) : s,
      ],
      // A bigger party may need a bigger vehicle.
      transports: [
        for (final t in p.transports)
          t.vehicle == null || (t.vehicle!.capacity ?? 99) >= party.size
              ? t
              : t.copyWith(vehicle: _defaultVehicle(t.service, party.size)),
      ],
    );
  }

  // Days

  /// Adding or removing a day moves the last stay with it, so the nights
  /// still add up.
  static TripPlan _withDays(
    TripPlan p,
    List<PlanDay> days, {
    List<PlanItem>? extra,
  }) {
    final oldNights = p.nights;
    final next = p.copyWith(
      days: days,
      unscheduled: extra == null ? null : [...p.unscheduled, ...extra],
    );
    // Transport covering the whole trip keeps covering it; the rest is
    // trimmed to the days that remain.
    final oldDays = p.days.length;
    final withTransport = next.transports.isEmpty
        ? next
        : next.copyWith(
            transports: [
              for (final t in next.transports)
                if (t.perTrip)
                  t
                else
                  t.copyWith(
                    days: (t.days == oldDays ? days.length : t.days).clamp(
                      1,
                      days.length,
                    ),
                  ),
            ],
          );
    final diff = withTransport.nights - oldNights;
    if (diff == 0 || withTransport.stays.isEmpty) return withTransport;

    final stays = [...withTransport.stays];
    if (diff > 0) {
      final last = stays.length - 1;
      stays[last] = stays[last].copyWith(nights: stays[last].nights + diff);
    } else {
      var remaining = -diff;
      for (var i = stays.length - 1; i >= 0 && remaining > 0; i--) {
        final cut = remaining < stays[i].nights ? remaining : stays[i].nights;
        stays[i] = stays[i].copyWith(nights: stays[i].nights - cut);
        remaining -= cut;
      }
      stays.removeWhere((s) => s.nights <= 0);
    }
    return withTransport.copyWith(stays: stays);
  }

  /// A new empty day after day [after] (default: at the end).
  static TripPlan addDay(TripPlan p, {int? after}) {
    final at = ((after ?? p.days.length - 1) + 1).clamp(0, p.days.length);
    return _withDays(p, [
      ...p.days.take(at),
      const PlanDay(),
      ...p.days.skip(at),
    ]);
  }

  /// Removes a day. Its activities go to the unscheduled tray, not the bin.
  static TripPlan removeDay(TripPlan p, int index) {
    if (p.days.length <= 1 || index < 0 || index >= p.days.length) return p;
    return _withDays(p, [
      for (var d = 0; d < p.days.length; d++)
        if (d != index) p.days[d],
    ], extra: p.days[index].items);
  }

  /// Empties a day; its activities go to the unscheduled tray.
  static TripPlan clearDay(TripPlan p, int index) => p.copyWith(
    days: [
      for (var d = 0; d < p.days.length; d++)
        d == index ? const PlanDay() : p.days[d],
    ],
    unscheduled: [...p.unscheduled, ...p.days[index].items],
  );

  /// A copy of a day, inserted right after it.
  static TripPlan copyDay(TripPlan p, int index) => _withDays(p, [
    ...p.days.take(index + 1),
    PlanDay(
      note: p.days[index].note,
      items: [for (final i in p.days[index].items) i.duplicate()],
    ),
    ...p.days.skip(index + 1),
  ]);

  static TripPlan setDayNote(TripPlan p, int index, String note) => p.copyWith(
    days: [
      for (var d = 0; d < p.days.length; d++)
        d == index ? p.days[d].copyWith(note: note) : p.days[d],
    ],
  );

  static TripPlan shiftStart(TripPlan p, DateTime start) =>
      p.copyWith(startDate: DateTime(start.year, start.month, start.day));

  // Stays

  /// One stay covering every night.
  static TripPlan setStay(
    TripPlan p,
    ServiceItem service, {
    RoomType? room,
    int? rooms,
  }) => p.copyWith(
    stays: p.nights == 0
        ? const []
        : [
            PlanStay(
              service: service,
              room: room,
              rooms: rooms ?? p.party.suggestedRooms,
              nights: p.nights,
            ),
          ],
  );

  static TripPlan updateStay(
    TripPlan p,
    int index,
    PlanStay Function(PlanStay) change,
  ) => p.copyWith(
    stays: [
      for (var i = 0; i < p.stays.length; i++)
        i == index ? change(p.stays[i]) : p.stays[i],
    ],
  );

  static TripPlan removeStay(TripPlan p, int index) => p.copyWith(
    stays: [
      for (var i = 0; i < p.stays.length; i++)
        if (i != index) p.stays[i],
    ],
  );

  // Transport

  /// One way of getting about for the whole trip: transfers, a car with a
  /// driver, or a car to drive. Replaces any transport already chosen.
  static TripPlan setTransport(
    TripPlan p,
    ServiceItem service, {
    Vehicle? vehicle,
    int? days,
    int? trips,
  }) {
    final seated = vehicle ?? _defaultVehicle(service, p.party.size);
    return p.copyWith(
      transports: [
        PlanTransport(
          service: service,
          vehicle: seated,
          days: (days ?? p.dayCount).clamp(1, p.dayCount),
          trips: trips ?? _defaultTrips(p),
        ),
      ],
    );
  }

  /// Airport in, airport out, and a transfer to each day out.
  static int _defaultTrips(TripPlan p) => 2;

  static Vehicle? _defaultVehicle(ServiceItem service, int people) {
    final seated = service.vehicles.where((v) => v.capacity != null).toList()
      ..sort((a, b) => a.capacity!.compareTo(b.capacity!));
    if (seated.isEmpty) return service.vehicles.firstOrNull;
    return seated.where((v) => v.capacity! >= people).firstOrNull ??
        seated.last;
  }

  static TripPlan updateTransport(
    TripPlan p,
    int index,
    PlanTransport Function(PlanTransport) change,
  ) => p.copyWith(
    transports: [
      for (var i = 0; i < p.transports.length; i++)
        i == index ? change(p.transports[i]) : p.transports[i],
    ],
  );

  static TripPlan removeTransport(TripPlan p, int index) => p.copyWith(
    transports: [
      for (var i = 0; i < p.transports.length; i++)
        if (i != index) p.transports[i],
    ],
  );

  /// The next lighter transport option for [t], or null when there is none.
  static ServiceItem? _cheaperTransport(PlanTransport t, int destinationId) {
    final next = switch (t.mode) {
      TransportMode.withDriver => TransportMode.selfDrive,
      TransportMode.selfDrive || TransportMode.pass => TransportMode.transfer,
      TransportMode.transfer => null,
    };
    if (next == null) return null;
    return Catalogue.services(
      category: ServiceCategory.transport,
      destinationId: destinationId,
    ).where((s) => s.transportMode == next).firstOrNull;
  }

  // Budget

  /// Brings a plan within its budget: drops the dearest activity, one at a
  /// time, never a locked one. With [cheaperStay], moves to the cheapest stay
  /// and a lighter way of getting about first (Tanova does this when building;
  /// the editor leaves the traveller's own choices alone).
  static TripPlan trimToBudget(TripPlan p, {bool cheaperStay = false}) {
    final budget = p.budget;
    if (budget == null) return p;
    final pricing = PricingService.current;
    double total(TripPlan x) => pricing.quote(x).total;

    var plan = p;
    if (total(plan) <= budget) return plan;

    if (cheaperStay && plan.nights > 0) {
      final stays = Catalogue.services(
        category: ServiceCategory.stay,
        destinationId: p.destination.id,
      )..sort((a, b) => a.price.compareTo(b.price));
      final current = plan.stays.firstOrNull;
      if (stays.isNotEmpty &&
          (current == null || stays.first.price < current.nightly)) {
        plan = setStay(plan, stays.first, rooms: current?.rooms);
      }
    }

    // Then a lighter way of getting about: a driver becomes a car to drive,
    // then simple transfers, then nothing.
    while (cheaperStay && total(plan) > budget && plan.transports.isNotEmpty) {
      final t = plan.transports.first;
      final cheaper = _cheaperTransport(t, p.destination.id);
      plan = cheaper == null
          ? removeTransport(plan, 0)
          : setTransport(plan, cheaper, days: t.days, trips: t.trips);
    }

    while (total(plan) > budget) {
      PlanItem? dearest;
      var dearestPrice = 0.0;
      for (final day in plan.days) {
        for (final i in day.items) {
          if (i.locked) continue;
          final price = pricing.itemPrice(i, plan.party);
          if (price > dearestPrice) {
            dearest = i;
            dearestPrice = price;
          }
        }
      }
      if (dearest == null) break;
      plan = removeItem(plan, dearest.id);
    }
    return plan;
  }
}
