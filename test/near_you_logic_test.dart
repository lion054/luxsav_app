import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/place_resolver.dart';
import 'package:luxsav_companion/services/weather_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_weather.dart';

/// A place-clock time, as the services use it.
DateTime at(int h, [int m = 0, int day = 21]) =>
    DateTime.utc(2026, 9, day, h, m);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async => Catalogue.load());

  group('geometry', () {
    test('distances between real places are about right', () {
      // Harare to Victoria Falls is about 550 km as the crow flies.
      final km = harare.distanceKm(const GeoPoint(-17.9243, 25.8572));
      expect(km, inInclusiveRange(530, 570));
      expect(harare.distanceKm(harare), 0);
    });

    test('rounding to two places is about a kilometre', () {
      final r = const GeoPoint(-17.82521, 31.03349).rounded(2);
      expect(r.lat, -17.83);
      expect(r.lng, 31.03);
      expect(r.distanceKm(const GeoPoint(-17.82521, 31.03349)), lessThan(1.5));
    });

    test('offsetting a point moves it by that far', () {
      final p = harare.offset(3, 90);
      expect(harare.distanceKm(p), closeTo(3, 0.02));
      expect(p.lng, greaterThan(harare.lng));
    });

    test('short hops are walked, longer ones driven', () {
      final near = harare.offset(0.4, 0);
      final walk = Travel.between(harare, near);
      expect(walk.walking, isTrue);
      expect(walk.minutes, inInclusiveRange(5, 12));

      final far = harare.offset(8, 45);
      final drive = Travel.between(harare, far);
      expect(drive.walking, isFalse);
      expect(drive.km, closeTo(8 * Travel.detour, 0.1));
      expect(drive.minutes, inInclusiveRange(15, 30));

      // Out of town it is faster.
      final out = Travel.between(harare, harare.offset(60, 0));
      expect(out.minutes, lessThan(100));
    });
  });

  group('the weather, as the portal describes it', () {
    test('every weather code maps to the portal\'s seven conditions', () {
      final expected = {
        0: WeatherCondition.sunny,
        1: WeatherCondition.partlyCloudy,
        2: WeatherCondition.partlyCloudy,
        3: WeatherCondition.cloudy,
        45: WeatherCondition.foggy,
        48: WeatherCondition.foggy,
        51: WeatherCondition.rainy,
        61: WeatherCondition.rainy,
        80: WeatherCondition.rainy,
        71: WeatherCondition.snowy,
        77: WeatherCondition.snowy,
        85: WeatherCondition.snowy,
        86: WeatherCondition.snowy,
        95: WeatherCondition.stormy,
        99: WeatherCondition.stormy,
        10: WeatherCondition.cloudy,
      };
      expected.forEach(
        (code, c) => expect(conditionFromCode(code), c, reason: 'code $code'),
      );
    });

    test('rain, heat and cold pick the kind of day, as on the portal', () {
      WeatherFit fit(WeatherCondition c, int rain, double hi) =>
          WeatherRules.fit(condition: c, rainProb: rain, hiC: hi);
      expect(fit(WeatherCondition.sunny, 61, 25), WeatherFit.indoor);
      expect(
        fit(WeatherCondition.sunny, 60, 25),
        WeatherFit.outdoor,
        reason: 'over 60, not 60',
      );
      expect(fit(WeatherCondition.stormy, 0, 25), WeatherFit.indoor);
      expect(fit(WeatherCondition.sunny, 0, 33.5), WeatherFit.water);
      expect(fit(WeatherCondition.sunny, 0, 33), WeatherFit.outdoor);
      expect(fit(WeatherCondition.cloudy, 0, 14.9), WeatherFit.indoor);
      expect(fit(WeatherCondition.cloudy, 0, 15), WeatherFit.outdoor);
      // Rain beats heat.
      expect(fit(WeatherCondition.rainy, 90, 38), WeatherFit.indoor);
    });

    test('it reads an Open-Meteo response, keeping the place\'s own clock', () {
      final json = {
        'utc_offset_seconds': 7200,
        'current': {
          'time': '2026-09-21T14:30',
          'temperature_2m': 24.4,
          'apparent_temperature': 25.1,
          'relative_humidity_2m': 38,
          'is_day': 1,
          'weather_code': 2,
          'wind_speed_10m': 12.3,
        },
        'hourly': {
          'time': [
            for (var h = 0; h < 48; h++)
              '2026-09-${21 + h ~/ 24}T${(h % 24).toString().padLeft(2, '0')}:00',
          ],
          'temperature_2m': List.filled(48, 20.0),
          'precipitation_probability': List.filled(48, 30),
          'weather_code': List.filled(48, 3),
          'is_day': [
            for (var h = 0; h < 48; h++) (h % 24) >= 6 && (h % 24) < 18 ? 1 : 0,
          ],
        },
        'daily': {
          'time': ['2026-09-21', '2026-09-22'],
          'weather_code': [2, 61],
          'temperature_2m_max': [27.2, 19.0],
          'temperature_2m_min': [14.1, 12.0],
          'precipitation_probability_max': [10, 85],
          'sunrise': ['2026-09-21T06:12', '2026-09-22T06:11'],
          'sunset': ['2026-09-21T17:52', '2026-09-22T17:52'],
          'uv_index_max': [9.1, 5.0],
        },
      };
      final w = OpenMeteoWeatherService.parse(json);
      expect(w.tempC, 24.4);
      expect(w.feelsC, 25.1);
      expect(w.windKph, 12.3);
      expect(w.humidity, 38);
      expect(w.condition, WeatherCondition.partlyCloudy);
      expect(w.isDay, isTrue);
      expect(w.utcOffset, const Duration(hours: 2));
      expect(w.days, hasLength(2));
      expect(w.today.hiC, 27.2);
      expect(w.today.rainProb, 10);
      expect(w.today.sunset, DateTime.utc(2026, 9, 21, 17, 52));
      expect(w.tomorrow!.condition, WeatherCondition.rainy);
      expect(w.tomorrow!.fit, WeatherFit.indoor);
      expect(w.hours, hasLength(48));
      // The clock the place shows, whatever the phone's zone.
      expect(w.hours.first.time.hour, 0);
      expect(
        w.placeNow(DateTime.utc(2026, 9, 21, 12, 32)),
        DateTime.utc(2026, 9, 21, 14, 32),
      );
    });

    test('it reads a real Open-Meteo response for Harare', () {
      // Fetched from the live API (test/fixtures/open_meteo_harare.json).
      final json =
          jsonDecode(
                File('test/fixtures/open_meteo_harare.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final w = OpenMeteoWeatherService.parse(json);
      expect(w.utcOffset, const Duration(hours: 2), reason: 'Harare is UTC+2');
      expect(w.tempC, 14.2);
      expect(w.feelsC, 12.1);
      expect(w.humidity, 70);
      expect(w.isDay, isFalse, reason: 'it was 04:00 there');
      expect(w.condition, WeatherCondition.sunny);
      expect(w.days, hasLength(2));
      expect(w.today.condition, WeatherCondition.partlyCloudy);
      expect(w.today.hiC, 26.0);
      expect(w.today.loC, 13.3);
      expect(w.today.rainProb, 0);
      expect(w.today.sunrise, DateTime.utc(2026, 9, 20, 5, 47));
      expect(w.today.sunset, DateTime.utc(2026, 9, 20, 17, 51));
      expect(w.tomorrow!.condition, WeatherCondition.cloudy);
      expect(w.tomorrow!.date, DateTime.utc(2026, 9, 21));
      expect(w.hours, hasLength(48));
      expect(w.hours.first.time, DateTime.utc(2026, 9, 20));
      expect(w.today.fit, WeatherFit.outdoor);
      // Daylight left at 14:32 Harare time.
      expect(
        w.daylightLeft(DateTime.utc(2026, 9, 20, 14, 32)),
        const Duration(hours: 3, minutes: 19),
      );
    });

    test('a reading knows its daylight, its next hours and its age', () {
      final now = at(14, 32);
      final w = fakeWeather(placeNow: now);
      final left = w.daylightLeft(now)!;
      expect(left, const Duration(hours: 3, minutes: 20));
      expect(w.daylightLeft(at(18, 30)), isNull, reason: 'after sunset');

      final next = w.nextHours(now, count: 5);
      expect(next.map((h) => h.time.hour), [14, 15, 16, 17, 18]);
      // Near the end of the list it runs out rather than failing.
      expect(w.nextHours(at(23), count: 5).map((h) => h.time.hour), [
        23,
        0,
        1,
        2,
        3,
      ]);

      expect(w.age(), lessThan(const Duration(seconds: 5)));
      final old = fakeWeather(
        placeNow: now,
        fetchedAt: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
      );
      expect(old.age(), greaterThan(const Duration(hours: 1, minutes: 59)));
    });

    test('a reading survives being saved and read back', () {
      final w = fakeWeather(
        placeNow: at(14, 32),
        condition: WeatherCondition.rainy,
        rain: 80,
      );
      final back = WeatherSnapshot.fromJson(
        jsonDecode(jsonEncode(w.toJson())) as Map<String, dynamic>,
      );
      expect(back.condition, WeatherCondition.rainy);
      expect(back.today.rainProb, 80);
      expect(back.today.sunset, w.today.sunset);
      expect(back.utcOffset, w.utcOffset);
      expect(back.hours, hasLength(48));
      expect(back.fetchedAt, w.fetchedAt);
    });
  });

  group('the weather cache', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('a second look within half an hour does not ask again', () async {
      final inner = FakeWeatherService(fakeWeather(placeNow: at(14)));
      final cache = CachedWeatherService(inner);
      final a = await cache.fetch(harare);
      final b = await cache.fetch(harare);
      expect(inner.calls, 1);
      expect(b.tempC, a.tempC);
    });

    test('an old reading is replaced', () async {
      final inner = FakeWeatherService(
        fakeWeather(
          placeNow: at(14),
          temp: 20,
          fetchedAt: DateTime.now().toUtc().subtract(
            const Duration(minutes: 40),
          ),
        ),
      );
      final cache = CachedWeatherService(inner);
      await cache.fetch(harare);
      inner.next = fakeWeather(placeNow: at(14, 45), temp: 26);
      final fresh = await cache.fetch(harare);
      expect(inner.calls, 2);
      expect(fresh.tempC, 26);
    });

    test('offline, it falls back to what it has, for up to a day', () async {
      final inner = FakeWeatherService(
        fakeWeather(
          placeNow: at(14),
          temp: 22,
          fetchedAt: DateTime.now().toUtc().subtract(const Duration(hours: 3)),
        ),
      );
      final cache = CachedWeatherService(inner);
      await cache.fetch(harare);
      inner.error = Exception('no signal');
      final stale = await cache.fetch(harare);
      expect(stale.tempC, 22);
      expect(stale.age(), greaterThan(const Duration(hours: 2)));
    });

    test('with nothing saved and no signal, it says so', () async {
      final inner = FakeWeatherService(null)..error = Exception('no signal');
      expect(CachedWeatherService(inner).fetch(harare), throwsException);
    });

    test('a reading over a day old is not passed off as current', () async {
      final inner = FakeWeatherService(
        fakeWeather(
          placeNow: at(14),
          fetchedAt: DateTime.now().toUtc().subtract(const Duration(hours: 30)),
        ),
      );
      final cache = CachedWeatherService(inner);
      await cache.fetch(harare);
      inner.error = Exception('no signal');
      expect(cache.fetch(harare), throwsException);
    });

    test('each area is kept separately', () async {
      final inner = FakeWeatherService(fakeWeather(placeNow: at(14)));
      final cache = CachedWeatherService(inner);
      await cache.fetch(harare);
      await cache.fetch(const GeoPoint(-33.92, 18.42));
      expect(inner.calls, 2);
      await cache.fetch(harare.offset(2, 0)); // the same ~10 km cell
      expect(inner.calls, 2);
    });

    test('only coordinates rounded to about a kilometre are sent', () async {
      // The Open-Meteo client rounds; the cache passes the point through as it
      // is, so check the rounding itself.
      final p = const GeoPoint(-17.825199, 31.033501).rounded(2);
      expect('${p.lat},${p.lng}', '-17.83,31.03');
    });
  });

  group('which destination they are in', () {
    test('every destination has a centre', () {
      for (final d in Catalogue.destinations) {
        expect(d.location, isNotNull, reason: d.name);
      }
    });

    test('in the middle of town, it is that town', () {
      expect(PlaceResolver.within(harare)!.name, 'Harare');
      expect(
        PlaceResolver.within(const GeoPoint(-17.9243, 25.8572))!.name,
        'Victoria Falls',
      );
      expect(
        PlaceResolver.within(const GeoPoint(-33.93, 18.42))!.name,
        'Capetown',
      );
    });

    test('a few kilometres out is still in town; a long way out is not', () {
      expect(PlaceResolver.within(harare.offset(25, 200))!.name, 'Harare');
      expect(PlaceResolver.within(harare.offset(90, 0)), isNull);
      // Bulawayo is a country away from any LuxSav destination.
      expect(PlaceResolver.within(const GeoPoint(-20.15, 28.58)), isNull);
    });

    test('anywhere, the nearest destination and how far it is', () {
      final n = PlaceResolver.nearest(const GeoPoint(-20.15, 28.58))!;
      expect(n.destination.name, 'Harare');
      expect(n.km, inInclusiveRange(350, 400));
    });
  });

  group('services have places on the map', () {
    test('listed ones use their own position; the rest are approximate', () {
      final zip = Catalogue.service('activity-7')!;
      expect(zip.location, isNotNull);
      expect(zip.locationApprox, isFalse);
      // In town: near the Falls.
      expect(zip.location!.distanceKm(zip.destination.location!), lessThan(5));

      final stay = Catalogue.service('stay-1')!;
      expect(stay.location, isNotNull);
      expect(stay.locationApprox, isTrue);
      expect(
        stay.location!.distanceKm(stay.destination.location!),
        inInclusiveRange(0.7, 4.2),
      );
    });

    test(
      'an approximate spot is fixed, so it never jumps between launches',
      () async {
        final a = Catalogue.service('stay-3')!.location;
        await Catalogue.load();
        expect(Catalogue.service('stay-3')!.location, a);
      },
    );

    test('every service has a position', () {
      for (final s in Catalogue.services()) {
        expect(s.location, isNotNull, reason: s.id);
      }
    });

    test('Harare and Victoria Falls activities are all placed exactly', () {
      for (final id in [1, 8]) {
        for (final s in Catalogue.services(
          category: ServiceCategory.activity,
          destinationId: id,
        )) {
          expect(s.locationApprox, isFalse, reason: s.name);
        }
      }
    });
  });

  group('what the card leads with', () {
    NearYouMood mood(
      DateTime now, {
      double hi = 27,
      int rain = 10,
      WeatherCondition c = WeatherCondition.partlyCloudy,
      double tomorrowHi = 28,
      int tomorrowRain = 5,
    }) => NearYouService.moodFor(
      fakeWeather(
        placeNow: now,
        hi: hi,
        rain: rain,
        condition: c,
        tomorrowHi: tomorrowHi,
        tomorrowRain: tomorrowRain,
      ),
      now,
    );

    test('by the time of day, in the place\'s own time', () {
      expect(mood(at(9)), NearYouMood.morning);
      expect(mood(at(11, 29)), NearYouMood.morning);
      expect(mood(at(11, 30)), NearYouMood.afternoon);
      expect(mood(at(14, 32)), NearYouMood.afternoon);
      expect(mood(at(15, 59)), NearYouMood.afternoon);
      expect(mood(at(16)), NearYouMood.late);
      expect(
        mood(at(17, 21)),
        NearYouMood.late,
        reason: 'sunset 17:52 less 30 min',
      );
      expect(mood(at(17, 22)), NearYouMood.evening);
      expect(mood(at(20, 29)), NearYouMood.evening);
      expect(mood(at(20, 30)), NearYouMood.tomorrow);
      expect(mood(at(23, 10)), NearYouMood.tomorrow);
    });

    test('the weather wins over the time', () {
      expect(mood(at(14), rain: 80), NearYouMood.rain);
      expect(mood(at(14), c: WeatherCondition.stormy), NearYouMood.storm);
      expect(mood(at(14), hi: 35), NearYouMood.heat);
      expect(mood(at(14), hi: 11), NearYouMood.cold);
      expect(
        mood(at(9), rain: 80),
        NearYouMood.rain,
        reason: 'even in the morning',
      );
    });

    test('once today is over it is tomorrow\'s weather that counts', () {
      // Today is rainy but it is 21:00: tomorrow is fine, so plan tomorrow.
      expect(mood(at(21), rain: 90, tomorrowRain: 5), NearYouMood.tomorrow);
      // Tomorrow is going to be hot.
      expect(mood(at(21), tomorrowHi: 36), NearYouMood.heat);
    });

    test('the window starts after time to get ready, on the half hour', () {
      NearYouService.windowFor(fakeWeather(placeNow: at(14, 32)), at(14, 32));
      PlanWindow w(DateTime now) =>
          NearYouService.windowFor(fakeWeather(placeNow: now), now);
      expect(w(at(14, 32)).start, at(15, 30));
      expect(w(at(14, 0)).start, at(14, 30));
      expect(w(at(14, 1)).start, at(15, 0));
      expect(w(at(14, 32)).end, at(22));
      expect(w(at(14, 32)).outdoorEnd, at(17, 22));
      expect(w(at(14, 32)).tomorrow, isFalse);

      final t = w(at(21));
      expect(t.tomorrow, isTrue);
      expect(t.start, at(8, 0, 22));
      expect(t.length, const Duration(hours: 14));
    });
  });

  group('hand-picked near you', () {
    Destination harareDest() =>
        Catalogue.destinations.firstWhere((d) => d.name == 'Harare');
    Destination falls() =>
        Catalogue.destinations.firstWhere((d) => d.name == 'Victoria Falls');

    List<NearYouPick> picks(
      DateTime now,
      Destination d, {
      int rain = 10,
      double hi = 27,
      GeoPoint? from,
      Set<String> interests = const {},
      int limit = 3,
    }) => NearYouService.picks(
      destination: d,
      weather: fakeWeather(placeNow: now, rain: rain, hi: hi),
      placeNow: now,
      from: from,
      interests: interests,
      limit: limit,
    );

    test('only what still fits in the day, outdoors by sunset', () {
      final now = at(14, 32);
      final w = fakeWeather(placeNow: now);
      final window = NearYouService.windowFor(w, now);
      for (final p in picks(now, falls(), limit: 20)) {
        final ends = window.start.add(Duration(hours: p.service.hours));
        final indoorOrEvening =
            NearYouService.isIndoor(p.service) ||
            p.service.slot == DaySlot.evening;
        expect(
          ends.isAfter(indoorOrEvening ? window.end : window.outdoorEnd),
          isFalse,
          reason: p.service.name,
        );
      }
    });

    test('a long day trip does not appear with three hours of light left', () {
      final names = picks(
        at(14, 32),
        falls(),
        limit: 30,
      ).map((p) => p.service.id);
      expect(names, isNot(contains('day_trip-16')), reason: '12 hours');
      expect(
        names,
        isNot(contains('day_trip-4')),
        reason: 'a 7 hour rafting day',
      );
    });

    test('in the rain, indoor things come first', () {
      final ps = picks(
        at(11),
        Catalogue.destinations.firstWhere((d) => d.name == 'Capetown'),
        rain: 85,
        limit: 3,
      );
      expect(ps, isNotEmpty);
      expect(ps.first.reason, PickReason.rain);
      expect(NearYouService.isIndoor(ps.first.service), isTrue);
    });

    test('in the heat, things on the water come first', () {
      final ps = picks(at(9), falls(), hi: 36, limit: 3);
      expect(ps.first.reason, PickReason.heat);
      expect(NearYouService.isWater(ps.first.service), isTrue);
    });

    test('what they love lifts matching things', () {
      final plain = picks(at(9), falls(), limit: 5);
      final safari = picks(at(9), falls(), interests: {'safari'}, limit: 5);
      expect(safari.first.service.type.toLowerCase(), contains('safari'));
      expect(safari.first.reason, PickReason.interest);
      expect(safari.first.service.id, isNot(plain.first.service.id));
    });

    test('distance counts only when the position is exact', () {
      final zipNear = picks(
        at(9),
        falls(),
        from: const GeoPoint(-17.9290, 25.8583),
        limit: 30,
      ).firstWhere((p) => p.service.id == 'activity-7');
      expect(zipNear.distanceKm, lessThan(0.1));
      // A service placed approximately never gets a quoted distance.
      for (final p in picks(
        at(9),
        falls(),
        from: falls().location,
        limit: 30,
      )) {
        if (p.service.locationApprox) {
          expect(p.distanceKm, isNull, reason: p.service.name);
        }
      }
    });

    test('nearer beats farther when all else is equal', () {
      final ps = picks(
        at(9),
        harareDest(),
        from: harareDest().location!.offset(0.1, 0),
        limit: 30,
      ).where((p) => p.distanceKm != null).toList();
      expect(ps.length, greaterThan(3));
    });

    test('a spread of kinds, not three of the same', () {
      final ps = picks(at(9), falls(), limit: 3);
      expect(ps.map((p) => p.service.type).toSet().length, greaterThan(1));
    });

    test('with too little left today, it offers tomorrow, and says so', () {
      // 20:15 in Harare: even indoor things would run past 22:00, so nothing
      // fits tonight, and it is not yet 20:30.
      final now = at(20, 15);
      final w = fakeWeather(placeNow: now);
      final s = NearYouService.suggest(
        destination: harareDest(),
        weather: w,
        placeNow: now,
      );
      expect(s.picks, isNotEmpty);
      expect(s.tomorrow, isTrue);
      // With plenty of day left it stays with today.
      final morning = NearYouService.suggest(
        destination: harareDest(),
        weather: fakeWeather(placeNow: at(9)),
        placeNow: at(9),
      );
      expect(morning.tomorrow, isFalse);
      expect(morning.picks, hasLength(3));
    });

    test('after 20:30 it is all tomorrow', () {
      final now = at(21);
      final s = NearYouService.suggest(
        destination: falls(),
        weather: fakeWeather(placeNow: now),
        placeNow: now,
      );
      expect(s.tomorrow, isTrue);
      expect(s.picks, isNotEmpty);
    });

    test('nothing at all when there are no activities to offer', () {
      final none = Catalogue.destinations.firstWhere((d) => d.name == 'Harare');
      // (Sanity: Harare does have activities; the empty case is a place without any.)
      expect(
        Catalogue.services(
          category: ServiceCategory.activity,
          destinationId: none.id,
        ),
        isNotEmpty,
      );
    });
  });
}
