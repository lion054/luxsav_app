import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/booking/portal_checkout.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/widgets/addon_tile.dart';
import 'package:intl/intl.dart';

/// How the traveller gets around, chosen for a whole plan: a car (self-drive
/// or chauffeured) on some or all days, transfers to each activity, or a
/// transport pass, or [own] transport: the traveller drives or makes their own
/// way, always free.
enum GroundMode { transfers, own, car, pass }

/// One experience in the plan, with when the traveller would like to start and
/// where to be collected and brought back to.
class PlanStop {
  PlanStop({
    required this.tourId,
    required this.date,
    required this.name,
    required this.startMinutes,
    required this.pickup,
    this.extras = const {},
    this.extraQty = const {},
    this.childPrice,
  });

  final int tourId;

  /// The add-ons taken with it (Tanova's keys).
  final Set<int> extras;

  /// How many take a per-person add-on, when not everyone does.
  final Map<int, int> extraQty;

  /// Its own child price, when it has one: then children are booked as such.
  final double? childPrice;
  final DateTime date;
  final String name;
  int startMinutes;
  String pickup;
  String returnTo = '';
  bool sameReturn = true;
  bool ownWay = false;

  /// Still using the plan-wide pick-up point (until the traveller changes it).
  bool followsAll = true;

  /// An exact spot ("lat,lng") from "use my location", for the driver.
  String? pin;
  String? returnPin;
}

/// The getting-around and pick-up choices for booking a whole plan, as
/// luxsav.com asks them, and what they add up to. Tanova prices and bills
/// them; [estimate] is what the screen shows before the bill is made.
class PlanGround extends ChangeNotifier {
  PlanGround(this.plan) {
    final hotel = plan.stays.isEmpty ? '' : plan.stays.first.service.name;
    pickupAll = hotel;
    hotelName = hotel;
    for (var d = 0; d < plan.days.length; d++) {
      final date = _day(d);
      for (final i in plan.days[d].sorted) {
        final id = PortalCheckout.tourId(i.service);
        if (id != null) {
          stops.add(
            PlanStop(
              tourId: id,
              date: date,
              name: i.service.name,
              startMinutes: i.start,
              pickup: hotel,
              extras: i.extras,
              extraQty: AddonChoice.qtyToSend(
                i.service.addons,
                i.extras,
                i.participants(plan.party).length,
                i.extraQty,
              ),
              childPrice: i.service.childPrice,
            ),
          );
        }
      }
    }
    carDays = {for (var d = 0; d < plan.days.length; d++) _day(d)};
  }

  /// The same choices on a changed plan (another date, party or options),
  /// without asking the server again: what the traveller picked stays picked.
  factory PlanGround.carry(PlanGround old, TripPlan plan) =>
      PlanGround(plan).._carry(old);

  void _carry(PlanGround old) {
    options = old.options;
    loading = old.loading;
    mode = old.mode;
    asked = old.asked;
    car = old.car;
    route = old.route;
    pickupAll = old.pickupAll;
    pinAll = old.pinAll;
    for (final s in stops) {
      final o = old.stops.where((x) => x.tourId == s.tourId).firstOrNull;
      if (o == null) continue;
      s
        ..pickup = o.pickup
        ..pin = o.pin
        ..returnTo = o.returnTo
        ..returnPin = o.returnPin
        ..sameReturn = o.sameReturn
        ..ownWay = o.ownWay
        ..followsAll = o.followsAll;
    }
    // A vehicle chosen for fewer people no longer applies to a bigger party.
    final c = car;
    vehicle = c == null || c.vehicles.isEmpty
        ? null
        : seated(c).contains(old.vehicle)
        ? old.vehicle
        : fitting(c);
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  final TripPlan plan;
  final List<PlanStop> stops = [];
  late String pickupAll;
  late String hotelName;
  String? pinAll;

  GroundOptions options = const GroundOptions();
  bool loading = true;

  GroundMode mode = GroundMode.transfers;

  /// The traveller picked how they get around themselves (not the default).
  bool asked = false;

  /// Something is on sale to get there: a transfer, a car or a pass.
  bool get hasChoice =>
      options.transferId != null ||
      options.cars.isNotEmpty ||
      options.passes.isNotEmpty;
  GroundCar? car;
  GroundVehicle? vehicle;

  /// The transfer's route, when it has routes (each its own price).
  GroundRoute? route;
  late Set<DateTime> carDays;

  DateTime _day(int d) => DateTime(
    plan.startDate.year,
    plan.startDate.month,
    plan.startDate.day + d,
  );

  List<DateTime> get days => [
    for (var d = 0; d < plan.days.length; d++) _day(d),
  ];

  Future<void> load() async {
    try {
      options = await CustomerApi.ground(plan.destination.id);
    } on CustomerApiException {
      options = const GroundOptions();
    }
    if (_disposed) return;
    loading = false;
    route = options.routes.firstOrNull;
    _preselect();
    notifyListeners();
  }

  /// What the trip already says (a car chosen from its listing), else
  /// transfers, else the first thing on sale; nothing on sale is own way.
  void _preselect() {
    final o = options;
    final chosen = plan.transports.firstOrNull;
    GroundCar? match(List<GroundCar> list) {
      if (list.isEmpty) return null;
      final id = RegExp(r'-(\d+)$').firstMatch(chosen!.service.id)?.group(1);
      return list.where((c) => '${c.id}' == id).firstOrNull ?? list.first;
    }

    void pick(GroundMode m, GroundCar? c) {
      mode = m;
      car = c;
      final was = chosen?.vehicle;
      vehicle = c == null || c.vehicles.isEmpty
          ? null
          : c.vehicles
                    .where(
                      (v) =>
                          v.name == was?.name &&
                          (was?.capacity == null ||
                              v.capacity == null ||
                              v.capacity == was!.capacity),
                    )
                    .firstOrNull ??
                fitting(c);
    }

    if (chosen != null) {
      switch (chosen.mode) {
        case TransportMode.selfDrive when o.selfDrive.isNotEmpty:
          return pick(GroundMode.car, match(o.selfDrive));
        case TransportMode.withDriver when o.chauffeured.isNotEmpty:
          return pick(GroundMode.car, match(o.chauffeured));
        case TransportMode.pass when o.passes.isNotEmpty:
          return pick(GroundMode.pass, match(o.passes));
        case TransportMode.transfer when o.transferId != null:
          return pick(GroundMode.transfers, null);
        default:
      }
    }
    if (o.transferId != null) return pick(GroundMode.transfers, null);
    if (o.cars.isNotEmpty) return pick(GroundMode.car, o.cars.first);
    if (o.passes.isNotEmpty) return pick(GroundMode.pass, o.passes.first);
    pick(GroundMode.own, null);
  }

  void choose(GroundMode m, {GroundCar? withCar}) {
    HapticFeedback.selectionClick();
    asked = true;
    mode = m;
    car = m == GroundMode.car || m == GroundMode.pass ? withCar : null;
    vehicle = car == null || car!.vehicles.isEmpty ? null : fitting(car!);
    notifyListeners();
  }

  /// The car's vehicles that seat the whole party (all when none does).
  List<GroundVehicle> seated(GroundCar c) =>
      vehiclesFor(c.vehicles, plan.party.size, (v) => v.capacity);

  /// The cheapest of them: what a party is given until it picks another.
  GroundVehicle fitting(GroundCar c) => (seated(
    c,
  ).toList()..sort((a, b) => a.supplement.compareTo(b.supplement))).first;

  void chooseVehicle(GroundVehicle v) {
    HapticFeedback.selectionClick();
    vehicle = v;
    notifyListeners();
  }

  void chooseRoute(GroundRoute r) {
    HapticFeedback.selectionClick();
    route = r;
    notifyListeners();
  }

  /// One transfer, return included: the chosen route's price, else the
  /// transfer's (its routes' average).
  double get transferPrice => route?.price ?? options.transferPrice;

  void toggleCarDay(DateTime d) {
    HapticFeedback.selectionClick();
    carDays.contains(d) ? carDays.remove(d) : carDays.add(d);
    notifyListeners();
  }

  void setPickupAll(String value, {String? pin}) {
    pickupAll = value;
    pinAll = pin;
    for (final s in stops.where((s) => s.followsAll)) {
      s.pickup = value;
      s.pin = pin;
    }
    notifyListeners();
  }

  void touch() => notifyListeners();

  bool byCar(PlanStop s) => mode == GroundMode.car && carDays.contains(s.date);

  /// With a pass, or nothing on sale, the traveller makes their own way.
  bool isOwn(PlanStop s) =>
      !byCar(s) &&
      (mode == GroundMode.own || mode == GroundMode.pass || s.ownWay);
  bool needsTransfer(PlanStop s) =>
      !byCar(s) && !isOwn(s) && options.transferId != null;

  int get transferCount => stops.where(needsTransfer).length;
  int get carDayCount => mode == GroundMode.car ? carDays.length : 0;
  int get passDayCount => mode == GroundMode.pass ? plan.days.length : 0;

  /// What the transport adds, as Tanova will price it.
  double get estimate {
    var total = transferCount * transferPrice;
    final c = car;
    if (c != null && mode == GroundMode.car) {
      final v = vehicle;
      final supplement = v == null
          ? 0
          : v.supplement * (v.perPerson ? plan.party.size : 1);
      total += (c.perDay + supplement) * carDayCount;
    }
    // A pass is its option's price for each day (and each guest when per person).
    if (c != null && mode == GroundMode.pass) {
      final v = vehicle;
      if (v != null) {
        total +=
            v.supplement * (v.perPerson ? plan.party.size : 1) * passDayCount;
      }
    }
    return total;
  }

  /// The first activity still waiting for a pick-up point, or null when every
  /// transfer knows where to go.
  PlanStop? get missingPickup {
    for (final s in stops) {
      if (needsTransfer(s) && s.pickup.trim().isEmpty) return s;
    }
    return null;
  }

  static String _ymd(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
  static String _hm(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  static String? _withPin(String text, String? pin) {
    final t = text.trim();
    if (t.isEmpty) return null;
    final short = t.length > 140 ? t.substring(0, 140) : t;
    return pin == null
        ? short
        : '$short · map: https://maps.google.com/?q=$pin';
  }

  /// The booking, in the shape luxsav.com's app checkout takes.
  Map<String, Object?> body() {
    final guests = plan.party.size < 1 ? 1 : plan.party.size;
    // Children: those who pay a child's share by the app's age rule.
    final kids = plan.party.travellers.where((t) {
      final f = PricingRules.ageFactor(t);
      return f > 0 && f < 1;
    }).length;
    final items = <Map<String, Object?>>[
      for (final s in plan.stays)
        if (RegExp(r'-(\d+)$').firstMatch(s.service.id) case final m?)
          {
            'type': 'stay',
            'id': int.parse(m.group(1)!),
            'name': s.service.name,
            'date': _ymd(_day(s.fromNight)),
            'nights': s.nights < 1 ? 1 : s.nights,
            'guests': guests,
          },
      for (final s in stops)
        {
          'type': 'activity',
          'id': s.tourId,
          'name': s.name,
          'date': _ymd(s.date),
          // With a child price, children are booked at it; otherwise
          // everyone is a guest at the experience's own price.
          if (s.childPrice != null && kids > 0) ...{
            'guests': guests - kids < 1 ? 1 : guests - kids,
            'children': kids,
          } else
            'guests': guests,
          if (s.extras.isNotEmpty) 'extras': s.extras.toList(),
          if (s.extraQty.isNotEmpty)
            'extras_qty': {
              for (final e in s.extraQty.entries) '${e.key}': e.value,
            },
        },
    ];
    return {
      'items': items,
      if ((mode == GroundMode.car || mode == GroundMode.pass) && car != null)
        'transport': '${car!.id}${vehicle == null ? '' : ':${vehicle!.value}'}',
      // The days are always named, so the car is charged for exactly the
      // days shown here, even on a plan whose first or last day has nothing
      // booked on it.
      if (mode == GroundMode.car) 'car_mode': 'days',
      if (mode == GroundMode.car)
        'car_dates': [for (final d in carDays) _ymd(d)],
      if ((mode == GroundMode.transfers || mode == GroundMode.car) &&
          options.transferId != null)
        'transfer_id': options.transferId,
      if ((mode == GroundMode.transfers || mode == GroundMode.car) &&
          options.transferId != null &&
          route != null)
        'transfer_option_id': route!.id,
      'stops': [
        for (final s in stops)
          {
            'id': s.tourId,
            'date': _ymd(s.date),
            'start_time': _hm(s.startMinutes),
            'own_way': isOwn(s),
            if (!isOwn(s) && !byCar(s)) ...{
              'pickup_location': _withPin(s.pickup, s.pin),
              'dropoff_location': s.sameReturn
                  ? _withPin(s.pickup, s.pin)
                  : (_withPin(s.returnTo, s.returnPin) ??
                        _withPin(s.pickup, s.pin)),
            },
          },
      ],
    };
  }

  /// The traveller's exact spot, named by OpenStreetMap, for "use my location".
  /// Returns (name, "lat,lng"), or throws a message to show.
  static Future<(String, String)> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw 'Location is switched off on this phone. Type your address instead.';
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    if (p == LocationPermission.denied ||
        p == LocationPermission.deniedForever) {
      throw 'Location permission was declined. Type your hotel or address instead.';
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );
    final lat = pos.latitude.toStringAsFixed(5);
    final lng = pos.longitude.toStringAsFixed(5);
    var name = 'My location';
    try {
      final r = await http
          .get(
            Uri.https('nominatim.openstreetmap.org', '/reverse', {
              'format': 'jsonv2',
              'zoom': '18',
              'lat': lat,
              'lon': lng,
            }),
            headers: const {'User-Agent': 'LuxSav app'},
          )
          .timeout(const Duration(seconds: 8));
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final a = (j['address'] as Map?) ?? const {};
      final road = [a['house_number'], a['road']].whereType<String>().join(' ');
      final parts = <String>{
        for (final v in [
          j['name'],
          road,
          a['suburb'] ?? a['neighbourhood'],
          a['city'] ?? a['town'] ?? a['village'],
        ])
          if (v is String && v.isNotEmpty) v,
      };
      if (parts.isNotEmpty) name = parts.take(3).join(', ');
    } catch (_) {
      // The pin is what matters; the name is a courtesy.
    }
    return (name, '$lat,$lng');
  }
}

/// The section of the booking screen: getting around, then pick-ups and times.
class PlanGroundSection extends StatelessWidget {
  const PlanGroundSection({
    super.key,
    required this.ground,
    this.title = 'Getting around',
  });

  final PlanGround ground;

  /// "How are you getting there?" for one experience.
  final String title;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ground,
    builder: (context, _) {
      final g = ground;
      if (g.loading) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Title(title),
          for (final c in g.options.selfDrive)
            _carChoice(g, c, Icons.key_rounded, 'Self-drive car hire'),
          for (final c in g.options.chauffeured)
            _carChoice(
              g,
              c,
              Icons.directions_car_filled_rounded,
              'Chauffeured car rental',
            ),
          if (g.options.transferId != null)
            _Choice(
              selected: g.mode == GroundMode.transfers,
              icon: Icons.airport_shuttle_outlined,
              title: 'Transfers, return included',
              note:
                  '${g.options.routes.isEmpty ? '' : 'About '}US\$${g.options.transferPrice.toStringAsFixed(0)} per activity · collected and brought back'
                  '${g.options.transferName.isEmpty ? '' : ' · ${g.options.transferName}'}',
              onTap: () => g.choose(GroundMode.transfers),
            ),
          for (final p in g.options.passes)
            _Choice(
              selected: g.mode == GroundMode.pass && g.car?.id == p.id,
              icon: Icons.confirmation_number_outlined,
              title: 'Transport pass',
              note: 'from US\$${_from(p).toStringAsFixed(0)} a day · ${p.name}',
              onTap: () => g.choose(GroundMode.pass, withCar: p),
            ),
          // Always on offer, and always free.
          _Choice(
            selected: g.mode == GroundMode.own,
            icon: Icons.directions_walk_rounded,
            title: 'Own transport',
            note:
                'You drive yourselves or make your own way there · always free',
            onTap: () => g.choose(GroundMode.own),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: g.mode == GroundMode.transfers && g.options.routes.isNotEmpty
                ? _RouteDetails(ground: g)
                : g.mode == GroundMode.car && g.car != null
                ? _CarDetails(ground: g)
                : g.mode == GroundMode.pass && g.car != null
                ? _PassDetails(ground: g)
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 10),
          _Estimate(ground: g),
          if (g.stops.isNotEmpty) ...[
            const SizedBox(height: 26),
            const _Title('Pick-ups & times'),
            if (g.mode == GroundMode.own || g.mode == GroundMode.pass)
              _Note(
                g.mode == GroundMode.pass
                    ? 'With a pass you travel on your own, so there are no pick-ups. Just tell us when you’d like each activity to start.'
                    : 'You’re making your own way, so there are no pick-ups. Just tell us when you’d like each activity to start.',
              )
            else
              _BasePickup(ground: g),
            const SizedBox(height: 14),
            for (final day in g.days)
              if (g.stops.any((s) => s.date == day))
                _DayStops(ground: g, day: day),
          ],
        ],
      );
    },
  );
}

/// The lowest day rate of a car or pass: its own rate plus its cheapest option.
double _from(GroundCar c) =>
    c.perDay +
    (c.vehicles.isEmpty
        ? 0
        : c.vehicles.map((v) => v.supplement).reduce((a, b) => a < b ? a : b));

Widget _carChoice(PlanGround g, GroundCar c, IconData icon, String title) =>
    _Choice(
      selected: g.mode == GroundMode.car && g.car?.id == c.id,
      icon: icon,
      title: title,
      note: 'from US\$${_from(c).toStringAsFixed(0)} a day · ${c.name}',
      onTap: () => g.choose(GroundMode.car, withCar: c),
    );

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: TextStyles(context).heading(fontSize: 24)),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: context.brand.fill,
      borderRadius: BorderRadius.circular(LuxRadius.card),
      border: Border(left: BorderSide(color: LuxColors.green, width: 3)),
    ),
    child: Text(
      text,
      style: TextStyles(
        context,
      ).regular().copyWith(fontSize: 13.5, height: 1.45),
    ),
  );
}

/// A choice of getting around, as a card that lights up when chosen.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.icon,
    required this.title,
    required this.note,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        button: true,
        label: '$title. $note',
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: selected
                ? LuxColors.gold.withValues(alpha: 0.12)
                : b.surface,
            borderRadius: BorderRadius.circular(LuxRadius.card),
            border: Border.all(
              color: selected ? LuxColors.gold : b.hairline,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected ? LuxColors.green : b.fill,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: selected ? LuxColors.gold : b.accentText,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyles(context).regular().copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          note,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: selected
                        ? const Icon(
                            Icons.check_circle_rounded,
                            key: ValueKey(1),
                            color: LuxColors.green,
                          )
                        : Icon(
                            Icons.circle_outlined,
                            key: const ValueKey(0),
                            color: b.hairline,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The car's vehicle and the days it is hired for.
class _CarDetails extends StatelessWidget {
  const _CarDetails({required this.ground});

  final PlanGround ground;

  @override
  Widget build(BuildContext context) {
    final g = ground;
    final car = g.car!;
    final fmt = DateFormat('EEE d MMM');
    Widget chip(String label, bool on, VoidCallback tap, {String? sub}) =>
        Padding(
          padding: const EdgeInsets.only(right: 8, bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: tap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: on ? LuxColors.green : context.brand.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: on ? LuxColors.green : context.brand.hairline,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: on ? LuxColors.white : null,
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub,
                      style: TextStyles(context).description().copyWith(
                        fontSize: 11,
                        color: on
                            ? LuxColors.white.withValues(alpha: 0.8)
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (car.vehicles.isNotEmpty) ...[
            Text(
              'Vehicle',
              style: TextStyles(context).description().copyWith(fontSize: 12.5),
            ),
            const SizedBox(height: 8),
            Wrap(
              children: [
                for (final v in g.seated(car))
                  chip(
                    v.capacity == null
                        ? v.name
                        : '${v.name} · ${Loc.alized.n_seats(v.capacity!)}',
                    g.vehicle?.value == v.value,
                    () => g.chooseVehicle(v),
                    sub:
                        'US\$${(car.perDay + v.supplement).toStringAsFixed(0)}/day',
                  ),
              ],
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Days with the car',
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            children: [
              for (final (i, d) in g.days.indexed)
                chip(
                  'Day ${i + 1}',
                  g.carDays.contains(d),
                  () => g.toggleCarDay(d),
                  sub: fmt.format(d),
                ),
            ],
          ),
          if (g.options.transferId != null) ...[
            Text(
              'Activities on the other days get a transfer with return (US\$${g.transferPrice.toStringAsFixed(0)} each).',
              style: TextStyles(context).description().copyWith(fontSize: 12),
            ),
            if (g.options.routes.isNotEmpty && g.carDays.length < g.days.length)
              _RouteDetails(ground: g),
          ],
        ],
      ),
    );
  }
}

/// The transfer's routes, each its own price for a transfer with return.
class _RouteDetails extends StatelessWidget {
  const _RouteDetails({required this.ground});

  final PlanGround ground;

  @override
  Widget build(BuildContext context) {
    final g = ground;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Route',
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in g.options.routes)
                ChoiceChip(
                  selected: g.route?.id == r.id,
                  onSelected: (_) => g.chooseRoute(r),
                  label: Text(
                    '${r.name}${r.minutes == null ? '' : ' · ${r.minutes} min'}'
                    ' · US\$${r.price.toStringAsFixed(0)}',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The pass's options (a daily pass, say) and what each costs.
class _PassDetails extends StatelessWidget {
  const _PassDetails({required this.ground});

  final PlanGround ground;

  @override
  Widget build(BuildContext context) {
    final g = ground;
    final pass = g.car!;
    if (pass.vehicles.isEmpty) return const SizedBox(width: double.infinity);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pass',
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final v in pass.vehicles)
                ChoiceChip(
                  selected: g.vehicle?.value == v.value,
                  onSelected: (_) => g.chooseVehicle(v),
                  label: Text(
                    '${v.name} · US\$${v.supplement.toStringAsFixed(0)}'
                    '${v.perPerson ? ' a person' : ''} a day',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Covers getting about on all ${g.plan.days.length} days of the trip.',
            style: TextStyles(context).description().copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// What getting around adds to the bill, as the choices stand.
class _Estimate extends StatelessWidget {
  const _Estimate({required this.ground});

  final PlanGround ground;

  @override
  Widget build(BuildContext context) {
    final g = ground;
    final parts = [
      if (g.carDayCount > 0)
        '${g.carDayCount} ${g.carDayCount == 1 ? 'day' : 'days'} with the car',
      if (g.passDayCount > 0)
        '${g.car?.name ?? 'Pass'} · ${g.passDayCount} ${g.passDayCount == 1 ? 'day' : 'days'}',
      if (g.transferCount > 0)
        '${g.transferCount} ${g.transferCount == 1 ? 'transfer' : 'transfers'} with return',
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: LuxColors.green.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(LuxRadius.card),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              parts.isEmpty ? 'Making your own way' : parts.join(' + '),
              style: TextStyles(
                context,
              ).regular().copyWith(fontSize: 13, color: LuxColors.green),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(end: g.estimate),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => Text(
              'US\$${v.toStringAsFixed(0)}',
              style: TextStyles(context).regular().copyWith(
                fontWeight: FontWeight.w700,
                color: LuxColors.green,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One pick-up point for every activity, with the stay and "use my location".
class _BasePickup extends StatefulWidget {
  const _BasePickup({required this.ground});

  final PlanGround ground;

  @override
  State<_BasePickup> createState() => _BasePickupState();
}

class _BasePickupState extends State<_BasePickup> {
  late final _c = TextEditingController(text: widget.ground.pickupAll);
  String? _status;
  bool _error = false;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    HapticFeedback.lightImpact();
    setState(() {
      _busy = true;
      _status = 'Finding you…';
      _error = false;
    });
    try {
      final (name, pin) = await PlanGround.locate();
      _c.text = name;
      widget.ground.setPickupAll(name, pin: pin);
      HapticFeedback.mediumImpact();
      setState(() => _status = 'Pinned. Your driver gets the exact spot.');
    } catch (e) {
      HapticFeedback.heavyImpact();
      setState(() {
        _status = e is String
            ? e
            : 'We couldn’t find you. Type your hotel or address instead.';
        _error = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.ground;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LuxColors.gold.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(LuxRadius.card + 2),
        border: Border.all(color: LuxColors.gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Where should we collect you?',
            style: TextStyles(context).heading(fontSize: 21),
          ),
          const SizedBox(height: 2),
          Text(
            'Used for every activity, and every pick-up includes your return.',
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _c,
                  onChanged: (v) => g.setPickupAll(v),
                  textInputAction: TextInputAction.done,
                  decoration: _inputDecoration(
                    context,
                    'Hotel, lodge or address',
                    Icons.place_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: _busy ? null : _locate,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: LuxColors.green,
                    side: const BorderSide(color: LuxColors.green),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.my_location_rounded,
                          size: 20,
                          semanticLabel: 'Use my location',
                        ),
                ),
              ),
            ],
          ),
          if (_status != null) ...[
            const SizedBox(height: 8),
            Text(
              _status!,
              style: TextStyles(context).description().copyWith(
                fontSize: 12.5,
                color: _error
                    ? Theme.of(context).colorScheme.error
                    : LuxColors.green,
              ),
            ),
          ],
          if (g.hotelName.isNotEmpty && g.pickupAll != g.hotelName) ...[
            const SizedBox(height: 10),
            ActionChip(
              avatar: const Icon(Icons.bed_outlined, size: 16),
              label: Text(g.hotelName),
              onPressed: () {
                HapticFeedback.selectionClick();
                _c.text = g.hotelName;
                g.setPickupAll(g.hotelName);
                setState(() => _status = null);
              },
            ),
          ],
        ],
      ),
    );
  }
}

InputDecoration _inputDecoration(
  BuildContext context,
  String hint,
  IconData icon,
) => InputDecoration(
  hintText: hint,
  prefixIcon: Icon(icon, size: 20),
  filled: true,
  fillColor: context.brand.surface,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: context.brand.hairline),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: context.brand.hairline),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: LuxColors.gold, width: 1.6),
  ),
);

/// One day's activities: start time, how each is reached, and a way to change it.
class _DayStops extends StatelessWidget {
  const _DayStops({required this.ground, required this.day});

  final PlanGround ground;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final stops = ground.stops.where((s) => s.date == day).toList();
    final n = ground.days.indexOf(day) + 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'DAY $n',
                style: TextStyles(context).description().copyWith(
                  fontSize: 11,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                  color: context.brand.accentText,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                DateFormat('EEEE d MMMM').format(day),
                style: TextStyles(context).cardName(fontSize: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: context.brand.surface,
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: Border.all(color: context.brand.hairline),
            ),
            child: Column(
              children: [
                for (final (i, s) in stops.indexed) ...[
                  if (i > 0) Divider(height: 1, color: context.brand.hairline),
                  _StopRow(ground: ground, stop: s),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StopRow extends StatefulWidget {
  const _StopRow({required this.ground, required this.stop});

  final PlanGround ground;
  final PlanStop stop;

  @override
  State<_StopRow> createState() => _StopRowState();
}

class _StopRowState extends State<_StopRow> {
  bool _open = false;
  late final _from = TextEditingController(text: widget.stop.pickup);
  late final _to = TextEditingController(text: widget.stop.returnTo);

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    HapticFeedback.selectionClick();
    final s = widget.stop;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: s.startMinutes ~/ 60,
        minute: s.startMinutes % 60,
      ),
    );
    if (t == null) return;
    s.startMinutes = t.hour * 60 + t.minute;
    widget.ground.touch();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.ground;
    final s = widget.stop;
    final car = g.byCar(s);
    final own = g.isOwn(s);
    if (s.followsAll && _from.text != s.pickup) _from.text = s.pickup;
    final how = car
        ? 'By your car'
        : own
        ? 'Own transport, no pick-up'
        : 'Transfer with return${s.pickup.trim().isEmpty ? '' : ' · from ${s.pickup}'}';
    final canChange = !car && g.mode != GroundMode.own;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
          child: Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _pickTime,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: LuxColors.gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    MaterialLocalizations.of(context).formatTimeOfDay(
                      TimeOfDay(
                        hour: s.startMinutes ~/ 60,
                        minute: s.startMinutes % 60,
                      ),
                    ),
                    style: TextStyles(context).regular().copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      style: TextStyles(context).regular().copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      how,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(context).description().copyWith(
                        fontSize: 12,
                        color: own ? context.brand.accentText : LuxColors.green,
                      ),
                    ),
                  ],
                ),
              ),
              if (canChange)
                TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _open = !_open);
                  },
                  child: Text(_open ? 'Done' : 'Change'),
                ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !_open || !canChange
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                  color: LuxColors.gold.withValues(alpha: 0.05),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: s.ownWay,
                        activeTrackColor: LuxColors.green,
                        title: const Text('No pick-up: I’ll make my own way'),
                        onChanged: (v) {
                          HapticFeedback.selectionClick();
                          s.ownWay = v;
                          g.touch();
                        },
                      ),
                      if (!s.ownWay) ...[
                        TextField(
                          controller: _from,
                          onChanged: (v) {
                            s.followsAll = false;
                            s.pickup = v;
                            s.pin = null;
                            g.touch();
                          },
                          decoration: _inputDecoration(
                            context,
                            'Pick-up for this activity',
                            Icons.place_outlined,
                          ),
                        ),
                        CheckboxListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: s.sameReturn,
                          activeColor: LuxColors.green,
                          title: const Text('Bring me back to the same place'),
                          onChanged: (v) {
                            HapticFeedback.selectionClick();
                            s.sameReturn = v ?? true;
                            g.touch();
                          },
                        ),
                        if (!s.sameReturn)
                          TextField(
                            controller: _to,
                            onChanged: (v) {
                              s.returnTo = v;
                              g.touch();
                            },
                            decoration: _inputDecoration(
                              context,
                              'Bring me back to',
                              Icons.flag_outlined,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
