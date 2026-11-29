import 'dart:convert';

import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/services/weather_service.dart';

/// A day trip search's answer: the trips that fit, best first, and where to eat
/// for the occasion.
class DayTripResult {
  const DayTripResult(this.trips, this.restaurants);

  final List<ServiceItem> trips;
  final List<Restaurant> restaurants;
}

/// One day in one place, planned by the portal (through luxsav.com's
/// `/api/tanova/day` and `/day-trips`). The portal chooses the stops from the
/// vendor's catalogue and says when each one starts; the app looks the ids up
/// in the catalogue it already has and shows them like any other plan.
///
/// Every call returns null on any failure (network, refusal, nothing usable),
/// so the screen can say so and offer to try again instead of showing a plan
/// made up on the phone.
class TsokaPlannerService {
  TsokaPlannerService._();

  static const _timeout = Duration(seconds: 20);

  static String _when(DayWhen w) => switch (w) {
    DayWhen.rest => 'rest',
    DayWhen.morning => 'morning',
    DayWhen.afternoon => 'afternoon',
    DayWhen.evening => 'evening',
    DayWhen.fullDay => 'full_day',
  };

  /// `DayTheme.nightOut` is `night_out` on the wire.
  static String occasionId(DayTheme t) => t.name.replaceAllMapped(
    RegExp('[A-Z]'),
    (m) => '_${m[0]!.toLowerCase()}',
  );

  static DayStyle? _style(String? s) => switch (s) {
    'best_fit' => DayStyle.bestFit,
    'easiest' => DayStyle.easiest,
    'adventurous' => DayStyle.adventurous,
    _ => null,
  };

  static List<Map<String, Object?>> _party(Party party) => [
    for (final t in party.travellers) {'age': t.age, 'child': t.isChild},
  ];

  static Future<Map<String, dynamic>?> _post(
    String path,
    Map<String, Object?> body,
  ) async {
    if (!TsokaTripService.isLive) return null;
    final client = TsokaTripService.clientFactory();
    try {
      final response = await client
          .post(
            Uri.parse('${TsokaTripService.baseUrl}$path'),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      if (response.statusCode != 200) return null;
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  /// The options for [request], or null when the portal could not be reached.
  /// An empty list means it could, and nothing fits.
  static Future<List<DayOption>?> dayPlan(
    DayRequest request,
    WeatherSnapshot? weather,
    DateTime placeNow,
  ) async {
    final useTomorrow =
        request.tomorrow && weather != null && weather.tomorrow != null;
    final day = weather == null
        ? null
        : (useTomorrow ? weather.tomorrow! : weather.today);
    final date = day == null
        ? DateTime(placeNow.year, placeNow.month, placeNow.day)
        : DateTime(day.date.year, day.date.month, day.date.day);

    final json = await _post('/api/tanova/day', {
      'location_id': request.destination.id,
      'date':
          '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}',
      'when': _when(request.when),
      'tomorrow': request.tomorrow,
      'now_minutes': DayPlanner.minutesOf(placeNow),
      'party': _party(request.party),
      if (request.budget != null) 'budget': request.budget,
      if (request.theme != null) 'occasion': occasionId(request.theme!),
      'interests': request.interests.toList(),
      if (request.from != null)
        'from': {'lat': request.from!.lat, 'lng': request.from!.lng},
      if (day != null)
        'weather': {
          'fit': day.fit.name,
          'sunset_minutes': DayPlanner.minutesOf(day.sunset),
        },
    });
    final raw = json?['data'] ?? json;
    final options = (raw is Map ? raw['options'] : null) as List?;
    if (options == null) return null;

    final out = <DayOption>[];
    for (final o in options) {
      final style = _style(o['style'] as String?);
      if (style == null) continue;
      final items = <PlanItem>[];
      for (final stop in (o['stops'] as List? ?? const [])) {
        final service = Catalogue.service(stop['service_id'] as String);
        final start = (stop['start_minutes'] as num?)?.toInt();
        // A stop the app doesn't know is left out rather than guessed at.
        if (service == null || start == null) continue;
        items.add(
          PlanItem.of(
            service,
            slot: DayPlanner.slotAt(service, start),
          ).copyWith(startMinutes: start),
        );
      }
      if (items.isEmpty) continue;
      out.add(DayPlanner.fromStops(request, weather, date, style, items));
    }
    return out;
  }

  /// The day trips for a search, or null when the portal could not be reached.
  static Future<DayTripResult?> dayTrips({
    required Destination destination,
    required Party party,
    required double budget,
    String? start,
    String? end,
    DayTheme? theme,
  }) async {
    final json = await _post('/api/tanova/day-trips', {
      'location_id': destination.id,
      'party': _party(party),
      if (budget > 0) 'budget': budget,
      'start': ?start,
      'end': ?end,
      if (theme != null) 'occasion': occasionId(theme),
    });
    final raw = json?['data'] ?? json;
    if (raw is! Map || raw['trips'] is! List) return null;

    return DayTripResult(
      [
        for (final id in raw['trips'] as List)
          if (Catalogue.service('$id') case final s?) s,
      ],
      [
        for (final id in (raw['restaurants'] as List? ?? const []))
          if (Catalogue.restaurantById(Catalogue.restaurantIdOf('$id'))
              case final r?)
            r,
      ],
    );
  }
}
