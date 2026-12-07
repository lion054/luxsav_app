import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';

/// [awaitingPayment]: booked on Tanova and waiting for the money (a bank
/// transfer, or "pay later"); it is a trip already, and turns [booked] by
/// itself once LuxSav has the payment.
enum PlanStatus { draft, booked, finished, awaitingPayment }

/// How a Tanova plan is put together. Each of the five options Tanova returns
/// leans a different way, and re-planning keeps to the same style.
enum PlanStyle { balanced, value, adventure, relaxed, explorer }

/// Ids for plan items created in the app.
class PlanIds {
  PlanIds._();
  static int _n = 0;
  static String next([String prefix = 'i']) =>
      '$prefix${DateTime.now().microsecondsSinceEpoch}${_n++}';
}

const _keep = Object();

/// One service placed on a day, with the people who are doing it.
///
/// Two items may sit in the same slot when different people are doing them —
/// that is how a group splits up ("two of us zipline, three take the walking
/// tour").
class PlanItem {
  final String id;
  final ServiceItem service;
  final DaySlot slot;

  /// Who is going. Null means everyone, including anyone added to the party
  /// later.
  final Set<String>? who;

  /// Overrides the service's usual start, in minutes after midnight.
  final int? startMinutes;
  final String note;
  final bool locked;

  /// The chosen vehicle, for transport.
  final Vehicle? vehicle;

  /// The add-ons taken with it, by [ServiceAddon.key].
  final Set<int> extras;

  /// How many of the party take a per-person add-on, by key, when not all
  /// of them do. An add-on not named here is for everyone going.
  final Map<int, int> extraQty;

  const PlanItem({
    required this.id,
    required this.service,
    required this.slot,
    this.who,
    this.startMinutes,
    this.note = '',
    this.locked = false,
    this.vehicle,
    this.extras = const {},
    this.extraQty = const {},
  });

  /// The add-ons taken, as the service offers them.
  List<ServiceAddon> get addons => [
    for (final a in service.addons)
      if (extras.contains(a.key)) a,
  ];

  /// A new item for [service], in its usual slot, for everyone.
  factory PlanItem.of(ServiceItem service, {DaySlot? slot, Set<String>? who}) =>
      PlanItem(
        id: PlanIds.next(),
        service: service,
        slot: slot ?? service.slot,
        who: who,
        // A free add-on is what the price includes (breakfast on the island).
        extras: {
          for (final a in service.addons)
            if (a.price == 0) a.key,
        },
      );

  int get start => startMinutes ?? service.startMinutes;

  /// The same item with a new id, for copying a day.
  PlanItem duplicate() => PlanItem(
    id: PlanIds.next(),
    service: service,
    slot: slot,
    who: who,
    startMinutes: startMinutes,
    note: note,
    locked: locked,
    vehicle: vehicle,
    extras: extras,
    extraQty: extraQty,
  );

  /// The people from [party] who are doing this.
  List<Traveller> participants(Party party) => [
    for (final t in party.travellers)
      if (who == null || who!.contains(t.id)) t,
  ];

  bool isEveryone(Party party) =>
      who == null || participants(party).length == party.size;

  PlanItem copyWith({
    DaySlot? slot,
    Object? who = _keep,
    Object? startMinutes = _keep,
    String? note,
    bool? locked,
    Object? vehicle = _keep,
    Set<int>? extras,
    Map<int, int>? extraQty,
  }) => PlanItem(
    id: id,
    service: service,
    slot: slot ?? this.slot,
    who: identical(who, _keep) ? this.who : who as Set<String>?,
    startMinutes: identical(startMinutes, _keep)
        ? this.startMinutes
        : startMinutes as int?,
    note: note ?? this.note,
    locked: locked ?? this.locked,
    vehicle: identical(vehicle, _keep) ? this.vehicle : vehicle as Vehicle?,
    extras: extras ?? this.extras,
    extraQty: extraQty ?? this.extraQty,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'service': service.id,
    'slot': slot.name,
    if (who != null) 'who': who!.toList(),
    if (startMinutes != null) 'start': startMinutes,
    if (note.isNotEmpty) 'note': note,
    if (locked) 'locked': true,
    if (vehicle != null) 'vehicle': vehicle!.key,
    if (extras.isNotEmpty) 'extras': extras.toList(),
    if (extraQty.isNotEmpty)
      'extras_qty': {for (final e in extraQty.entries) '${e.key}': e.value},
  };

  /// Null when the service is no longer in the catalogue.
  static PlanItem? fromJson(Map<String, dynamic> j, String fallbackId) {
    final service = Catalogue.service(j['service']);
    if (service == null) return null;
    final who = j['who'];
    final vehicle = j['vehicle'];
    return PlanItem(
      id: j['id'] ?? fallbackId,
      service: service,
      slot: j['slot'] != null ? DaySlot.values.byName(j['slot']) : service.slot,
      who: who == null ? null : {for (final id in who) id as String},
      startMinutes: j['start'] is int
          ? j['start']
          : j['start'] is String
          ? _minutes(j['start'])
          : null,
      note: j['note'] ?? '',
      locked: j['locked'] ?? false,
      vehicle: vehicle == null
          ? null
          : service.vehicles.where((v) => v.key == vehicle).firstOrNull ??
                service.vehicles.where((v) => v.name == vehicle).firstOrNull,
      // Only add-ons the service still offers.
      extras: {
        for (final k in (j['extras'] as List? ?? const []))
          if (k is int && service.addons.any((a) => a.key == k)) k,
      },
      extraQty: {
        for (final e in ((j['extras_qty'] as Map?) ?? const {}).entries)
          if (int.tryParse('${e.key}') case final k?)
            if (e.value is int && (e.value as int) > 0) k: e.value as int,
      },
    );
  }

  static int _minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }
}

/// One day of a plan. A day's date comes from the plan's start date and its
/// position, never from how many items it holds.
class PlanDay {
  final List<PlanItem> items;
  final String note;

  const PlanDay({this.items = const [], this.note = ''});

  /// Full-day items first, then morning → evening, then by start time.
  List<PlanItem> get sorted {
    int order(PlanItem i) => i.slot == DaySlot.fullDay ? -1 : i.slot.index;
    return [...items]..sort((a, b) {
      final s = order(a).compareTo(order(b));
      return s != 0 ? s : a.start.compareTo(b.start);
    });
  }

  List<PlanItem> inSlot(DaySlot slot) => [
    for (final i in sorted)
      if (i.slot == slot) i,
  ];

  PlanDay copyWith({List<PlanItem>? items, String? note}) =>
      PlanDay(items: items ?? this.items, note: note ?? this.note);

  Map<String, dynamic> toJson() => {
    if (note.isNotEmpty) 'note': note,
    'items': [for (final i in items) i.toJson()],
  };
}

/// A stay covering some of the nights.
class PlanStay {
  final ServiceItem service;
  final RoomType? room;
  final int rooms;

  /// Which night it starts on (0 = first night) and how many nights it covers.
  final int fromNight;
  final int nights;

  const PlanStay({
    required this.service,
    this.room,
    this.rooms = 1,
    this.fromNight = 0,
    required this.nights,
  });

  /// Price per room per night: the chosen room type, or the stay's own price.
  double get nightly => room?.price ?? service.price;

  PlanStay copyWith({
    ServiceItem? service,
    Object? room = _keep,
    int? rooms,
    int? fromNight,
    int? nights,
  }) => PlanStay(
    service: service ?? this.service,
    room: identical(room, _keep) ? this.room : room as RoomType?,
    rooms: rooms ?? this.rooms,
    fromNight: fromNight ?? this.fromNight,
    nights: nights ?? this.nights,
  );

  Map<String, dynamic> toJson() => {
    'service': service.id,
    if (room != null) 'room': room!.name,
    'rooms': rooms,
    'from_night': fromNight,
    'nights': nights,
  };

  static PlanStay? fromJson(Map<String, dynamic> j) {
    final service = Catalogue.service(j['service']);
    if (service == null) return null;
    final room = j['room'];
    return PlanStay(
      service: service,
      room: room == null
          ? null
          : service.rooms.where((r) => r.name == room).firstOrNull,
      rooms: j['rooms'] ?? 1,
      fromNight: j['from_night'] ?? 0,
      nights: j['nights'] ?? 1,
    );
  }
}

/// How the traveller gets about for the whole trip (or part of it): a car with
/// a driver, a car to drive, or simple transfers. It sits beside the stay: one
/// choice for the trip rather than something placed on a day.
class PlanTransport {
  final ServiceItem service;

  /// The chosen vehicle, when the service has vehicles.
  final Vehicle? vehicle;

  /// How many days it covers, for cars and passes (priced per day).
  final int days;

  /// How many transfers, for simple transfers (priced per trip).
  final int trips;

  const PlanTransport({
    required this.service,
    this.vehicle,
    this.days = 1,
    this.trips = 2,
  });

  TransportMode get mode => service.transportMode ?? TransportMode.pass;

  /// Transfers are counted in trips; everything else in days.
  bool get perTrip => mode == TransportMode.transfer;

  /// Price of one day (or one trip) with the chosen vehicle.
  double get unitPrice => perTrip
      ? (service.pricePerTrip ?? service.price)
      : service.price + (vehicle?.extra ?? 0);

  int get units => perTrip ? trips : days;

  double get cost => unitPrice * units;

  PlanTransport copyWith({
    ServiceItem? service,
    Object? vehicle = _keep,
    int? days,
    int? trips,
  }) => PlanTransport(
    service: service ?? this.service,
    vehicle: identical(vehicle, _keep) ? this.vehicle : vehicle as Vehicle?,
    days: days ?? this.days,
    trips: trips ?? this.trips,
  );

  Map<String, dynamic> toJson() => {
    'service': service.id,
    if (vehicle != null) 'vehicle': vehicle!.key,
    'days': days,
    'trips': trips,
  };

  static PlanTransport? fromJson(Map<String, dynamic> j) {
    final service = Catalogue.service(j['service']);
    if (service == null) return null;
    final vehicle = j['vehicle'];
    return PlanTransport(
      service: service,
      vehicle: vehicle == null
          ? null
          : service.vehicles.where((v) => v.key == vehicle).firstOrNull ??
                service.vehicles.where((v) => v.name == vehicle).firstOrNull,
      days: j['days'] ?? 1,
      trips: j['trips'] ?? 2,
    );
  }
}

/// A whole trip: who is going, on which days, doing what, staying where.
///
/// This replaces the old one-activity-per-day package. It is immutable; edits
/// produce a new plan, which is what makes undo and redo simple.
class TripPlan {
  final String id;
  final String title;
  final Destination destination;

  /// First day, date only.
  final DateTime startDate;
  final Party party;
  final List<PlanDay> days;
  final List<PlanStay> stays;

  /// How they get about: transfers, or a car with or without a driver.
  final List<PlanTransport> transports;

  /// Ideas added to the plan but not yet placed on a day.
  final List<PlanItem> unscheduled;

  /// Total for the whole party, as the planner asks for it.
  final double? budget;
  final PlanStatus status;
  final String? bookingRef;

  /// The portal's codes of the bookings this trip was booked as, so its
  /// payment can be followed until it is in.
  final List<String> bookingCodes;

  /// The style Tanova built this plan in; null for plans made by hand.
  final PlanStyle? style;

  const TripPlan({
    required this.id,
    required this.title,
    required this.destination,
    required this.startDate,
    required this.party,
    required this.days,
    this.stays = const [],
    this.transports = const [],
    this.unscheduled = const [],
    this.budget,
    this.status = PlanStatus.draft,
    this.bookingRef,
    this.bookingCodes = const [],
    this.style,
  });

  bool get isDraft => status == PlanStatus.draft;

  bool get awaitingPayment => status == PlanStatus.awaitingPayment;

  int get dayCount => days.length;
  int get nights => days.length > 1 ? days.length - 1 : 0;

  DateTime dateOf(int dayIndex) =>
      DateTime(startDate.year, startDate.month, startDate.day + dayIndex);

  DateTime get endDate => dateOf(days.isEmpty ? 0 : days.length - 1);

  /// Travellers in the party whose birthday falls inside this trip, each with
  /// the date it falls on.
  List<(Traveller, DateTime)> get birthdaysDuring {
    final out = <(Traveller, DateTime)>[];
    for (final t in party.travellers) {
      if (t.birthdayMonth == null) continue;
      for (var i = 0; i < dayCount; i++) {
        final date = dateOf(i);
        if (t.birthdayFalls(date)) {
          out.add((t, date));
          break;
        }
      }
    }
    return out;
  }

  bool get isFinished =>
      status == PlanStatus.finished ||
      endDate.isBefore(DateTime.now().subtract(const Duration(days: 1)));

  Iterable<PlanItem> get allItems sync* {
    for (final d in days) {
      yield* d.items;
    }
    yield* unscheduled;
  }

  int get itemCount => days.fold(0, (n, d) => n + d.items.length);

  TripPlan copyWith({
    String? title,
    DateTime? startDate,
    Party? party,
    List<PlanDay>? days,
    List<PlanStay>? stays,
    List<PlanTransport>? transports,
    List<PlanItem>? unscheduled,
    Object? budget = _keep,
    PlanStatus? status,
    Object? bookingRef = _keep,
    List<String>? bookingCodes,
    Object? style = _keep,
  }) => TripPlan(
    id: id,
    title: title ?? this.title,
    destination: destination,
    startDate: startDate ?? this.startDate,
    party: party ?? this.party,
    days: days ?? this.days,
    stays: stays ?? this.stays,
    transports: transports ?? this.transports,
    unscheduled: unscheduled ?? this.unscheduled,
    budget: identical(budget, _keep) ? this.budget : budget as double?,
    status: status ?? this.status,
    bookingRef: identical(bookingRef, _keep)
        ? this.bookingRef
        : bookingRef as String?,
    bookingCodes: bookingCodes ?? this.bookingCodes,
    style: identical(style, _keep) ? this.style : style as PlanStyle?,
  );

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'destination': destination.id,
    'start': _date(startDate),
    'party': party.toJson(),
    'days': [for (final d in days) d.toJson()],
    'stays': [for (final s in stays) s.toJson()],
    if (transports.isNotEmpty)
      'transports': [for (final t in transports) t.toJson()],
    'unscheduled': [for (final i in unscheduled) i.toJson()],
    if (budget != null) 'budget': budget,
    'status': status.name,
    if (bookingRef != null) 'booking_ref': bookingRef,
    if (bookingCodes.isNotEmpty) 'booking_codes': bookingCodes,
    if (style != null) 'style': style!.name,
  };

  /// Reads a saved plan, or a sample plan from `sample_plans.json`.
  ///
  /// Sample plans list travellers by id (resolved from [known]) and give
  /// `start_offset_days` from [today] instead of a fixed date, so they never go
  /// stale. Saved plans carry full travellers and a fixed `start`.
  factory TripPlan.fromJson(
    Map<String, dynamic> j, {
    Map<String, Traveller> known = const {},
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final start = j['start'] != null
        ? DateTime.parse(j['start'])
        : DateTime(
            now.year,
            now.month,
            now.day + (j['start_offset_days'] ?? 0) as int,
          );

    Traveller traveller(dynamic p) => p is String
        ? known[p] ?? Traveller(id: p, name: p)
        : Traveller.fromJson(p as Map<String, dynamic>);

    final party = Party([for (final p in j['party']) traveller(p)]);

    List<PlanItem> items(List? raw, String prefix) => [
      for (var i = 0; i < (raw?.length ?? 0); i++)
        if (PlanItem.fromJson(
              raw![i] as Map<String, dynamic>,
              '${j['id']}-$prefix$i',
            )
            case final item?)
          item,
    ];

    final days = [
      for (var d = 0; d < (j['days'] as List).length; d++)
        PlanDay(
          note: (j['days'][d] as Map)['note'] ?? '',
          items: items((j['days'][d] as Map)['items'] as List?, 'd$d-'),
        ),
    ];

    return TripPlan(
      id: j['id'],
      title: j['title'],
      destination: Catalogue.destination(j['destination']),
      startDate: DateTime(start.year, start.month, start.day),
      party: party,
      days: days,
      stays: [
        for (final s in (j['stays'] as List? ?? const []))
          if (PlanStay.fromJson(s as Map<String, dynamic>) case final stay?)
            stay,
      ],
      transports: [
        for (final t in (j['transports'] as List? ?? const []))
          if (PlanTransport.fromJson(t as Map<String, dynamic>)
              case final transport?)
            transport,
      ],
      unscheduled: items(j['unscheduled'] as List?, 'u'),
      budget: (j['budget'] as num?)?.toDouble(),
      status: PlanStatus.values.byName(j['status'] ?? 'draft'),
      bookingRef: j['booking_ref'],
      bookingCodes: [
        for (final c in (j['booking_codes'] as List? ?? const [])) '$c',
      ],
      style: j['style'] == null ? null : PlanStyle.values.byName(j['style']),
    );
  }
}
