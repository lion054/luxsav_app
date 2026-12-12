import 'dart:async';

import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/live_day.dart';
import 'package:luxsav_companion/services/location_service.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/nearby_places_service.dart';
import 'package:luxsav_companion/services/place_resolver.dart';
import 'package:luxsav_companion/services/weather_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which list the card shows under the button.

enum FoodStatus { idle, loading, ready, failed }

enum NearYouStatus {
  /// Not started.
  idle,
  loading,

  /// In a LuxSav destination, with weather.
  ready,

  /// Location has not been asked for yet.
  needsLocation,

  /// Location is off or refused; the traveller can still pick a place.
  locationDenied,

  /// Located, but not in any LuxSav destination.
  notNear,

  /// In a destination, but the weather could not be had.
  weatherUnavailable,
}

/// What the Near You card knows: where the traveller is, what the weather is
/// there, the place's own clock, and what to suggest. The card only draws it.
///
/// Services are injectable, so tests (and the template with no signal) can
/// supply their own.
class NearYouController extends GetxController {
  NearYouController({
    LocationService? location,
    WeatherService? weather,
    NearbyPlacesService? places,
    DateTime Function()? clock,
  }) : _location = location,
       _weatherService = weather,
       _placesService = places,
       _clock = clock ?? DateTime.now;

  /// Off in tests, where a running timer would outlive the test.
  static bool tickerEnabled = true;

  static const _placeKey = 'luxsav_near_you_place_v1';
  static const _askedKey = 'luxsav_location_asked_v1';

  final LocationService? _location;
  final WeatherService? _weatherService;
  final NearbyPlacesService? _placesService;
  final DateTime Function() _clock;

  LocationService get location => _location ?? LocationService.current;
  WeatherService get weatherService =>
      _weatherService ?? WeatherService.current;

  NearbyPlacesService get placesService =>
      _placesService ?? NearbyPlacesService.current;

  NearYouStatus status = NearYouStatus.idle;

  FoodStatus foodStatus = FoodStatus.idle;
  List<NearbyPlace> food = const [];

  /// The destination the card is about: where they are, or the one they chose.
  Destination? destination;

  /// The traveller chose the place by hand instead of using location.
  bool manual = false;

  /// Their position, when location gave one. Kept on the phone.
  GeoPoint? position;

  /// The nearest destination when they are not in one.
  ResolvedPlace? far;

  WeatherSnapshot? weather;
  NearYouSuggestion? suggestion;

  /// The best golden-hour activity right now, for pairing with dinner in
  /// "Tonight". Null outside the evening window.
  NearYouPick? sunsetPick;

  /// A trip of theirs that covers today in this destination, if any.
  TripPlan? tripToday;

  bool _loaded = false;
  Timer? _timer;
  DateTime? _lastRecompute;

  DateTime get now => _clock();

  /// The place's wall-clock time now (held as UTC so it prints as written). With
  /// no weather to say what the offset is, it is the phone's own clock.
  DateTime get placeNow {
    final w = weather;
    if (w != null) return w.placeNow(now);
    final l = now.toLocal();
    return DateTime.utc(l.year, l.month, l.day, l.hour, l.minute, l.second);
  }

  NearYouMood? get mood {
    final w = weather;
    return w == null ? null : NearYouService.moodFor(w, placeNow);
  }

  /// Older than this and the weather line says how old it is.
  static const staleAfter = Duration(minutes: 45);

  bool get stale => (weather?.age(now) ?? Duration.zero) > staleAfter;

  Set<String> get _interests => Get.isRegistered<AccountController>()
      ? Get.find<AccountController>().profile.interests
      : const {};

  /// Starts on first use (when Today first shows the card).
  Future<void> ensureLoaded() async {
    if (!_loaded) await load();
  }

  Future<void> load({bool ask = false}) async {
    _loaded = true;
    status = NearYouStatus.loading;
    update();

    final prefs = await SharedPreferences.getInstance();
    if (ask) await prefs.setBool(_askedKey, true);

    Destination? dest;
    position = null;
    far = null;
    manual = false;

    final savedId = prefs.getInt(_placeKey);
    if (savedId != null && !ask) {
      dest = Catalogue.destinations.where((d) => d.id == savedId).firstOrNull;
      manual = dest != null;
    }

    if (dest == null) {
      final fix = await location.locate(ask: ask);
      if (fix.status == LocationStatus.granted && fix.point != null) {
        position = fix.point;
        final nearest = PlaceResolver.nearest(fix.point!);
        if (nearest != null && nearest.km <= PlaceResolver.radiusKm) {
          dest = nearest.destination;
        } else {
          far = nearest;
          destination = null;
          await _fetchWeather(far?.destination.location);
          status = NearYouStatus.notNear;
          update();
          return;
        }
      } else {
        final asked = prefs.getBool(_askedKey) ?? false;
        destination = null;
        status = fix.status == LocationStatus.denied && !asked
            ? NearYouStatus.needsLocation
            : NearYouStatus.locationDenied;
        update();
        return;
      }
    }

    destination = dest;
    await _fetchWeather(position ?? dest.location);
    status = weather == null
        ? NearYouStatus.weatherUnavailable
        : NearYouStatus.ready;
    _recompute();
    _startTicker();
    // Restaurants come only from LuxSav's own catalogue (added in the
    // portal), never from OpenStreetMap, so nothing is looked up here.
    foodStatus = FoodStatus.idle;
    food = const [];
    update();
  }

  /// Restaurants and cafés around the traveller (or the middle of town).
  Future<void> loadFood() async {
    final at = position ?? destination?.location;
    if (at == null) return;
    foodStatus = FoodStatus.loading;
    update();
    try {
      food = await placesService.food(at);
      foodStatus = FoodStatus.ready;
    } catch (_) {
      food = const [];
      foodStatus = FoodStatus.failed;
    }
    update();
  }

  Future<void> _fetchWeather(GeoPoint? at) async {
    weather = null;
    if (at == null) return;
    try {
      weather = await weatherService.fetch(at);
    } catch (_) {
      weather = null;
    }
  }

  /// Use a place from the list instead of location. Remembered.
  Future<void> choosePlace(Destination d) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_placeKey, d.id);
    await load();
  }

  /// Back to using location (asks for it if it hasn't been answered).
  Future<void> useMyLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_placeKey);
    await load(ask: true);
  }

  /// Try the weather again.
  Future<void> retry() => load();

  void _recompute() {
    final d = destination;
    final w = weather;
    _lastRecompute = now;
    if (d == null || w == null) {
      suggestion = null;
      sunsetPick = null;
    } else {
      suggestion = NearYouService.suggest(
        destination: d,
        weather: w,
        placeNow: placeNow,
        from: position,
        interests: _interests,
      );
      sunsetPick = NearYouService.sunsetPick(
        destination: d,
        weather: w,
        placeNow: placeNow,
        from: position,
        interests: _interests,
      );
    }
    tripToday = d == null ? null : _tripCovering(d);
    _checkOccasion(d);
  }

  /// A public holiday or festival coming up here, noticed once per date.
  void _checkOccasion(Destination? d) {
    if (d == null || !Get.isRegistered<NotificationsController>()) return;
    final country = Catalogue.countryOf(d.country);
    final next = country?.nextOccasion(now);
    if (next == null) return;
    Get.find<NotificationsController>().occasionNear(
      next.$1.name,
      country!.name,
      next.$2,
    );
  }

  /// A trip to [d] whose dates include the place's today.
  TripPlan? _tripCovering(Destination d) {
    if (!Get.isRegistered<PlansController>()) return null;
    final today = DateTime.utc(placeNow.year, placeNow.month, placeNow.day);
    TripPlan? found;
    for (final p in Get.find<PlansController>().plans) {
      if (p.destination.id != d.id || p.status == PlanStatus.finished) continue;
      final start = DateTime.utc(
        p.startDate.year,
        p.startDate.month,
        p.startDate.day,
      );
      final end = DateTime.utc(p.endDate.year, p.endDate.month, p.endDate.day);
      if (today.isBefore(start) || today.isAfter(end)) continue;
      // A booked trip wins over a draft for the same days.
      if (p.status == PlanStatus.booked) return p;
      found ??= p;
    }
    return found;
  }

  /// Where a booked trip stands right now, when one covers today here.
  LiveDay? get live {
    final p = tripToday;
    if (p == null) return null;
    return LiveDay.of(p, placeNow, me: position, weather: weather);
  }

  /// Which day of [tripToday] it is (0 = the first).
  int? get tripDayIndex {
    final p = tripToday;
    if (p == null) return null;
    final today = DateTime.utc(placeNow.year, placeNow.month, placeNow.day);
    final start = DateTime.utc(
      p.startDate.year,
      p.startDate.month,
      p.startDate.day,
    );
    return today.difference(start).inDays;
  }

  /// Re-run the picks (after plans change, for one).
  void refreshPicks() {
    _recompute();
    update();
  }

  // The clock: ticks on the minute, and refreshes the picks and weather now and
  // then, so the headline changes as the day goes on.
  void _startTicker() {
    _timer?.cancel();
    if (!tickerEnabled) return;
    _timer = Timer(Duration(seconds: 60 - now.second), () {
      _tick();
      _timer = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
    });
  }

  void _tick() {
    final last = _lastRecompute;
    if (last == null || now.difference(last) >= const Duration(minutes: 15)) {
      _recompute();
      if (stale) _refreshQuietly();
    }
    update();
  }

  Future<void> _refreshQuietly() async {
    final at = position ?? destination?.location;
    if (at == null) return;
    try {
      weather = await weatherService.fetch(at);
      _recompute();
      update();
    } catch (_) {
      // Keep showing what we have, marked as stale.
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}
