import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:luxsav_companion/models/geo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The seven conditions luxsav.com's Tanova uses (`TanovaEngine::weatherCondition`),
/// so the app and the portal describe the weather the same way.
enum WeatherCondition {
  sunny,
  partlyCloudy,
  cloudy,
  foggy,
  rainy,
  snowy,
  stormy,
}

/// From an Open-Meteo (WMO) weather code, exactly as the portal maps it.
WeatherCondition conditionFromCode(int code) {
  if (code == 0) return WeatherCondition.sunny;
  if (code <= 2) return WeatherCondition.partlyCloudy;
  if (code == 3) return WeatherCondition.cloudy;
  if (code >= 45 && code <= 48) return WeatherCondition.foggy;
  if (code >= 71 && code <= 77) return WeatherCondition.snowy;
  if (code >= 85 && code <= 86) return WeatherCondition.snowy;
  if (code >= 51 && code <= 82) return WeatherCondition.rainy;
  if (code >= 95) return WeatherCondition.stormy;
  return WeatherCondition.cloudy;
}

/// What kind of day it suits, by the portal's rules: rain or a storm means
/// indoors; heat means water; cold means indoors; otherwise outdoors.
enum WeatherFit { indoor, water, outdoor }

class WeatherRules {
  WeatherRules._();

  static const rainyAbove = 60;
  static const hotAbove = 33.0;
  static const coldBelow = 15.0;

  static WeatherFit fit({
    required WeatherCondition condition,
    required int rainProb,
    required double hiC,
  }) {
    if (rainProb > rainyAbove || condition == WeatherCondition.stormy) {
      return WeatherFit.indoor;
    }
    if (hiC > hotAbove) return WeatherFit.water;
    if (hiC < coldBelow) return WeatherFit.indoor;
    return WeatherFit.outdoor;
  }
}

/// One day's outlook. Times are the place's wall-clock time, held in UTC
/// DateTimes so they print as written whatever the phone's own timezone is.
class DayWeather {
  const DayWeather({
    required this.date,
    required this.hiC,
    required this.loC,
    required this.rainProb,
    required this.condition,
    required this.sunrise,
    required this.sunset,
    required this.uvMax,
  });

  final DateTime date;
  final double hiC;
  final double loC;
  final int rainProb;
  final WeatherCondition condition;
  final DateTime sunrise;
  final DateTime sunset;
  final double uvMax;

  WeatherFit get fit =>
      WeatherRules.fit(condition: condition, rainProb: rainProb, hiC: hiC);

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'hi': hiC,
    'lo': loC,
    'rain': rainProb,
    'cond': condition.name,
    'sunrise': sunrise.toIso8601String(),
    'sunset': sunset.toIso8601String(),
    'uv': uvMax,
  };

  factory DayWeather.fromJson(Map<String, dynamic> j) => DayWeather(
    date: DateTime.parse(j['date']),
    hiC: (j['hi'] as num).toDouble(),
    loC: (j['lo'] as num).toDouble(),
    rainProb: (j['rain'] as num).toInt(),
    condition: WeatherCondition.values.byName(j['cond']),
    sunrise: DateTime.parse(j['sunrise']),
    sunset: DateTime.parse(j['sunset']),
    uvMax: (j['uv'] as num).toDouble(),
  );
}

class HourWeather {
  const HourWeather({
    required this.time,
    required this.tempC,
    required this.rainProb,
    required this.condition,
    required this.isDay,
  });

  final DateTime time;
  final double tempC;
  final int rainProb;
  final WeatherCondition condition;
  final bool isDay;

  Map<String, dynamic> toJson() => {
    't': time.toIso8601String(),
    'c': tempC,
    'r': rainProb,
    'k': condition.name,
    'd': isDay,
  };

  factory HourWeather.fromJson(Map<String, dynamic> j) => HourWeather(
    time: DateTime.parse(j['t']),
    tempC: (j['c'] as num).toDouble(),
    rainProb: (j['r'] as num).toInt(),
    condition: WeatherCondition.values.byName(j['k']),
    isDay: j['d'] as bool,
  );
}

/// Right now, the next hours, and today and tomorrow, for one place.
class WeatherSnapshot {
  const WeatherSnapshot({
    required this.tempC,
    required this.feelsC,
    required this.windKph,
    required this.humidity,
    required this.condition,
    required this.isDay,
    required this.utcOffset,
    required this.fetchedAt,
    required this.days,
    required this.hours,
  });

  final double tempC;
  final double feelsC;
  final double windKph;
  final int humidity;
  final WeatherCondition condition;
  final bool isDay;

  /// The place's offset from UTC.
  final Duration utcOffset;

  /// When we got it (a real UTC time), so a stale reading can say so.
  final DateTime fetchedAt;
  final List<DayWeather> days;
  final List<HourWeather> hours;

  DayWeather get today => days.first;
  DayWeather? get tomorrow => days.length > 1 ? days[1] : null;

  /// The place's wall-clock time now (a UTC DateTime that prints as written).
  DateTime placeNow([DateTime? now]) =>
      (now ?? DateTime.now()).toUtc().add(utcOffset);

  /// Daylight left today, or null after sunset.
  Duration? daylightLeft(DateTime placeNow) {
    final left = today.sunset.difference(placeNow);
    return left.isNegative ? null : left;
  }

  /// The next [count] hours, starting from this one.
  List<HourWeather> nextHours(DateTime placeNow, {int count = 5}) {
    final from = DateTime.utc(
      placeNow.year,
      placeNow.month,
      placeNow.day,
      placeNow.hour,
    );
    return [
      for (final h in hours)
        if (!h.time.isBefore(from)) h,
    ].take(count).toList();
  }

  /// How old this reading is.
  Duration age([DateTime? now]) =>
      (now ?? DateTime.now()).toUtc().difference(fetchedAt);

  Map<String, dynamic> toJson() => {
    'temp': tempC,
    'feels': feelsC,
    'wind': windKph,
    'hum': humidity,
    'cond': condition.name,
    'day': isDay,
    'offset': utcOffset.inSeconds,
    'fetched': fetchedAt.toIso8601String(),
    'days': [for (final d in days) d.toJson()],
    'hours': [for (final h in hours) h.toJson()],
  };

  factory WeatherSnapshot.fromJson(Map<String, dynamic> j) => WeatherSnapshot(
    tempC: (j['temp'] as num).toDouble(),
    feelsC: (j['feels'] as num).toDouble(),
    windKph: (j['wind'] as num).toDouble(),
    humidity: (j['hum'] as num).toInt(),
    condition: WeatherCondition.values.byName(j['cond']),
    isDay: j['day'] as bool,
    utcOffset: Duration(seconds: (j['offset'] as num).toInt()),
    fetchedAt: DateTime.parse(j['fetched']),
    days: [
      for (final d in j['days']) DayWeather.fromJson(d as Map<String, dynamic>),
    ],
    hours: [
      for (final h in j['hours'])
        HourWeather.fromJson(h as Map<String, dynamic>),
    ],
  );
}

/// Where weather comes from. The template asks Open-Meteo directly; at launch
/// it should go through the portal (one cached server, one set of terms).
abstract class WeatherService {
  static WeatherService current = CachedWeatherService(
    OpenMeteoWeatherService(),
  );

  Future<WeatherSnapshot> fetch(GeoPoint place);
}

/// Open-Meteo's forecast API, as luxsav.com's Tanova already uses it: no key.
/// Only coordinates rounded to about 1 km are sent.
///
/// Open-Meteo's free tier is meant for non-commercial use; check its terms
/// before launch.
class OpenMeteoWeatherService implements WeatherService {
  OpenMeteoWeatherService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<WeatherSnapshot> fetch(GeoPoint place) async {
    final p = place.rounded(2);
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '${p.lat}',
      'longitude': '${p.lng}',
      'current':
          'temperature_2m,apparent_temperature,relative_humidity_2m,is_day,weather_code,wind_speed_10m',
      'hourly': 'temperature_2m,precipitation_probability,weather_code,is_day',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset,uv_index_max',
      'timezone': 'auto',
      'forecast_days': '2',
      'wind_speed_unit': 'kmh',
    });
    final response = await _client
        .get(uri, headers: {'User-Agent': 'LuxSav Companion'})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw http.ClientException('Weather ${response.statusCode}', uri);
    }
    return parse(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Reads Open-Meteo's response. Times arrive as the place's own clock, with no
  /// zone, so they are kept as wall-clock UTC datetimes.
  static WeatherSnapshot parse(Map<String, dynamic> j, {DateTime? fetchedAt}) {
    // "2026-09-21T14:30" for a time, "2026-09-21" for a day: both are the
    // place's own clock, so read them as UTC to keep them exactly as written.
    DateTime wall(String iso) {
      final t = iso.split('Z').first;
      return DateTime.parse(t.length == 10 ? '${t}T00:00:00Z' : '${t}Z');
    }

    final cur = j['current'] as Map<String, dynamic>;
    final daily = j['daily'] as Map<String, dynamic>;
    final hourly = j['hourly'] as Map<String, dynamic>;

    double n(dynamic v) => (v as num?)?.toDouble() ?? 0;

    final days = <DayWeather>[
      for (var i = 0; i < (daily['time'] as List).length; i++)
        DayWeather(
          date: wall(daily['time'][i] as String),
          hiC: n(daily['temperature_2m_max'][i]),
          loC: n(daily['temperature_2m_min'][i]),
          rainProb: n(daily['precipitation_probability_max'][i]).round(),
          condition: conditionFromCode(n(daily['weather_code'][i]).toInt()),
          sunrise: wall(daily['sunrise'][i] as String),
          sunset: wall(daily['sunset'][i] as String),
          uvMax: n(daily['uv_index_max'][i]),
        ),
    ];
    final hours = <HourWeather>[
      for (var i = 0; i < (hourly['time'] as List).length; i++)
        HourWeather(
          time: wall(hourly['time'][i] as String),
          tempC: n(hourly['temperature_2m'][i]),
          rainProb: n(hourly['precipitation_probability'][i]).round(),
          condition: conditionFromCode(n(hourly['weather_code'][i]).toInt()),
          isDay: (hourly['is_day'][i] as num) == 1,
        ),
    ];
    return WeatherSnapshot(
      tempC: n(cur['temperature_2m']),
      feelsC: n(cur['apparent_temperature']),
      windKph: n(cur['wind_speed_10m']),
      humidity: n(cur['relative_humidity_2m']).round(),
      condition: conditionFromCode(n(cur['weather_code']).toInt()),
      isDay: (cur['is_day'] as num) == 1,
      utcOffset: Duration(seconds: n(j['utc_offset_seconds']).toInt()),
      fetchedAt: (fetchedAt ?? DateTime.now()).toUtc(),
      days: days,
      hours: hours,
    );
  }
}

/// Keeps the last reading for half an hour, so opening the app twice doesn't
/// ask twice, and falls back to an older one (up to a day) when offline.
class CachedWeatherService implements WeatherService {
  CachedWeatherService(this._inner, {this.ttl = const Duration(minutes: 30)});

  final WeatherService _inner;
  final Duration ttl;

  static const _key = 'luxsav_weather_v1';
  static const _staleLimit = Duration(hours: 24);

  /// One entry per ~10 km, so a walk across town reuses the reading.
  static String keyFor(GeoPoint p) =>
      '${p.lat.toStringAsFixed(1)},${p.lng.toStringAsFixed(1)}';

  @override
  Future<WeatherSnapshot> fetch(GeoPoint place) async {
    final prefs = await SharedPreferences.getInstance();
    final all = _read(prefs);
    final key = keyFor(place);
    final cached = all[key];
    if (cached != null && cached.age() < ttl) return cached;
    try {
      final fresh = await _inner.fetch(place);
      all[key] = fresh;
      await prefs.setString(
        _key,
        jsonEncode({for (final e in all.entries) e.key: e.value.toJson()}),
      );
      return fresh;
    } catch (_) {
      if (cached != null && cached.age() < _staleLimit) return cached;
      rethrow;
    }
  }

  Map<String, WeatherSnapshot> _read(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in m.entries)
          e.key: WeatherSnapshot.fromJson(e.value as Map<String, dynamic>),
      };
    } catch (_) {
      return {};
    }
  }
}
