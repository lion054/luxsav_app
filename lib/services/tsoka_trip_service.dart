import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/plan_untangle.dart';

/// Talks to luxsav.com's `POST /api/tanova/generate` — the JSON twin of the
/// web planner's `POST /results` (see `SearchController::tanovaApi` on the
/// PHP side, which itself proxies to tsokaportal). Each returned package
/// becomes a real [TanovaOption] backed by live [ServiceItem]s registered
/// into [Catalogue], so the rest of the app — editing, saving, PDF export,
/// wallet passes — treats it exactly like a sample plan; none of that code
/// needs to know the activity didn't come from the bundled catalogue.
class TsokaTripService {
  TsokaTripService._();

  /// Empty means "use local sample data" (`TanovaPlanner`) — the switch
  /// `MERGE_PLAN.md`'s Step 4 calls for. Set to a real luxsav.com base URL
  /// (e.g. `http://127.0.0.1:8000` for local dev against a locally-served
  /// luxsav + tsokaportal) to go live.
  static String baseUrl = '';

  static bool get isLive => baseUrl.isNotEmpty;

  /// How requests are made; tests replace it with a fake portal.
  static http.Client Function() clientFactory = http.Client.new;

  /// The date format luxsav.com's planner endpoints expect
  /// (`SearchController::normalizeDate`). Shared with [TanovaController],
  /// which sends the same platform request — one format, one place.
  static final platformDate = DateFormat('MM/dd/yyyy');

  /// Returns null on any failure (network, validation, no packages) so
  /// callers can fall back to `TanovaPlanner` the same way the design build
  /// always succeeds, rather than surfacing a raw HTTP error mid-search.
  static Future<List<TanovaOption>?> generate({
    required Destination destination,
    required int days,
    required Party party,
    required double budget,
    DateTime? start,
  }) async {
    if (!isLive) return null;

    final first = start ?? DateTime.now().add(const Duration(days: 30));
    final startDate = DateTime(first.year, first.month, first.day);
    final endDate = startDate.add(Duration(days: days > 1 ? days - 1 : 1));

    final client = clientFactory();
    try {
      final response = await client
          .post(
            Uri.parse('$baseUrl/api/tanova/generate'),
            headers: const {'Accept': 'application/json'},
            body: {
              // The portal's own id for the place (destinations come from it).
              'location_id': '${destination.id}',
              'daterange':
                  '${platformDate.format(startDate)} - ${platformDate.format(endDate)}',
              'max_pax': '${party.size}',
              'budget': budget.round().toString(),
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final packages = json['packages'] as List?;
      final token = json['token'] as String?;
      if (packages == null || packages.isEmpty || token == null) return null;

      final options = <TanovaOption>[];
      for (var i = 0; i < packages.length; i++) {
        options.add(
          await _toOption(
            packages[i] as Map<String, dynamic>,
            number: i + 1,
            destination: destination,
            party: party,
            budget: budget,
            startDate: startDate,
            token: token,
          ),
        );
      }
      return options;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  static Future<TanovaOption> _toOption(
    Map<String, dynamic> pkg, {
    required int number,
    required Destination destination,
    required Party party,
    required double budget,
    required DateTime startDate,
    required String token,
  }) async {
    final itinerary = (pkg['itinerary'] as List?) ?? const [];
    final liveItems = <ServiceItem>[];
    final days = <PlanDay>[];
    // The tables this trip already eats at, so none comes up twice.
    final tables = <int>{};

    for (final rawDay in itinerary) {
      final day = rawDay as Map<String, dynamic>;
      final activities = (day['activities'] as List?) ?? const [];
      final items = <PlanItem>[];

      for (var i = 0; i < activities.length; i++) {
        final a = activities[i] as Map<String, dynamic>;

        // A meal is one of the vendor's own restaurants, from the catalogue.
        if (a['type'] == 'Restaurant') {
          var restaurant = Catalogue.restaurantById(
            (a['restaurant_id'] as num?)?.toInt(),
          );
          if (restaurant == null) continue;
          final at =
              _minutes(a['time'] as String?) ?? restaurant.asStop.startMinutes;
          // The planner chose one the trip already has: another that is
          // open then, LuxSav's own first, when the place has one.
          if (tables.contains(restaurant.id)) {
            final others = Catalogue.restaurantsFor(destination.id).where(
              (r) => !tables.contains(r.id) && r.isOpenDuring(at, at + 90),
            );
            restaurant =
                others.where((r) => !r.isOpenData).firstOrNull ??
                others.firstOrNull ??
                restaurant;
          }
          tables.add(restaurant.id);
          final stop = restaurant.asStop;
          items.add(
            PlanItem.of(
              stop,
              slot: DayPlanner.slotAt(stop, at),
            ).copyWith(startMinutes: at),
          );
          continue;
        }

        // The portal names the catalogue entry it chose, so the app opens the
        // one it already has (with its photos, details and booking). Only an
        // entry the app doesn't know is built from what the portal said.
        final known = Catalogue.service(a['service_id'] as String? ?? '');
        if (known != null) {
          // At the time the planner gave it, when it gave one.
          final at = _minutes(a['time'] as String?);
          final item = PlanItem.of(
            known,
            slot: at == null ? null : DayPlanner.slotAt(known, at),
          );
          items.add(at == null ? item : item.copyWith(startMinutes: at));
          continue;
        }
        final service = ServiceItem(
          id: 'tsoka:$token:${day['day']}:$i',
          category: ServiceCategory.activity,
          subtype: '',
          name: a['name'] as String? ?? '',
          destinationId: destination.id,
          price: (a['cost'] as num?)?.toDouble() ?? 0,
          priceUnit: 'per person',
          durationHours: (a['duration'] as num?)?.round(),
          type: a['type'] as String? ?? 'Activity',
          image: a['image'] as String?,
          description: a['description'] as String? ?? '',
          slot: _slotFor(a['time'] as String?),
        );
        liveItems.add(service);
        items.add(PlanItem.of(service));
      }
      days.add(PlanDay(items: items));
    }

    final stays = <PlanStay>[];
    final hotel = pkg['hotel'] as Map<String, dynamic>?;
    if (hotel != null) {
      final nights = days.length > 1 ? days.length - 1 : 0;
      // The listing the app already has for it, for its photos and rating;
      // the price is the one Tanova quoted for these nights.
      final listed = hotel['id'] == null
          ? null
          : Catalogue.service('stay-${hotel['id']}');
      final stayService = ServiceItem(
        id: 'tsoka:$token:hotel',
        category: ServiceCategory.stay,
        subtype: hotel['type'] as String? ?? listed?.subtype ?? 'room',
        name: hotel['name'] as String? ?? listed?.name ?? '',
        destinationId: destination.id,
        price: (hotel['cost_per_night'] as num?)?.toDouble() ?? 0,
        priceUnit: 'per night',
        image: hotel['image'] as String? ?? listed?.image,
        imageSizes: listed?.imageSizes,
        imageColour: listed?.imageColour,
        rating: listed?.rating,
        type: listed?.type ?? '',
        description: listed?.description ?? '',
        address: listed?.address ?? '',
        cancellation: listed?.cancellation,
        location: listed?.location,
      );
      liveItems.add(stayService);
      if (nights > 0) {
        stays.add(
          PlanStay(
            service: stayService,
            rooms: (hotel['rooms'] as num?)?.toInt() ?? party.suggestedRooms,
            nights: nights,
          ),
        );
      }
    }

    await Catalogue.registerLiveServices(liveItems);

    final dayCount = days.isEmpty ? 1 : days.length;
    // Two things at the same time are put one after the other, not flagged.
    final plan = PlanUntangle.apply(
      TripPlan(
        id: 'tsoka:$token:$number',
        title:
            '${dayCount == 1 ? '1 Day' : '$dayCount Days'} ${destination.name} Explorer',
        destination: destination,
        startDate: startDate,
        party: party,
        days: days,
        stays: stays,
        budget: budget,
      ),
    );

    return TanovaOption(
      number: number,
      badge: number == 1 ? PackageBadge.topPick : null,
      style: PlanStyle.balanced,
      plan: plan,
    );
  }

  static int? _minutes(String? hhmm) {
    final p = hhmm?.split(':');
    if (p == null || p.length < 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    return h == null || m == null ? null : h * 60 + m;
  }

  static DaySlot _slotFor(String? time) {
    if (time == null) return DaySlot.morning;
    final hour = int.tryParse(time.split(':').first) ?? 9;
    if (hour < 12) return DaySlot.morning;
    if (hour < 17) return DaySlot.afternoon;
    return DaySlot.evening;
  }
}
