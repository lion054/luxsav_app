import 'dart:convert';
import 'dart:math';

import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart' show LuxStay;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/data/service_overlay.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/models/occasion.dart';
import 'package:luxsav_companion/models/restaurant.dart';

/// The four things LuxSav sells, as the platform groups them.
/// What a listing is. The order is the order of the tabs: experiences, stays,
/// packages, getting around, then events.
enum ServiceCategory { activity, stay, package, transport, event }

/// Which part of the day something runs in. Merge plan rule 7: a day is
/// ordered by day, then slot (morning → evening). A [fullDay] item takes the
/// whole day.
enum DaySlot { morning, afternoon, evening, fullDay }

/// How physical or risky an activity is. Drives age limits and the "not for
/// everyone" prompts when a group splits up.
enum Thrill { easy, moderate, thrill }

/// What the app does when an activity's thrill level isn't recorded: it never
/// assumes it is easy. It doesn't count as easy for anything that promises
/// gentle (a family day, the easiest option, a group split), and it ranks in
/// the middle where a level is only used to order things.
extension ThrillLevel on Thrill? {
  int get rank => this?.index ?? 1;

  /// Whether this is known to be no more thrilling than [cap]. With no cap on
  /// thrill at all, everything passes; otherwise unknown does not.
  bool within(Thrill cap) =>
      cap == Thrill.thrill || (this != null && this!.index <= cap.index);
}

/// One step of how an activity runs, e.g. "Safety briefing" 15 minutes in.
class ServiceStage {
  final int atMinutes;
  final String title;
  final String detail;
  const ServiceStage(this.atMinutes, this.title, this.detail);
}

/// How a stay package feeds you. luxsav.com's packages are all-inclusive, so
/// the app leads with full board.
enum BoardBasis { fullBoard, halfBoard, bedAndBreakfast }

/// What kind of moment a package stop is, for its icon.
enum StopKind { transfer, meal, activity, stay, free }

/// One step of a package day: when, what, and a line on it. [serviceId] links
/// to the catalogue when the step is a bookable activity.
class PackageStop {
  final int atMinutes;
  final String title;
  final String detail;
  final StopKind kind;
  final String? serviceId;
  const PackageStop({
    required this.atMinutes,
    required this.title,
    this.detail = '',
    this.kind = StopKind.activity,
    this.serviceId,
  });
}

/// One day of a package itinerary, its stops in clock order.
class PackageDay {
  final int day;
  final String title;
  final List<PackageStop> stops;
  const PackageDay({
    required this.day,
    required this.title,
    required this.stops,
  });
}

/// The three ways LuxSav gets a traveller around, as the transport page groups
/// them: a simple transfer, a car with a driver, or a car to drive yourself.
enum TransportMode { transfer, withDriver, selfDrive, pass }

class Country {
  final String name;

  /// Facts the portal doesn't record yet are null, and the country page leaves
  /// them out rather than showing a blank or a guess.
  final String? capital;
  final String? currency;
  final String? languages;
  final String? timeZone;
  final String? diallingCode;
  final String summary;

  /// Public holidays and festivals, curated in occasions.json.
  final List<Occasion> occasions;

  const Country({
    required this.name,
    this.capital,
    this.currency,
    this.languages,
    this.timeZone,
    this.diallingCode,
    required this.summary,
    this.occasions = const [],
  });

  /// The soonest occasion from [from], within [withinDays] (three weeks by
  /// default), or null when there isn't one that close.
  (Occasion, DateTime)? nextOccasion(DateTime from, {int withinDays = 21}) {
    (Occasion, DateTime)? best;
    for (final o in occasions) {
      final d = o.nextOn(from);
      if (d == null) continue;
      if (d.difference(DateTime(from.year, from.month, from.day)).inDays >
          withinDays) {
        continue;
      }
      if (best == null || d.isBefore(best.$2)) best = (o, d);
    }
    return best;
  }
}

class Destination {
  final int id;
  final String name;
  final String country;
  final String? image;
  final String teaser;
  final String description;

  /// The middle of town, from the portal's coordinates table.
  final GeoPoint? location;

  const Destination({
    required this.id,
    required this.name,
    required this.country,
    required this.image,
    required this.teaser,
    required this.description,
    this.location,
  });
}

/// A transport vehicle choice: an extra charge on the base price, and seats.
class Vehicle {
  final String name;
  final double extra;

  /// The transport option it is (what a hire books); null in sample data.
  final int? id;

  /// Seats; null for passes, which aren't a vehicle.
  final int? capacity;

  /// "Automatic · Diesel · 7 seats", as the hire company lists it.
  final String details;

  /// The car's photo and its gallery (the photo first); empty when the
  /// platform has none.
  final List<String> photos;
  const Vehicle(
    this.name,
    this.extra,
    this.capacity, {
    this.details = '',
    this.photos = const [],
    this.id,
  });

  /// What a plan saves to find it again: two types can share a name (a 5-
  /// and a 7-seat SUV), so the seats are part of it.
  String get key => capacity == null ? name : '$name|$capacity';

  /// Whether it seats [people].
  bool fits(int people) => capacity == null || capacity! >= people;
}

/// The vehicles that seat [people] (all of them when none does), so a party
/// is never offered a car too small for it.
List<T> vehiclesFor<T>(List<T> all, int people, int? Function(T) seats) {
  final fit = [
    for (final v in all)
      if ((seats(v) ?? people) >= people) v,
  ];
  return fit.isEmpty ? all : fit;
}

/// One step of how an experience goes ("Pick-up", "Into the gorge"…).
class ServiceStep {
  final String title;
  final String detail;
  const ServiceStep(this.title, this.detail);
}

/// Something to know before booking, as a question and its answer.
class ServiceNote {
  final String question;
  final String answer;
  const ServiceNote(this.question, this.answer);
}

/// A transfer route sold as a one-way fare per person (airport and
/// cross-border transfers), with a child's fare when it has one.
class TransferRoute {
  final int id;
  final String name;
  final double price;
  final double? childPrice;

  /// Anything to know before booking ("Minimum 2 guests.").
  final String note;
  const TransferRoute(
    this.id,
    this.name,
    this.price, {
    this.childPrice,
    this.note = '',
  });
}

/// A paid add-on an experience offers (a longer flight, the upper deck,
/// lunch instead of breakfast), as Tanova's add-service form saved it.
/// [key] is what the booking takes to add it.
class ServiceAddon {
  final int key;
  final String name;
  final double price;

  /// Charged for each guest; otherwise once for the booking.
  final bool perPerson;

  /// One of a set of alternatives (breakfast, lunch or high tea): a guest
  /// takes only one of those marked so.
  final bool chooseOne;

  /// A pick-one set the guest must take one of (park entry by residency):
  /// its first option is chosen to begin with and one always stays chosen.
  final bool required;

  /// What it is, in a line or two (the boat, the meal, what the longer
  /// flight shows); empty when the vendor wrote none.
  final String desc;

  /// Its picture, with the portal's sizes; null shows the experience's own.
  final String? image;
  final ImageSizes? imageSizes;
  const ServiceAddon(
    this.key,
    this.name,
    this.price, {
    this.perPerson = false,
    this.chooseOne = false,
    this.required = false,
    this.desc = '',
    this.image,
    this.imageSizes,
  });

  Map<String, dynamic> toJson() => {
    'key': key,
    'name': name,
    'price': price,
    'per_person': perPerson,
    if (chooseOne) 'choose_one': true,
    if (required) 'required': true,
    if (desc.isNotEmpty) 'desc': desc,
    if (image != null) 'image': image,
    if (imageSizes != null) 'image_sizes': imageSizes!.toJson(),
  };

  static List<ServiceAddon> listFrom(Object? list) => [
    for (final a in (list as List? ?? const []))
      if (a is Map && a['key'] is num && a['name'] is String)
        ServiceAddon(
          (a['key'] as num).toInt(),
          (a['name'] as String).trim(),
          (a['price'] as num?)?.toDouble() ?? 0,
          perPerson: a['per_person'] == true,
          chooseOne: a['choose_one'] == true,
          required: a['choose_one'] == true && a['required'] == true,
          desc: (a['desc'] as String? ?? '').trim(),
          image: a['image'] is String && (a['image'] as String).isNotEmpty
              ? a['image'] as String
              : null,
          imageSizes: ImageSizes.fromJson(a['image_sizes']),
        ),
  ];
}

/// One kind of room at a stay, as the property lists it: what it is, who it
/// sleeps and its own photographs (never the stay's passed off as the room's).
class RoomType {
  final String name;

  /// A night in it, in US dollars.
  final double price;

  /// What a booking selects; null in sample data, which cannot be booked.
  final int? id;
  final int? adults;
  final int? children;

  /// How many of this room the property has (a party may take several).
  final int? units;
  final int? beds;

  /// Square metres.
  final int? size;
  final int? minNights;
  final String description;
  final String? image;
  final ImageSizes? imageSizes;
  final List<String> images;

  const RoomType(
    this.name,
    this.price, {
    this.id,
    this.adults,
    this.children,
    this.units,
    this.beds,
    this.size,
    this.minNights,
    this.description = '',
    this.image,
    this.imageSizes,
    this.images = const [],
  });

  /// Guests one room sleeps: its adults (two when not said) and children.
  int get sleeps => (adults ?? 2) + (children ?? 0);

  /// Most of this room a party can take: what the property has, up to nine.
  int get maxUnits => (units ?? 9).clamp(1, 9);

  @override
  bool operator ==(Object other) =>
      other is RoomType && other.name == name && other.id == id;

  @override
  int get hashCode => Object.hash(name, id);
}

/// A ticket an event sells ("General", "VIP"), with its price.
class EventTicket {
  final String name;
  final double price;
  const EventTicket(this.name, this.price);
}

/// One bookable LuxSav service: an activity, stay, package or transport option.
class ServiceItem {
  final String id;
  final ServiceCategory category;

  /// Finer platform category, e.g. `day_trip` within activities, or
  /// `chauffeured_car` within transport.
  final String subtype;
  final String name;
  final int destinationId;
  final double price;

  /// "per person", "per night" or "per day" — prices are never shown without it.
  final String priceUnit;
  final double? pricePerTrip;
  final int? durationHours;
  final String type;

  /// The kind it is sold under in the destination's rate card (the
  /// company's category: "Adrenaline & Adventure", "River Experiences"…);
  /// null when the company gave it none.
  final String? section;
  final String? image;

  /// Phone-sized copies of [image] (the portal's WebP thumb/medium/large).
  /// Null for a bundled photo, or a portal without them yet.
  final ImageSizes? imageSizes;

  /// The photo's average colour (0xRRGGBB), painted while it loads.
  final int? imageColour;

  /// Its own photographs (the main one first), as the portal lists them.
  final List<String> images;

  /// Guests' own approved reviews; null when there are none (no score is
  /// ever shown without them).
  final ServiceRating? rating;

  /// LuxSav's cancellation terms for it, in words ("30 days or fewer before
  /// the trip: 25% of the price."); null when none are set.
  final String? cancellation;
  final String description;
  final String includes;
  final String address;
  final List<Vehicle> vehicles;

  /// One-way fares per person, for airport and border transfers.
  final List<TransferRoute> routes;
  final List<RoomType> rooms;

  /// A child's price when the experience sets one (Tanova's Child guest
  /// type); null means children are priced by the app's own age rule.
  final double? childPrice;

  /// The paid add-ons a guest can take with it.
  final List<ServiceAddon> addons;

  // Planning details the luxsav.com snapshot doesn't carry. Dummy values from
  // `assets/fixtures/service_overlay.json` plus the rules in `service_overlay.dart`;
  // live data replaces them.
  final DaySlot slot;

  /// Usual start, in minutes after midnight.
  final int startMinutes;

  /// Youngest age allowed, or null when there is no limit.
  final int? minAge;
  final int minPax;
  final int maxPax;

  /// Null when the portal hasn't recorded it. See [ThrillLevel].
  final Thrill? thrill;

  /// False when the portal records no time of day for it, so [slot] and
  /// [startMinutes] are only a placeholder and must not be shown as its start.
  final bool scheduleKnown;

  /// Where it happens. Null until [Catalogue] places it.
  final GeoPoint? location;

  /// True when [location] is a stand-in near the destination's centre rather
  /// than the activity's own position. The UI says so and never quotes an
  /// exact distance for it.
  final bool locationApprox;

  /// Hand-written steps for the activity page. Empty means the page builds
  /// generic ones from the duration and type.
  final List<ServiceStage> stages;

  /// Packages: how you are fed, how many nights, and the day-by-day plan with
  /// clock times.
  final BoardBasis? board;
  final int? packageNights;

  /// An event's next dates (empty: whenever it is on), its start ("19:30")
  /// and its tickets.
  final List<DateTime> eventDates;
  final String? eventStart;
  final List<EventTicket> tickets;
  final List<PackageDay> itinerary;

  /// An experience's steps, what it leaves out, and what to know before
  /// booking, as the portal holds them; empty when it has none.
  final List<ServiceStep> steps;
  final List<String> excludes;
  final List<ServiceNote> goodToKnow;

  /// The company that runs it, as the portal names it; null when not named.
  final String? offeredBy;

  /// Vehicle hire: the refundable security deposit, paid with the rental and
  /// returned when the car comes back as it left. Null when there is none.
  final double? securityDeposit;

  /// A stay's house rules as the property states them (children, minimum
  /// stay, deposit), and its check-in and check-out times; empty or null when
  /// it gives none.
  final List<ServiceNote> houseRules;
  final String? checkIn;
  final String? checkOut;

  const ServiceItem({
    required this.id,
    required this.category,
    required this.subtype,
    required this.name,
    required this.destinationId,
    required this.price,
    required this.priceUnit,
    this.pricePerTrip,
    this.durationHours,
    this.type = '',
    this.section,
    this.image,
    this.imageSizes,
    this.imageColour,
    this.images = const [],
    this.rating,
    this.cancellation,
    this.description = '',
    this.includes = '',
    this.address = '',
    this.vehicles = const [],
    this.routes = const [],
    this.rooms = const [],
    this.childPrice,
    this.addons = const [],
    this.slot = DaySlot.morning,
    this.startMinutes = 480,
    this.minAge,
    this.minPax = 1,
    this.maxPax = 20,
    this.thrill = Thrill.easy,
    this.scheduleKnown = true,
    this.location,
    this.locationApprox = false,
    this.stages = const [],
    this.board,
    this.packageNights,
    this.eventDates = const [],
    this.eventStart,
    this.tickets = const [],
    this.itinerary = const [],
    this.steps = const [],
    this.excludes = const [],
    this.goodToKnow = const [],
    this.offeredBy,
    this.securityDeposit,
    this.houseRules = const [],
    this.checkIn,
    this.checkOut,
  });

  Destination get destination => Catalogue.destination(destinationId);

  bool get isFullDay => slot == DaySlot.fullDay;

  /// For services fetched live (tsokaportal), not the bundled catalogue —
  /// only the fields a live activity/stay can actually populate. Vehicles,
  /// rooms, stages, and package itineraries aren't part of what the portal
  /// returns today, so they round-trip as empty rather than being modelled.
  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category.name,
    'subtype': subtype,
    'name': name,
    'destination_id': destinationId,
    'price': price,
    'price_unit': priceUnit,
    if (pricePerTrip != null) 'price_per_trip': pricePerTrip,
    if (durationHours != null) 'duration_hours': durationHours,
    'type': type,
    'section': ?section,
    if (image != null) 'image': image,
    if (imageSizes != null) 'image_sizes': imageSizes!.toJson(),
    if (imageColour != null) 'image_colour': ImageSizes.hex(imageColour!),
    if (rating != null) 'rating': rating!.toJson(),
    if (cancellation != null) 'cancellation': {'text': cancellation},
    'description': description,
    'includes': includes,
    'address': address,
    if (childPrice != null) 'child_price': childPrice,
    if (addons.isNotEmpty) 'addons': [for (final a in addons) a.toJson()],
    'slot': slot.name,
    'start_minutes': startMinutes,
    if (minAge != null) 'min_age': minAge,
    'min_pax': minPax,
    'max_pax': maxPax,
    if (thrill != null) 'thrill': thrill!.name,
    'schedule_known': scheduleKnown,
  };

  factory ServiceItem.fromJson(Map<String, dynamic> j) => ServiceItem(
    id: j['id'] as String,
    category: ServiceCategory.values.byName(j['category'] as String),
    subtype: j['subtype'] as String? ?? '',
    name: j['name'] as String,
    destinationId: j['destination_id'] as int,
    price: (j['price'] as num).toDouble(),
    priceUnit: j['price_unit'] as String? ?? 'per person',
    pricePerTrip: (j['price_per_trip'] as num?)?.toDouble(),
    durationHours: j['duration_hours'] as int?,
    type: j['type'] as String? ?? '',
    section: j['section'] as String?,
    image: j['image'] as String?,
    imageSizes: ImageSizes.fromJson(j['image_sizes']),
    imageColour: ImageSizes.parseHex(j['image_colour']),
    images: [
      for (final u in (j['images'] as List? ?? const []))
        if (u is String && u.isNotEmpty) u,
    ],
    rating: ServiceRating.fromJson(j['rating']),
    cancellation: cancellationText(j['cancellation']),
    description: j['description'] as String? ?? '',
    includes: j['includes'] as String? ?? '',
    address: j['address'] as String? ?? '',
    childPrice: (j['child_price'] as num?)?.toDouble(),
    addons: ServiceAddon.listFrom(j['addons']),
    slot: j['slot'] != null
        ? DaySlot.values.byName(j['slot'] as String)
        : DaySlot.morning,
    startMinutes: j['start_minutes'] as int? ?? 480,
    minAge: j['min_age'] as int?,
    minPax: j['min_pax'] as int? ?? 1,
    maxPax: j['max_pax'] as int? ?? 20,
    thrill: j['thrill'] != null
        ? Thrill.values.byName(j['thrill'] as String)
        : null,
    scheduleKnown: j['schedule_known'] as bool? ?? true,
  );

  /// How this transport gets you about; null for anything that isn't transport.
  TransportMode? get transportMode => category != ServiceCategory.transport
      ? null
      : switch (subtype) {
          // Airport and border fares are listed, not planned with.
          'route_transfers' => null,
          'some_transfers' => TransportMode.transfer,
          'chauffeured_car' => TransportMode.withDriver,
          'car_hire' || 'own_transport' => TransportMode.selfDrive,
          _ => TransportMode.pass,
        };

  /// Hours this takes in a day; stays and transport take none.
  int get hours => durationHours ?? 0;

  /// Activities and day trips run on the day plan; stays and transport support it.
  bool get isExperience =>
      category == ServiceCategory.activity ||
      category == ServiceCategory.package;
}

/// A restaurant as a stop in a plan. Meals aren't sold by LuxSav, so the price
/// is what the restaurant quotes and is paid there: the stop carries no charge,
/// and its price line is the quote (in `includes`) or "Pay at the restaurant".
extension RestaurantStop on Restaurant {
  ServiceItem get asStop {
    final at = lat != null && lng != null ? GeoPoint(lat!, lng!) : null;
    final centre = at ?? Catalogue.destination(destinationId).location;
    final dinner = (opensMinutes ?? 0) >= 16 * 60;
    return ServiceItem(
      id: 'restaurant:$id',
      category: ServiceCategory.activity,
      subtype: 'restaurant',
      name: name,
      destinationId: destinationId,
      price: 0,
      priceUnit: 'per person',
      durationHours: 2,
      type: 'Restaurant',
      description: summary,
      includes: priceText ?? '',
      slot: dinner ? DaySlot.evening : DaySlot.afternoon,
      startMinutes: dinner ? 19 * 60 : 12 * 60 + 30,
      location: centre,
      locationApprox: at == null && centre != null,
      images: photos,
    );
  }
}

enum TripStatus { upcoming, finished }

/// The LuxSav catalogue for design builds, loaded from
/// `assets/fixtures/luxsav_catalogue.json` (exported read-only from luxsav.com by
/// `tool/snapshot/export_catalogue.py`) and `country_facts.json` (curated).
///
/// Merge plan Step 4 swaps this for the live API behind the same queries.
class Catalogue {
  Catalogue._();

  static final List<Destination> _destinations = [];
  static final List<ServiceItem> _services = [];
  static final List<Restaurant> _restaurants = [];
  static final Map<String, Country> _countries = {};
  static final List<LuxStay> _luxStays = [];

  /// LuxSav's full board lodges, from the portal; none without it (the
  /// bundled sample data has no lodges to sell).
  static List<LuxStay> get luxStays => List.unmodifiable(_luxStays);

  /// True once the catalogue comes from the portal. False for design builds and
  /// tests, which run on the bundled sample data in `assets/fixtures/` (dummy
  /// content, never shown to a traveller).
  static bool usesPortal = false;

  /// Bumped whenever the catalogue is replaced, so a screen that is open can
  /// rebuild with the newer data.
  static final ValueNotifier<int> revision = ValueNotifier(0);

  /// Replaces everything with what the portal says. Nothing of the bundled
  /// sample data survives, and nothing is merged into it.
  static void usePortal(PortalData data) {
    _destinations
      ..clear()
      ..addAll(data.destinations);
    _countries
      ..clear()
      ..addAll(data.countries);
    // Services made for trips generated earlier keep resolving; everything
    // else in the list is the portal's.
    // Only those the portal no longer lists: one it still lists is taken
    // from the portal, never kept twice (a stay planned once showed twice).
    final fresh = {for (final s in data.services) s.id};
    final trips = _services
        .where((s) => _liveServiceIds.contains(s.id) && !fresh.contains(s.id))
        .toList();
    // In a new order every time the app opens: no listing (or restaurant)
    // is always first, and every list in the app follows this order.
    final random = Random();
    _services
      ..clear()
      ..addAll([...data.services]..shuffle(random))
      ..addAll(trips);
    _restaurants
      ..clear()
      ..addAll(_uniqueRestaurants(data.restaurants)..shuffle(random));
    _luxStays
      ..clear()
      ..addAll([...data.luxStays]..shuffle(random));
    usesPortal = true;
    revision.value++;
  }

  static Future<void> load() async {
    usesPortal = false;
    final data = jsonDecode(
      await rootBundle.loadString('assets/fixtures/luxsav_catalogue.json'),
    );
    final facts =
        jsonDecode(
              await rootBundle.loadString('assets/fixtures/country_facts.json'),
            )['countries']
            as Map<String, dynamic>;
    final overlay = ServiceOverlay.parse(
      await rootBundle.loadString('assets/fixtures/service_overlay.json'),
    );
    final geo =
        jsonDecode(await rootBundle.loadString('assets/fixtures/geo.json'))
            as Map<String, dynamic>;
    final occasionsByCountry =
        (jsonDecode(
                  await rootBundle.loadString('assets/fixtures/occasions.json'),
                )['countries']
                as Map<String, dynamic>)
            .map(
              (country, list) => MapEntry(country, [
                for (final o in list as List)
                  _occasion(o as Map<String, dynamic>),
              ]),
            );
    GeoPoint? pair(dynamic v) => v is List
        ? GeoPoint((v[0] as num).toDouble(), (v[1] as num).toDouble())
        : null;
    final centres = <String, GeoPoint?>{
      for (final e in (geo['destinations'] as Map<String, dynamic>).entries)
        e.key: pair(e.value),
    };
    final places = <String, GeoPoint?>{
      for (final e in (geo['services'] as Map<String, dynamic>).entries)
        e.key: pair(e.value),
    };

    _destinations
      ..clear()
      ..addAll([
        for (final d in data['destinations'])
          Destination(
            id: d['id'],
            name: d['name'],
            country: d['country'],
            image: d['image'],
            teaser: d['teaser'] ?? '',
            description: d['description'] ?? '',
            location: centres[d['name']],
          ),
      ]);

    _services
      ..clear()
      ..addAll([
        for (final s in data['services'])
          _service(
            s,
            overlay,
            places[s['id']],
            _destinations
                .where((d) => d.id == s['destination_id'])
                .firstOrNull
                ?.location,
          ),
      ]);

    final restaurants =
        jsonDecode(
              await rootBundle.loadString('assets/fixtures/restaurants.json'),
            )['restaurants']
            as List;
    _restaurants
      ..clear()
      ..addAll(
        _uniqueRestaurants([
          for (final r in restaurants)
            if (destinationIdForPlace((r as Map)['location'] as String?)
                case final id?)
              Restaurant.fromJson(r as Map<String, dynamic>, id),
        ]),
      );

    _countries
      ..clear()
      ..addAll({
        for (final e in facts.entries)
          e.key: Country(
            name: e.key,
            capital: e.value['capital'],
            currency: e.value['currency'],
            languages: e.value['languages'],
            timeZone: e.value['time_zone'],
            diallingCode: e.value['dialling_code'],
            summary: e.value['summary'],
            occasions: occasionsByCountry[e.key] ?? const [],
          ),
      });
  }

  static String _placeKey(String s) {
    final k = s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return k == 'nyanga' ? 'inyanga' : k;
  }

  /// The destination a place name from the portal ("Capetown", "Nyanga")
  /// refers to, spelled however the portal spells it.
  static int? destinationIdForPlace(String? place) {
    if (place == null) return null;
    final want = _placeKey(place);
    return _destinations
        .where((d) => _placeKey(d.name) == want)
        .firstOrNull
        ?.id;
  }

  /// The portal has the same restaurant more than once (two "In-Da-Belly" in
  /// Victoria Falls). Keeps one per name and place, the one that says most.
  static List<Restaurant> _uniqueRestaurants(List<Restaurant> all) {
    int detail(Restaurant r) => [
      r.cuisine,
      r.priceText,
      r.hours,
      r.url,
      if (r.summary.isNotEmpty) r.summary,
    ].where((x) => x != null).length;
    final best = <String, Restaurant>{};
    final order = <String>[];
    for (final r in all) {
      final key = '${r.destinationId}|${_placeKey(r.name)}';
      final kept = best[key];
      if (kept == null) {
        order.add(key);
        best[key] = r;
      } else if (detail(r) > detail(kept)) {
        best[key] = r;
      }
    }
    return [for (final k in order) best[k]!];
  }

  /// Restaurants LuxSav recommends at a destination: partners first, then by name.
  static List<Restaurant> restaurantsFor(int destinationId) =>
      _restaurants.where((r) => r.destinationId == destinationId).toList();

  /// Swaps a destination's restaurants for a fresher list (from the portal).
  static void replaceRestaurantsFor(
    int destinationId,
    List<Restaurant> restaurants,
  ) {
    _restaurants
      ..removeWhere((r) => r.destinationId == destinationId)
      ..addAll(_uniqueRestaurants(restaurants));
  }

  static Occasion _occasion(Map<String, dynamic> j) {
    final date = j['date'] as String?;
    if (date != null) {
      final parsed = DateTime.parse(date);
      return Occasion(
        name: j['name'],
        month: parsed.month,
        day: parsed.day,
        year: parsed.year,
      );
    }
    return Occasion(name: j['name'], month: j['month'], day: j['day']);
  }

  /// The country a destination belongs to, with its holidays and facts, or
  /// null when it isn't in the curated set.
  static Country? countryOf(String name) => _countries[name];

  static ServiceItem _service(
    Map<String, dynamic> s,
    ServiceOverlay overlay,
    GeoPoint? place,
    GeoPoint? centre,
  ) {
    // Not in geo.json: a stand-in a kilometre or three from the middle of
    // town (a fixed spot per service, so it never jumps), marked approximate.
    GeoPoint? location = place;
    var approx = false;
    if (location == null && centre != null) {
      final h = (s['id'] as String).codeUnits.fold(
        7,
        (a, c) => (a * 31 + c) & 0x7fffffff,
      );
      location = centre.offset(0.8 + (h % 32) / 10, (h % 360).toDouble());
      approx = true;
    }
    final category = ServiceCategory.values.byName(s['category']);
    final extras = overlay.resolve(
      id: s['id'],
      category: category,
      subtype: s['subtype'],
      name: s['name'],
      type: s['type'] ?? '',
      hours: s['duration_hours'],
      minPax: s['min_pax'],
      maxPax: s['max_pax'],
    );
    // The snapshot names every room type "1"; give those a readable name.
    final snapshotRooms = (s['rooms'] ?? []) as List;
    final rooms =
        extras.rooms ??
        [
          for (var i = 0; i < snapshotRooms.length; i++)
            RoomType(
              int.tryParse('${snapshotRooms[i]['name']}') != null
                  ? 'Room type ${i + 1}'
                  : snapshotRooms[i]['name'],
              (snapshotRooms[i]['price'] as num).toDouble(),
            ),
        ];
    return ServiceItem(
      id: s['id'],
      category: category,
      subtype: s['subtype'],
      name: s['name'],
      destinationId: s['destination_id'],
      price: (s['price'] as num).toDouble(),
      priceUnit: s['price_unit'],
      pricePerTrip: (s['price_per_trip'] as num?)?.toDouble(),
      durationHours: s['duration_hours'],
      type: s['type'] ?? '',
      image: s['image'],
      description: s['description'] ?? '',
      includes: s['includes'] ?? '',
      address: s['address'] ?? '',
      vehicles: [
        for (final v in (s['vehicles'] ?? []))
          Vehicle(v['name'], (v['extra'] as num).toDouble(), v['capacity']),
      ],
      rooms: rooms,
      slot: extras.slot,
      startMinutes: extras.startMinutes,
      minAge: extras.minAge,
      minPax: extras.minPax,
      maxPax: extras.maxPax,
      thrill: extras.thrill,
      location: location,
      locationApprox: approx,
      stages: extras.stages,
      board: extras.board,
      packageNights: extras.nights,
      itinerary: extras.itinerary,
    );
  }

  /// Countries LuxSav sells, in the order their first destination appears.
  static List<Country> get countries {
    final seen = <String>{};
    return [
      for (final d in _destinations)
        if (seen.add(d.country) && _countries.containsKey(d.country))
          _countries[d.country]!,
    ];
  }

  static List<Destination> get destinations => List.unmodifiable(_destinations);

  static Destination destination(int id) =>
      _destinations.firstWhere((d) => d.id == id);

  static List<Destination> destinationsIn(String country) =>
      _destinations.where((d) => d.country == country).toList();

  /// Cover image for a country: its first destination with a photo.
  static String? countryImage(String country) => destinationsIn(
    country,
  ).map((d) => d.image).firstWhere((i) => i != null, orElse: () => null);

  static const _liveServicesKey = 'luxsav_live_services_v1';

  /// Adds (or replaces, by id) services made for a trip generated by Tanova, so
  /// `Catalogue.service(id)` — which PlanItem/PlanStay/PlanTransport rely on
  /// to resolve a saved plan — can find them exactly like a bundled one.
  /// Does not touch the bundled catalogue from `load()`.
  ///
  /// Also persists them: the bundled catalogue reloads fresh from assets on
  /// every launch, so without this, a plan saved from a live Tanova result
  /// would fail to resolve its own activities the next time the app opens.
  static Future<void> registerLiveServices(Iterable<ServiceItem> items) async {
    final byId = {for (final s in _liveCache()) s.id: s};
    for (final item in items) {
      _services.removeWhere((s) => s.id == item.id);
      _services.add(item);
      byId[item.id] = item;
      _liveServiceIds.add(item.id);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_liveServicesKey, [
      for (final s in byId.values) jsonEncode(s.toJson()),
    ]);
  }

  /// Every live service currently registered (bundled ones aren't included —
  /// they're never persisted, since `load()` already restores them).
  static Iterable<ServiceItem> _liveCache() =>
      _liveServiceIds.map((id) => service(id)).whereType<ServiceItem>();
  static final Set<String> _liveServiceIds = {};

  /// Restores services fetched live in a previous session. Call once, after
  /// [load], so a saved plan referencing one can still resolve it.
  static Future<void> restoreLiveServices() async {
    final prefs = await SharedPreferences.getInstance();
    for (final raw in prefs.getStringList(_liveServicesKey) ?? const []) {
      try {
        final item = ServiceItem.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        _services.removeWhere((s) => s.id == item.id);
        _services.add(item);
        _liveServiceIds.add(item.id);
      } catch (_) {
        // From an older build that no longer reads — drop it rather than
        // fail to open the app.
      }
    }
  }

  static ServiceItem? service(String id) {
    for (final s in _services) {
      if (s.id == id) return s;
    }
    // A restaurant stop in a plan: resolved from the restaurant list, so it
    // never shows up among the activities people browse.
    return restaurantById(restaurantIdOf(id))?.asStop;
  }

  static const _restaurantPrefix = 'restaurant:';

  static int? restaurantIdOf(String serviceId) =>
      serviceId.startsWith(_restaurantPrefix)
      ? int.tryParse(serviceId.substring(_restaurantPrefix.length))
      : null;

  static Restaurant? restaurantById(int? id) =>
      id == null ? null : _restaurants.where((r) => r.id == id).firstOrNull;

  /// The restaurant behind a plan stop, or null when it isn't one.
  static Restaurant? restaurantOf(ServiceItem s) =>
      restaurantById(restaurantIdOf(s.id));

  static List<ServiceItem> services({
    ServiceCategory? category,
    int? destinationId,
  }) => _services
      .where(
        (s) =>
            (category == null || s.category == category) &&
            (destinationId == null || s.destinationId == destinationId),
      )
      .toList();

  /// Listings like [item] to offer under it: the same kind of thing in the
  /// same destination only (more places to stay in Victoria Falls, never in
  /// Hwange); the same type and a near price rank higher, photographed ones
  /// before the rest. Never the item itself (nor a copy of it), restaurant
  /// stops or transport.
  static List<ServiceItem> similarTo(ServiceItem item, {int limit = 8}) {
    if (item.category == ServiceCategory.transport) return const [];
    double score(ServiceItem s) {
      final gap = item.price > 0
          ? (s.price - item.price).abs() / item.price
          : 0.0;
      return (s.type.isNotEmpty && s.type == item.type ? 2 : 0) +
          ((s.image ?? '').isNotEmpty ? 1 : 0) -
          gap.clamp(0.0, 1.5);
    }

    final seen = <String>{item.id, item.name.trim().toLowerCase()};
    final out = [
      for (final s in _services)
        if (s.category == item.category &&
            s.destinationId == item.destinationId &&
            restaurantOf(s) == null &&
            seen.add(s.id) &&
            seen.add(s.name.trim().toLowerCase()))
          s,
    ]..sort((a, b) => score(b).compareTo(score(a)));
    return out.take(limit).toList();
  }

  /// The kinds of listing to offer as tabs: all of them, except Events when
  /// there are none (here, or anywhere when [destinationId] is null).
  static List<ServiceCategory> shownCategories({int? destinationId}) => [
    for (final c in ServiceCategory.values)
      if (c != ServiceCategory.event ||
          services(category: c, destinationId: destinationId).isNotEmpty)
        c,
  ];

  static int count(int destinationId, [ServiceCategory? category]) =>
      services(category: category, destinationId: destinationId).length;

  /// Photographed experiences for the Today screen.
  static List<ServiceItem> get featured => _services
      .where((s) => s.category == ServiceCategory.activity && s.image != null)
      .take(10)
      .toList();

  static const interestWords = {
    'safari': r'safari|wildlife|elephant|game drive|chobe|hwange',
    'adventure':
        r'adrenaline|adventure|zipline|rafting|swing|flying fox|canopy|kayak|bugging|shark|helicopter',
    'beach': r'marine|boat|dhow|cruise|diving|fishing|island|water|coral',
    'culture':
        r'cultural|historical|museum|heritage|art|gallery|township|palace|spice',
    'food': r'culinary|food|wine|cooking|market|tasting',
    'relaxing':
        r'nature|garden|sightseeing|sunset|sundowner|bath|butterfly|cruise',
    // The occasions Plan my day offers, so a picnic or a night out leans
    // towards the right things without a scoring rule of its own.
    'nightlife':
        r'night|evening|show|live|music|bar|cocktail|lounge|dance|club|braai|dhow|dinner|cruise|sundowner',
    'romantic':
        r'sunset|sundowner|dinner|cruise|spa|couple|private|romantic|champagne|dhow|candle',
    'picnic':
        r'garden|park|nature|lake|scenic|botanical|walk|view|beach|gorge|falls|hike|boma|island',
    'event':
        r'festival|concert|market|show|event|match|exhibition|carnival|theatre|live|gallery|fair',
    'family':
        r'zoo|park|animal|farm|butterfly|craft|beach|elephant|crocodile|museum|kids|family|aquarium|garden',
  };

  /// Photographed experiences, with the ones matching what the traveller told
  /// us they love first. With no interests it is the same as [featured].
  static List<ServiceItem> featuredFor(Set<String> interests) {
    if (interests.isEmpty) return featured;
    final patterns = [
      for (final i in interests)
        if (interestWords[i] case final w?) RegExp(w, caseSensitive: false),
    ];
    int score(ServiceItem s) =>
        patterns.where((p) => p.hasMatch('${s.name} ${s.type}')).length;
    final pool = _services
        .where((s) => s.category == ServiceCategory.activity && s.image != null)
        .toList();
    // A stable sort: ties keep the catalogue's own order.
    final ranked = [for (var i = 0; i < pool.length; i++) (i, pool[i])]
      ..sort((a, b) {
        final c = score(b.$2).compareTo(score(a.$2));
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final (_, s) in ranked.take(10)) s];
  }

  /// A random order that is new each time the app starts and stays put while
  /// it runs, so a list never reshuffles under the traveller's thumb.
  static final int sessionSeed = DateTime.now().microsecondsSinceEpoch;

  /// [items] in this run's random order ([salt] gives each list its own).
  static List<T> shuffled<T>(Iterable<T> items, [int salt = 0]) =>
      List<T>.of(items)..shuffle(Random(sessionSeed + salt));

  /// Experiences last under five hours; day trips more than six.
  static bool isExperience(ServiceItem s) =>
      s.category == ServiceCategory.activity &&
      s.durationHours != null &&
      s.durationHours! < 5;
  static bool isDayTrip(ServiceItem s) =>
      s.category == ServiceCategory.activity &&
      s.durationHours != null &&
      s.durationHours! > 6;

  /// A number for one visit to a page, added to the salts of its rows, so
  /// each visit brings them up in a new order while the page itself holds
  /// still under the traveller.
  static int freshSalt() => Random().nextInt(1 << 30);

  /// Up to [limit] of [items] in a random order that puts the traveller
  /// first: about 60% from where they are now ([hereId]), then the rest of
  /// that country, then everywhere else. With no place known it is simply
  /// random.
  static List<ServiceItem> localMix(
    Iterable<ServiceItem> items, {
    int? hereId,
    int salt = 0,
    int limit = 10,
  }) {
    final all = shuffled(items, salt);
    if (hereId == null) return all.take(limit).toList();
    final country = _destinations
        .where((d) => d.id == hereId)
        .firstOrNull
        ?.country;
    final here = <ServiceItem>[];
    final near = <ServiceItem>[];
    final away = <ServiceItem>[];
    for (final s in all) {
      if (s.destinationId == hereId) {
        here.add(s);
      } else if (country != null && s.destination.country == country) {
        near.add(s);
      } else {
        away.add(s);
      }
    }
    final lead = here.take((limit * 0.6).round()).toList();
    // Not enough elsewhere: the rest of what is here fills the row.
    return [
      ...lead,
      ...near,
      ...away,
      ...here.skip(lead.length),
    ].take(limit).toList();
  }

  /// Home's experiences or day trips: random, the traveller's own place
  /// first (about 60% when there are enough there), then its country, then
  /// elsewhere. Only photographed ones. [salt] changes the order per visit.
  static List<ServiceItem> homeMix({
    required bool dayTrips,
    int? hereId,
    int limit = 10,
    int salt = 0,
  }) => localMix(
    _services.where(
      (s) =>
          (dayTrips ? isDayTrip(s) : isExperience(s)) &&
          (s.image ?? '').isNotEmpty,
    ),
    hereId: hereId,
    salt: salt + (dayTrips ? 7 : 3),
    limit: limit,
  );

  /// Stay packages for Today: a random ten that stays the same all day (so
  /// the list doesn't reshuffle under the traveller), with the ones matching
  /// what they told us they love brought to the front.
  static List<ServiceItem> packagesFor(
    Set<String> interests, {
    DateTime? day,
    int limit = 10,
  }) {
    final d = day ?? DateTime.now();
    final pool =
        _services.where((s) => s.category == ServiceCategory.package).toList()
          ..shuffle(
            Random(
              day == null
                  ? sessionSeed + 11
                  : d.year * 10000 + d.month * 100 + d.day,
            ),
          );
    final patterns = [
      for (final i in interests)
        if (interestWords[i] case final w?) RegExp(w, caseSensitive: false),
    ];
    int score(ServiceItem s) => patterns
        .where((p) => p.hasMatch('${s.name} ${s.type} ${s.description}'))
        .length;
    // Dart's sort isn't stable, so ties keep their (shuffled) order by index.
    final ranked = [for (var i = 0; i < pool.length; i++) (i, pool[i])]
      ..sort((a, b) {
        final c = score(b.$2).compareTo(score(a.$2));
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final (_, s) in ranked.take(limit)) s];
  }

  static List<ServiceItem> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return _services.where((s) {
      final d = s.destination;
      return s.name.toLowerCase().contains(q) ||
          d.name.toLowerCase().contains(q) ||
          d.country.toLowerCase().contains(q) ||
          s.type.toLowerCase().contains(q);
    }).toList();
  }
}

/// The sizes the portal makes of one photo. A phone loads the smallest one
/// that is sharp at the size it is shown, never the original upload.
class ImageSizes {
  const ImageSizes({
    required this.thumb,
    required this.medium,
    required this.large,
  });

  final String thumb;
  final String medium;
  final String large;

  /// The address for a box this many physical pixels wide.
  String forWidth(double pixels) => pixels <= 480
      ? thumb
      : pixels <= 960
      ? medium
      : large;

  Map<String, String> toJson() => {
    'thumb': thumb,
    'medium': medium,
    'large': large,
  };

  static ImageSizes? fromJson(Object? j) {
    if (j is! Map) return null;
    final t = j['thumb'], m = j['medium'], l = j['large'];
    if (t is! String || m is! String || l is! String) return null;
    return ImageSizes(thumb: t, medium: m, large: l);
  }

  /// "#a1b2c3" → 0xa1b2c3; anything else → null.
  static int? parseHex(Object? v) {
    if (v is! String) return null;
    final m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(v);
    return m == null ? null : int.parse(m.group(1)!, radix: 16);
  }

  static String hex(int rgb) => '#${rgb.toRadixString(16).padLeft(6, '0')}';
}

/// A listing's score from guests' approved reviews on the portal.
class ServiceRating {
  const ServiceRating(this.score, this.count);

  /// 1.0 to 5.0
  final double score;
  final int count;

  Map<String, Object> toJson() => {'score': score, 'count': count};

  static ServiceRating? fromJson(Object? j) {
    if (j is! Map) return null;
    final s = j['score'], c = j['count'];
    if (s is! num || c is! num || c < 1) return null;
    return ServiceRating(s.toDouble(), c.toInt());
  }
}

/// The words of a cancellation ladder from the portal, or null.
String? cancellationText(Object? j) {
  final t = j is Map ? j['text'] : null;
  return t is String && t.trim().isNotEmpty ? t.trim() : null;
}
