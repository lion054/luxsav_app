import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/services/location_service.dart';
import 'package:luxsav_companion/services/nearby_places_service.dart';
import 'package:luxsav_companion/services/weather_service.dart';

/// A weather reading for tests, in a place two hours ahead of UTC (like Harare).
///
/// [placeNow] is the place's wall-clock time (a UTC DateTime that prints as
/// written). The reading is stamped as fetched just now.
WeatherSnapshot fakeWeather({
  required DateTime placeNow,
  double temp = 24,
  double feels = 25,
  double hi = 27,
  double lo = 14,
  int rain = 10,
  WeatherCondition condition = WeatherCondition.partlyCloudy,
  int sunsetHour = 17,
  int sunsetMinute = 52,
  double windKph = 12,
  bool isDay = true,
  Duration offset = const Duration(hours: 2),
  DateTime? fetchedAt,
  double tomorrowHi = 28,
  int tomorrowRain = 5,
  WeatherCondition tomorrowCondition = WeatherCondition.sunny,
}) {
  final day0 = DateTime.utc(placeNow.year, placeNow.month, placeNow.day);
  DayWeather day(DateTime d, double h, int r, WeatherCondition c) => DayWeather(
    date: d,
    hiC: h,
    loC: lo,
    rainProb: r,
    condition: c,
    sunrise: DateTime.utc(d.year, d.month, d.day, 6, 12),
    sunset: DateTime.utc(d.year, d.month, d.day, sunsetHour, sunsetMinute),
    uvMax: 9,
  );
  return WeatherSnapshot(
    tempC: temp,
    feelsC: feels,
    windKph: windKph,
    humidity: 40,
    condition: condition,
    isDay: isDay,
    utcOffset: offset,
    fetchedAt: fetchedAt ?? DateTime.now().toUtc(),
    days: [
      day(day0, hi, rain, condition),
      day(
        day0.add(const Duration(days: 1)),
        tomorrowHi,
        tomorrowRain,
        tomorrowCondition,
      ),
    ],
    hours: [
      for (var h = 0; h < 48; h++)
        HourWeather(
          time: day0.add(Duration(hours: h)),
          tempC: temp - ((h % 24) - 14).abs() * 0.5,
          rainProb: rain,
          condition: condition,
          isDay: (h % 24) >= 6 && (h % 24) < sunsetHour,
        ),
    ],
  );
}

/// A weather service that returns what it is given and counts its calls.
class FakeWeatherService implements WeatherService {
  FakeWeatherService(this.next);

  WeatherSnapshot? next;
  Object? error;
  int calls = 0;
  GeoPoint? lastPlace;

  @override
  Future<WeatherSnapshot> fetch(GeoPoint place) async {
    calls++;
    lastPlace = place;
    if (error != null) throw error!;
    return next!;
  }
}

/// A location service that reports what it is told.
class FakeLocationService implements LocationService {
  FakeLocationService(this.fix, {this.askedFix});

  LocationFix fix;

  /// What the permission prompt results in, when it is shown.
  LocationFix? askedFix;
  int asks = 0;

  @override
  Future<LocationStatus> status() async => fix.status;

  @override
  Future<LocationFix> locate({bool ask = false}) async {
    if (ask && fix.status == LocationStatus.denied && askedFix != null) {
      asks++;
      fix = askedFix!;
    }
    return fix;
  }
}

/// Harare, the middle of town.
const harare = GeoPoint(-17.8252, 31.0335);

/// Restaurants for tests: returns what it is given, or fails.
class FakeNearbyPlacesService implements NearbyPlacesService {
  FakeNearbyPlacesService(this.places, {this.fail = false});

  List<NearbyPlace> places;
  bool fail;
  int calls = 0;

  @override
  Future<List<NearbyPlace>> food(GeoPoint around) async {
    calls++;
    if (fail) throw Exception('offline');
    return places;
  }
}
