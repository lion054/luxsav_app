import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart' show LuxStay;
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the portal said LuxSav offers, exactly as received: the list of places,
/// and each place's catalogue. It is also what is kept on the phone for the
/// next launch, so the app opens with data even with no signal.
class PortalSnapshot {
  const PortalSnapshot({
    required this.destinations,
    required this.catalogues,
    required this.fetchedAt,
  });

  /// `{countries: [...], destinations: [...]}` from `/api/destinations`.
  final Map<String, dynamic> destinations;

  /// Each place's `/api/catalogue`, by the portal's location id.
  final Map<int, Map<String, dynamic>> catalogues;
  final DateTime fetchedAt;

  Map<String, dynamic> toJson() => {
    'fetched_at': fetchedAt.toIso8601String(),
    'destinations': destinations,
    'catalogues': {for (final e in catalogues.entries) '${e.key}': e.value},
  };

  factory PortalSnapshot.fromJson(Map<String, dynamic> j) => PortalSnapshot(
    fetchedAt: DateTime.parse(j['fetched_at'] as String),
    destinations: Map<String, dynamic>.from(j['destinations'] as Map),
    catalogues: {
      for (final e in (j['catalogues'] as Map).entries)
        int.parse(e.key as String): Map<String, dynamic>.from(e.value as Map),
    },
  );

  /// Whether two snapshots say the same thing (the time they were generated
  /// doesn't count).
  bool sameContentAs(PortalSnapshot other) =>
      jsonEncode(_stable(this)) == jsonEncode(_stable(other));

  static Map<String, dynamic> _stable(PortalSnapshot s) => {
    'd': s.destinations,
    'c': {
      for (final e in s.catalogues.entries)
        '${e.key}': {...e.value}..remove('generated_at'),
    },
  };
}

/// What the app builds from a snapshot.
class PortalData {
  const PortalData({
    required this.destinations,
    required this.countries,
    required this.services,
    required this.restaurants,
    this.luxStays = const [],
  });

  final List<Destination> destinations;
  final Map<String, Country> countries;
  final List<ServiceItem> services;
  final List<Restaurant> restaurants;

  /// Full board lodges sold by their rate sheet (a stay with `luxstay`).
  final List<LuxStay> luxStays;
}

/// Turns the portal's JSON into the app's own models. Nothing is invented: a
/// value the portal doesn't have stays unknown (null), and the rest of the app
/// decides what that means.
class PortalParser {
  PortalParser._();

  static PortalData parse(PortalSnapshot snapshot) {
    final places = (snapshot.destinations['destinations'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final destinations = [
      for (final d in places)
        Destination(
          id: (d['id'] as num).toInt(),
          name: d['name'] as String,
          country: d['country'] as String? ?? '',
          image: d['image'] as String?,
          teaser: d['teaser'] as String? ?? '',
          description: d['description'] as String? ?? '',
          location: _point(d['lat'], d['lng']),
        ),
    ];
    final countries = {
      for (final c
          in (snapshot.destinations['countries'] as List? ?? const [])
              .cast<Map<String, dynamic>>())
        c['name'] as String: Country(
          name: c['name'] as String,
          summary: c['description'] as String? ?? '',
        ),
    };

    final services = <ServiceItem>[];
    final restaurants = <Restaurant>[];
    final luxStays = <LuxStay>[];
    for (final d in destinations) {
      final catalogue = snapshot.catalogues[d.id];
      if (catalogue == null) continue;
      for (final key in const [
        'activities',
        'packages',
        'stays',
        'transports',
        'events',
      ]) {
        final rows = (catalogue[key] as List? ?? const [])
            .cast<Map<String, dynamic>>()
            .where((j) => key != 'transports' || transportOrder(j) >= 0)
            .toList();
        // Getting around is self-drive car hire, chauffeured car rental,
        // transfers and passes, in that order ("own transport" is no
        // booking, so it is not listed).
        if (key == 'transports') {
          rows.sort((a, b) => transportOrder(a) - transportOrder(b));
        }
        for (final j in rows) {
          // A LuxStay is shown and booked as one, not as an ordinary stay.
          if (key == 'stays' && j['luxstay'] is Map) {
            try {
              luxStays.add(
                LuxStay.fromJson(
                  Map<String, dynamic>.from(j['luxstay'] as Map),
                ),
              );
            } catch (_) {
              // One lodge the app cannot read does not stop the rest.
            }
            // Some lodges (Gwango) are also listed as an ordinary stay, with
            // their accommodation-only rooms; the rest are LuxStays only.
            if (j['also_stay'] != true) continue;
          }
          services.add(service(j, d));
        }
      }
      for (final j in (catalogue['restaurants'] as List? ?? const [])) {
        // Only the restaurants an admin added to the destination in the
        // portal; never the ones the portal pulls from OpenStreetMap.
        if ((j as Map<String, dynamic>)['source'] == 'openstreetmap') continue;
        restaurants.add(Restaurant.fromJson(j, d.id));
      }
    }

    return PortalData(
      destinations: destinations,
      countries: countries,
      services: services,
      restaurants: restaurants,
      luxStays: [
        for (final l in luxStays)
          if (l.suites.isNotEmpty && l.seasons.isNotEmpty) l,
      ],
    );
  }

  /// Where a transport sits in the list; -1 for one that is not listed.
  static int transportOrder(Map<String, dynamic> j) => switch (j['subtype']) {
    'car_hire' => 0,
    'chauffeured_car' => 1,
    'some_transfers' => 2,
    'route_transfers' => 3,
    'transport_pass' => 4,
    _ => -1,
  };

  static GeoPoint? _point(Object? lat, Object? lng) => lat is num && lng is num
      ? GeoPoint(lat.toDouble(), lng.toDouble())
      : null;

  /// A trip this long or longer takes the whole day, whatever its time slot.
  static const fullDayFromHours = 7;

  static String? _text(Object? v) => switch ('${v ?? ''}'.trim()) {
    '' => null,
    final t => t,
  };

  static ServiceItem service(Map<String, dynamic> j, Destination d) {
    final category = switch (j['category']) {
      'stay' => ServiceCategory.stay,
      'package' => ServiceCategory.package,
      'transport' => ServiceCategory.transport,
      'event' => ServiceCategory.event,
      _ => ServiceCategory.activity,
    };
    final hours = (j['duration_hours'] as num?)?.toInt();
    final slotName = j['slot'] as String?;
    final known = slotName != null;
    final isExperience =
        category == ServiceCategory.activity ||
        category == ServiceCategory.package;
    final wholeDay =
        category == ServiceCategory.activity &&
        (hours ?? 0) >= fullDayFromHours;
    final slot = wholeDay
        ? DaySlot.fullDay
        : known
        ? DaySlot.values.byName(slotName)
        : DaySlot.morning;
    final point = _point(j['lat'], j['lng']);
    final includes = (j['includes'] as List? ?? const [])
        .map((e) => '$e')
        .where((e) => e.trim().isNotEmpty)
        .toList();

    return ServiceItem(
      id: j['id'] as String,
      category: category,
      subtype: j['subtype'] as String? ?? '',
      name: (j['name'] as String).trim(),
      destinationId: d.id,
      price: (j['price'] as num?)?.toDouble() ?? 0,
      priceUnit: j['price_unit'] as String? ?? 'per person',
      pricePerTrip: (j['price_per_trip'] as num?)?.toDouble(),
      durationHours: hours,
      type: j['type'] as String? ?? '',
      section: (j['section'] as String?)?.trim().isEmpty ?? true
          ? null
          : (j['section'] as String).trim(),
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
      includes: includes.isEmpty ? '' : jsonEncode(includes),
      address: j['address'] as String? ?? '',
      vehicles: [
        for (final v in (j['vehicles'] as List? ?? const []))
          Vehicle(
            v['name'] as String,
            (v['extra'] as num?)?.toDouble() ?? 0,
            (v['capacity'] as num?)?.toInt(),
            details: v['details'] as String? ?? '',
            id: (v['id'] as num?)?.toInt(),
            photos: {
              if (v['image'] is String && (v['image'] as String).isNotEmpty)
                v['image'] as String,
              for (final u in (v['gallery'] as List? ?? const []))
                if (u is String && u.isNotEmpty) u,
            }.toList(),
          ),
      ],
      routes: [
        if (j['subtype'] == 'route_transfers')
          for (final r in (j['routes'] as List? ?? const []))
            if (r is Map<String, dynamic> && r['id'] is num)
              TransferRoute(
                (r['id'] as num).toInt(),
                '${r['name'] ?? ''}',
                (r['price'] as num?)?.toDouble() ?? 0,
                childPrice: (r['child_price'] as num?)?.toDouble(),
                note: '${r['note'] ?? ''}',
              ),
      ],
      rooms: [
        for (final r in (j['rooms'] as List? ?? const []))
          RoomType(
            r['name'] as String,
            (r['price'] as num).toDouble(),
            id: (r['id'] as num?)?.toInt(),
            adults: (r['adults'] as num?)?.toInt(),
            children: (r['children'] as num?)?.toInt(),
            units: (r['units'] as num?)?.toInt(),
            beds: (r['beds'] as num?)?.toInt(),
            size: (r['size'] as num?)?.toInt(),
            minNights: (r['min_nights'] as num?)?.toInt(),
            description: '${r['description'] ?? ''}'.trim(),
            image: _text(r['image']),
            imageSizes: ImageSizes.fromJson(r['image_sizes']),
            images: [
              for (final u in (r['images'] as List? ?? const []))
                if (u is String && u.isNotEmpty) u,
            ],
          ),
      ],
      childPrice: (j['child_price'] as num?)?.toDouble(),
      addons: ServiceAddon.listFrom(j['addons']),
      slot: slot,
      startMinutes:
          (j['start_minutes'] as num?)?.toInt() ??
          (slot == DaySlot.fullDay ? 7 * 60 : 8 * 60),
      // Only what the portal recorded counts as a real start.
      scheduleKnown:
          isExperience && (known || wholeDay) && j['start_minutes'] != null,
      minAge: (j['min_age'] as num?)?.toInt(),
      minPax: (j['min_pax'] as num?)?.toInt() ?? 1,
      maxPax: (j['max_pax'] as num?)?.toInt() ?? 20,
      thrill: j['thrill'] == null
          ? null
          : Thrill.values.byName(j['thrill'] as String),
      location: point ?? d.location,
      locationApprox: point == null,
      steps: [
        for (final s in (j['steps'] as List? ?? const []))
          if (s is Map && '${s['title'] ?? ''}'.trim().isNotEmpty)
            ServiceStep('${s['title']}'.trim(), '${s['detail'] ?? ''}'.trim()),
      ],
      excludes: [
        for (final e in (j['excludes'] as List? ?? const []))
          if ('$e'.trim().isNotEmpty) '$e'.trim(),
      ],
      houseRules: [
        for (final r in (j['policies'] as List? ?? const []))
          if (r is Map &&
              '${r['title'] ?? ''}'.trim().isNotEmpty &&
              '${r['content'] ?? ''}'.trim().isNotEmpty)
            ServiceNote('${r['title']}'.trim(), '${r['content']}'.trim()),
      ],
      checkIn: _text(j['check_in']),
      checkOut: _text(j['check_out']),
      securityDeposit: switch (j['security_deposit']) {
        final num d when d > 0 => d.toDouble(),
        final String d when (double.tryParse(d) ?? 0) > 0 => double.parse(d),
        _ => null,
      },
      offeredBy: switch ('${j['offered_by'] ?? ''}'.trim()) {
        '' => null,
        final name => name,
      },
      goodToKnow: [
        for (final f in (j['good_to_know'] as List? ?? const []))
          if (f is Map && '${f['question'] ?? ''}'.trim().isNotEmpty)
            ServiceNote(
              '${f['question']}'.trim(),
              '${f['answer'] ?? ''}'.trim(),
            ),
      ],
      stages: [
        for (final s in (j['stages'] as List? ?? const []))
          ServiceStage(
            (s['at'] as num).toInt(),
            s['title'] as String,
            s['detail'] as String? ?? '',
          ),
      ],
      board: switch (j['board']) {
        'full_board' => BoardBasis.fullBoard,
        'half_board' => BoardBasis.halfBoard,
        'bed_and_breakfast' => BoardBasis.bedAndBreakfast,
        _ => null,
      },
      packageNights: (j['package_nights'] as num?)?.toInt(),
      eventDates: [
        for (final d in (j['dates'] as List? ?? const []))
          if (DateTime.tryParse('$d') case final day?) day,
      ],
      eventStart: _text(j['start_time']) == null
          ? null
          : '${j['start_time']}'.substring(
              0,
              ('${j['start_time']}').length.clamp(0, 5),
            ),
      tickets: [
        for (final t in (j['tickets'] as List? ?? const []))
          if (t is Map && '${t['name'] ?? ''}'.trim().isNotEmpty)
            EventTicket(
              '${t['name']}'.trim(),
              (t['price'] as num?)?.toDouble() ?? 0,
            ),
      ],
    );
  }
}

/// The portal could not be reached, or answered with something unusable.
class PortalUnavailable implements Exception {
  const PortalUnavailable(this.reason);
  final String reason;

  @override
  String toString() => 'PortalUnavailable: $reason';
}

/// Fetches the catalogue from luxsav.com (which relays tsokaportal) and keeps
/// the last good copy on the phone.
class PortalCatalogueService {
  PortalCatalogueService._();

  /// Replaced in tests.
  static http.Client Function() clientFactory = http.Client.new;

  static const cacheKey = 'portal_snapshot_v1';

  /// The language the traveller reads the app in (`fr`), asked of the portal so
  /// LuxSav's own translations of its listings come back. Empty asks for the
  /// default. Where a listing has no translation the portal sends its default
  /// text, never a blank.
  static String language = '';

  static String get _lang =>
      language.isEmpty ? '' : 'lang=${Uri.encodeQueryComponent(language)}';
  static const _timeout = Duration(seconds: 20);

  static Future<PortalSnapshot> fetch() async {
    final base = TsokaTripService.baseUrl;
    if (base.isEmpty) throw const PortalUnavailable('no server configured');
    final client = clientFactory();
    try {
      final destinations = await _get(
        client,
        '$base/api/destinations${_lang.isEmpty ? '' : '?$_lang'}',
      );
      final places = (destinations['destinations'] as List? ?? const [])
          .cast<Map<String, dynamic>>();
      if (places.isEmpty) throw const PortalUnavailable('no destinations');
      final catalogues = await Future.wait([
        for (final p in places)
          _get(
            client,
            '$base/api/catalogue?location_id=${p['id']}'
            '${_lang.isEmpty ? '' : '&$_lang'}',
          ),
      ]);
      return PortalSnapshot(
        destinations: destinations,
        catalogues: {
          for (var i = 0; i < places.length; i++)
            (places[i]['id'] as num).toInt(): catalogues[i],
        },
        fetchedAt: DateTime.now().toUtc(),
      );
    } on PortalUnavailable {
      rethrow;
    } catch (e) {
      throw PortalUnavailable('$e');
    } finally {
      client.close();
    }
  }

  static Future<Map<String, dynamic>> _get(
    http.Client client,
    String url,
  ) async {
    final response = await client
        .get(Uri.parse(url), headers: const {'Accept': 'application/json'})
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw PortalUnavailable('$url answered ${response.statusCode}');
    }
    // Decoded as UTF-8 whatever the server says: names have dashes and accents.
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map<String, dynamic>) {
      throw PortalUnavailable('$url answered something unexpected');
    }
    return body;
  }

  static Future<PortalSnapshot?> readCache() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(cacheKey);
      if (raw == null) return null;
      return PortalSnapshot.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // A copy from an older build that no longer reads: start fresh.
      return null;
    }
  }

  static Future<void> writeCache(PortalSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cacheKey, jsonEncode(snapshot.toJson()));
  }
}
