import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/plan_validator.dart';
import 'package:luxsav_companion/services/weather_service.dart';

import 'helpers/fake_weather.dart';

Destination _dest(String name) =>
    Catalogue.destinations.firstWhere((d) => d.name == name);

DateTime _at(int h, [int m = 0]) => DateTime.utc(2026, 9, 20, h, m);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Catalogue.load);

  DayRequest req(
    String city, {
    DayWhen when = DayWhen.rest,
    bool tomorrow = false,
    Party? party,
    double? budget,
  }) => DayRequest(
    destination: _dest(city),
    party: party ?? Party.adults(2),
    when: when,
    tomorrow: tomorrow,
    budget: budget,
    title: 'Test day',
  );

  group('the window', () {
    test('starts after time to get ready, on the half hour', () {
      final w = DayPlanner.windowFor(
        weather: fakeWeather(placeNow: _at(14, 10)),
        placeNow: _at(14, 10),
        when: DayWhen.rest,
        tomorrow: false,
      )!;
      expect(w.start, _at(14, 40).add(const Duration(minutes: 20)));
      expect(w.end, _at(22));
    });

    test(
      'a morning that has gone is not offered, an afternoon is cut short',
      () {
        final now = _at(14, 10);
        final wx = fakeWeather(placeNow: now);
        expect(
          DayPlanner.windowFor(
            weather: wx,
            placeNow: now,
            when: DayWhen.morning,
            tomorrow: false,
          ),
          isNull,
        );
        final pm = DayPlanner.windowFor(
          weather: wx,
          placeNow: now,
          when: DayWhen.afternoon,
          tomorrow: false,
        )!;
        expect(pm.start.hour, 15);
        expect(pm.end.hour, 18);
      },
    );

    test('tomorrow starts fresh at 08:00 whatever the time now', () {
      final now = _at(21);
      final w = DayPlanner.windowFor(
        weather: fakeWeather(placeNow: now),
        placeNow: now,
        when: DayWhen.rest,
        tomorrow: true,
      )!;
      expect(w.tomorrow, isTrue);
      expect(w.start, DateTime.utc(2026, 9, 21, 8));
    });

    test('too little of the day left gives no window', () {
      final now = _at(20, 40);
      expect(
        DayPlanner.windowFor(
          weather: fakeWeather(placeNow: now),
          placeNow: now,
          when: DayWhen.rest,
          tomorrow: false,
        ),
        isNull,
      );
    });
  });

  group('building a day', () {
    test('gives options that differ, each with stops that fit the day', () {
      final now = _at(9);
      final wx = fakeWeather(placeNow: now);
      final options = DayPlanner.build(
        req('Victoria Falls', when: DayWhen.fullDay),
        wx,
        now,
      );
      expect(options, isNotEmpty);
      final keys = {
        for (final o in options)
          ([for (final s in o.stops) s.item.service.id]..sort()).join('|'),
      };
      expect(keys.length, options.length, reason: 'options must differ');

      final window = DayPlanner.windowFor(
        weather: wx,
        placeNow: now,
        when: DayWhen.fullDay,
        tomorrow: false,
      )!;
      for (final o in options) {
        expect(o.stops.length, inInclusiveRange(1, DayPlanner.maxStops));
        var prevEnd = -1;
        for (final s in o.stops) {
          expect(
            s.startMinutes,
            greaterThanOrEqualTo(DayPlanner.minutesOf(window.start)),
          );
          expect(
            s.endMinutes,
            lessThanOrEqualTo(DayPlanner.minutesOf(window.end)),
          );
          expect(
            s.startMinutes,
            greaterThanOrEqualTo(prevEnd),
            reason: 'no overlaps',
          );
          prevEnd = s.endMinutes;
          if (!NearYouService.isIndoor(s.item.service) &&
              s.item.service.slot != DaySlot.evening) {
            expect(
              s.endMinutes,
              lessThanOrEqualTo(DayPlanner.minutesOf(window.outdoorEnd)),
              reason: '${s.item.service.name} must finish before sunset',
            );
          }
        }
        expect(o.plan.dayCount, 1);
        expect(o.total, greaterThan(0));
      }
    });

    test('leaves out anything the party cannot do together', () {
      final party = Party([
        ...Party.adults(2).travellers,
        const Traveller(
          id: 'k',
          name: 'Kid',
          kind: TravellerKind.child,
          age: 4,
        ),
      ]);
      final now = _at(8);
      final options = DayPlanner.build(
        req('Victoria Falls', when: DayWhen.fullDay, party: party),
        fakeWeather(placeNow: now),
        now,
      );
      for (final o in options) {
        for (final s in o.stops) {
          final min = s.item.service.minAge;
          expect(min == null || min <= 4, isTrue, reason: s.item.service.name);
        }
      }
    });

    test('goes indoors when it rains, and flags nothing outdoors as fine', () {
      final now = _at(9);
      final wx = fakeWeather(
        placeNow: now,
        condition: WeatherCondition.rainy,
        rain: 85,
      );
      final options = DayPlanner.build(
        req('Dubai', when: DayWhen.fullDay),
        wx,
        now,
      );
      expect(options, isNotEmpty);
      final firstStops = options.first.stops;
      expect(
        firstStops.any((s) => NearYouService.isIndoor(s.item.service)),
        isTrue,
        reason: 'rain should bring indoor picks to the top',
      );
      for (final o in options) {
        for (final s in o.stops) {
          expect(
            s.rainy,
            !NearYouService.isIndoor(s.item.service),
            reason: 'outdoor stops in an 85% rain day are flagged',
          );
        }
      }
    });

    test('keeps within a budget by dropping the dearest stop', () {
      final now = _at(8);
      final wx = fakeWeather(placeNow: now);
      final open = DayPlanner.build(
        req('Victoria Falls', when: DayWhen.fullDay),
        wx,
        now,
      );
      final biggest = open.map((o) => o.total).reduce((a, b) => a > b ? a : b);
      final tight = DayPlanner.build(
        req('Victoria Falls', when: DayWhen.fullDay, budget: biggest / 2),
        wx,
        now,
      );
      for (final o in tight) {
        // One stop is always kept, so only a multi-stop day must fit.
        if (o.stops.length > 1) expect(o.total, lessThanOrEqualTo(biggest / 2));
      }
    });

    test('is the same every time for the same input', () {
      final now = _at(8);
      final wx = fakeWeather(placeNow: now);
      List<String> run() => [
        for (final o in DayPlanner.build(
          req('Capetown', when: DayWhen.fullDay),
          wx,
          now,
        ))
          [
            for (final s in o.stops) '${s.item.service.id}@${s.startMinutes}',
          ].join(','),
      ];
      expect(run(), run());
    });

    test('says nothing fits when the day is nearly over', () {
      final now = _at(20, 40);
      expect(
        DayPlanner.build(req('Harare'), fakeWeather(placeNow: now), now),
        isEmpty,
      );
    });
  });

  test('travel between stops is unknown, not invented, without positions', () {
    final now = _at(8);
    final options = DayPlanner.build(
      req('Victoria Falls', when: DayWhen.fullDay),
      fakeWeather(placeNow: now),
      now,
    );
    for (final o in options) {
      for (final s in o.stops.skip(1)) {
        expect(s.travelBefore, isNotNull);
      }
      expect(o.stops.first.travelBefore, isNull);
    }
  });

  test(
    'every option is one the app itself accepts (no clashes or age errors)',
    () {
      for (final city in [
        'Victoria Falls',
        'Dubai',
        'Capetown',
        'Zanzibar',
        'Singapore',
        'Harare',
        'Inyanga',
      ]) {
        for (final when in [
          DayWhen.morning,
          DayWhen.afternoon,
          DayWhen.fullDay,
        ]) {
          final now = _at(6);
          final options = DayPlanner.build(
            req(city, when: when),
            fakeWeather(placeNow: now),
            now,
          );
          for (final o in options) {
            final errors = PlanValidator.validate(
              o.plan,
            ).where((i) => i.isError);
            expect(
              errors,
              isEmpty,
              reason:
                  '$city $when ${o.style}: ${errors.map((e) => e.code).toList()}',
            );
          }
        }
      }
    },
  );
}
