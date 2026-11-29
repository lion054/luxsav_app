import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/services/day_planner.dart';

import 'helpers/fake_weather.dart';

Destination _dest(String name) =>
    Catalogue.destinations.firstWhere((d) => d.name == name);

DateTime _at(int h, [int m = 0]) => DateTime.utc(2026, 9, 20, h, m);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Catalogue.load);

  final now = _at(14, 10);
  final wx = fakeWeather(placeNow: now);

  DayRequest req(
    DayTheme? theme, {
    String city = 'Harare',
    DayWhen? when,
    bool tomorrow = false,
    double? budget,
    Party? party,
  }) => DayRequest(
    destination: _dest(city),
    party: party ?? Party.adults(2),
    when: when ?? theme?.when ?? DayWhen.rest,
    tomorrow: tomorrow,
    theme: theme,
    budget: budget,
    title: 'Test day',
  );

  Iterable<PlanStopInfo> meals(DayOption o) => [
    for (final s in o.stops)
      if (s.item.service.subtype == 'restaurant')
        PlanStopInfo(Catalogue.restaurantOf(s.item.service)!, s.item.start),
  ];

  group('the evening', () {
    test('runs from 17:00 to 22:00', () {
      final w = DayPlanner.windowFor(
        weather: wx,
        placeNow: now,
        when: DayWhen.evening,
        tomorrow: false,
      )!;
      expect(w.start, _at(17));
      expect(w.end, _at(22));
    });

    test('is not offered late in the evening, and tomorrow starts fresh', () {
      final late = _at(21, 10);
      final lw = fakeWeather(placeNow: late);
      expect(
        DayPlanner.windowFor(
          weather: lw,
          placeNow: late,
          when: DayWhen.evening,
          tomorrow: false,
        ),
        isNull,
      );
      final tom = DayPlanner.windowFor(
        weather: lw,
        placeNow: late,
        when: DayWhen.evening,
        tomorrow: true,
      )!;
      expect(tom.start.hour, 17);
    });
  });

  group('occasions', () {
    test('a dinner date puts a table on the plan, open at that hour', () {
      final options = DayPlanner.build(req(DayTheme.dinnerDate), wx, now);
      expect(options, isNotEmpty);
      for (final o in options) {
        final dinners = meals(o).toList();
        expect(dinners, hasLength(1), reason: 'one dinner per option');
        final d = dinners.single;
        expect(d.at, inInclusiveRange(18 * 60 + 30, 20 * 60));
        expect(d.restaurant.isOpenAt(d.at), isTrue);
        expect(d.restaurant.destinationId, _dest('Harare').id);
      }
    });

    test('the options do not all eat in the same place', () {
      final options = DayPlanner.build(req(DayTheme.dinnerDate), wx, now);
      final open = Catalogue.restaurantsFor(
        _dest('Harare').id,
      ).where((r) => r.isOpenDuring(19 * 60, 20 * 60 + 30)).length;
      expect(open, greaterThan(1));
      final places = {
        for (final o in options) ...meals(o).map((m) => m.restaurant.id),
      };
      expect(places.length, greaterThan(1));
    });

    test('a night out and a celebration are evenings with dinner', () {
      for (final t in [DayTheme.nightOut, DayTheme.celebration]) {
        final options = DayPlanner.build(req(t), wx, now);
        expect(options, isNotEmpty, reason: '$t');
        expect(
          options.every((o) => meals(o).isNotEmpty),
          isTrue,
          reason: '$t has dinner',
        );
        for (final o in options) {
          expect(o.stops.first.item.start, greaterThanOrEqualTo(17 * 60));
        }
      }
    });

    test('a picnic tomorrow has a lunch spot', () {
      final options = DayPlanner.build(
        req(DayTheme.picnic, tomorrow: true),
        wx,
        now,
      );
      expect(options, isNotEmpty);
      for (final o in options) {
        final lunch = meals(o).single;
        expect(lunch.at, inInclusiveRange(12 * 60, 13 * 60 + 30));
        expect(lunch.restaurant.isOpenAt(lunch.at), isTrue);
      }
    });

    test('a foodie day has lunch and a different dinner', () {
      final options = DayPlanner.build(
        req(DayTheme.foodie, tomorrow: true),
        wx,
        now,
      );
      expect(options, isNotEmpty);
      for (final o in options) {
        final m = meals(o).toList();
        expect(m, hasLength(2));
        expect(m.map((x) => x.restaurant.id).toSet(), hasLength(2));
        expect(m.first.at, lessThan(m.last.at));
      }
    });

    test('a family day keeps everything easy', () {
      final options = DayPlanner.build(
        req(DayTheme.familyDay, tomorrow: true, city: 'Victoria Falls'),
        wx,
        now,
      );
      expect(options, isNotEmpty);
      for (final o in options) {
        for (final s in o.stops) {
          if (s.item.service.subtype == 'restaurant') continue;
          expect(s.item.service.thrill, Thrill.easy);
        }
      }
    });

    test('stops never clash with each other', () {
      for (final t in DayTheme.values) {
        for (final o in DayPlanner.build(req(t, tomorrow: true), wx, now)) {
          final stops = [...o.stops]
            ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
          for (var i = 1; i < stops.length; i++) {
            expect(
              stops[i].startMinutes,
              greaterThanOrEqualTo(stops[i - 1].endMinutes),
              reason:
                  '$t: ${stops[i].item.service.name} starts before the last stop ends',
            );
          }
        }
      }
    });

    test('a small budget picks the tables it can afford', () {
      const budget = 60.0; // for two people: about US\$12 a head for dinner
      final options = DayPlanner.build(
        req(DayTheme.dinnerDate, budget: budget),
        wx,
        now,
      );
      final perMeal = budget * 0.4 / 1 / 2;
      final affordable = Catalogue.restaurantsFor(_dest('Harare').id).where(
        (r) =>
            r.isOpenDuring(19 * 60, 20 * 60 + 30) &&
            (r.priceEstimate == null || r.priceEstimate! <= perMeal),
      );
      expect(affordable, isNotEmpty);
      for (final o in options) {
        for (final m in meals(o)) {
          expect(
            m.restaurant.priceEstimate == null ||
                m.restaurant.priceEstimate! <= perMeal,
            isTrue,
            reason: '${m.restaurant.name} is over budget',
          );
        }
      }
    });

    test('without an occasion nothing changes: no restaurants are added', () {
      for (final o in DayPlanner.build(req(null), wx, now)) {
        expect(meals(o), isEmpty);
      }
    });
  });

  group('restaurant stops', () {
    test('resolve by id but never appear among the activities', () {
      final r = Catalogue.restaurantsFor(_dest('Harare').id).first;
      final stop = Catalogue.service('restaurant:${r.id}')!;
      expect(stop.subtype, 'restaurant');
      expect(stop.name, r.name);
      expect(stop.price, 0);
      expect(stop.destinationId, r.destinationId);
      expect(
        Catalogue.services(
          category: ServiceCategory.activity,
          destinationId: r.destinationId,
        ).any((s) => s.id == stop.id),
        isFalse,
      );
      expect(Catalogue.restaurantOf(stop)!.id, r.id);
    });
  });
}

class PlanStopInfo {
  const PlanStopInfo(this.restaurant, this.at);
  final Restaurant restaurant;
  final int at;
}
