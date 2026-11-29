import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/occasion.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/models/traveller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Catalogue.load();
  });

  group('Occasion', () {
    test(
      'a fixed date repeats every year, skipping to next year once past',
      () {
        const christmas = Occasion(name: 'Christmas', month: 12, day: 25);
        expect(christmas.nextOn(DateTime(2026, 12, 1)), DateTime(2026, 12, 25));
        expect(
          christmas.nextOn(DateTime(2026, 12, 25)),
          DateTime(2026, 12, 25),
        );
        expect(
          christmas.nextOn(DateTime(2026, 12, 26)),
          DateTime(2027, 12, 25),
        );
      },
    );

    test('a movable date only exists in its curated year', () {
      const eid = Occasion(name: 'Eid al-Fitr', month: 3, day: 20, year: 2026);
      expect(eid.nextOn(DateTime(2026, 1, 1)), DateTime(2026, 3, 20));
      expect(eid.nextOn(DateTime(2026, 3, 21)), isNull);
      expect(eid.nextOn(DateTime(2027, 1, 1)), isNull);
    });
  });

  group('Country.nextOccasion', () {
    test('the sample countries all loaded their curated occasions', () {
      for (final name in [
        'Zimbabwe',
        'South Africa',
        'UAE',
        'Tanzania',
        'Singapore',
      ]) {
        final country = Catalogue.countryOf(name);
        expect(country, isNotNull, reason: name);
        expect(country!.occasions, isNotEmpty, reason: name);
      }
    });

    test('finds the soonest one within the horizon, ignores the rest', () {
      final country = Catalogue.countryOf('Zimbabwe')!;
      // Independence Day is 18 April; nothing else is close on 10 April.
      final next = country.nextOccasion(DateTime(2026, 4, 10), withinDays: 14);
      expect(next, isNotNull);
      expect(next!.$1.name, 'Independence Day');
      expect(next.$2, DateTime(2026, 4, 18));
    });

    test('nothing within a short horizon returns null', () {
      final country = Catalogue.countryOf('Zimbabwe')!;
      final next = country.nextOccasion(DateTime(2026, 6, 1), withinDays: 5);
      expect(next, isNull);
    });
  });

  group('Traveller birthdays', () {
    test('parses month and day from MM-DD', () {
      const t = Traveller(id: 't1', name: 'Sam', birthday: '11-14');
      expect(t.birthdayMonth, 11);
      expect(t.birthdayDay, 14);
      expect(t.birthdayFalls(DateTime(2030, 11, 14)), isTrue);
      expect(t.birthdayFalls(DateTime(2026, 11, 15)), isFalse);
    });

    test('no birthday means no match, not a crash', () {
      const t = Traveller(id: 't1', name: 'Sam');
      expect(t.birthdayMonth, isNull);
      expect(t.birthdayFalls(DateTime(2026, 11, 14)), isFalse);
    });

    test('survives a round trip through JSON', () {
      const t = Traveller(id: 't1', name: 'Sam', birthday: '02-29');
      final back = Traveller.fromJson(t.toJson());
      expect(back.birthday, '02-29');
    });
  });

  group('TripPlan.birthdaysDuring', () {
    Destination vf() =>
        Catalogue.destinations.firstWhere((d) => d.name == 'Victoria Falls');

    TripPlan trip(List<Traveller> travellers, DateTime start, int days) =>
        TripPlan(
          id: 'p1',
          title: 'Test trip',
          destination: vf(),
          startDate: start,
          party: Party(travellers),
          days: List.generate(days, (_) => const PlanDay()),
        );

    test('a birthday inside the trip is found, with its date', () {
      final plan = trip(
        [
          const Traveller(id: 't1', name: 'Sam', birthday: '11-14'),
          const Traveller(id: 't2', name: 'Tariro', birthday: '06-01'),
        ],
        DateTime(2026, 11, 12),
        5,
      );
      final found = plan.birthdaysDuring;
      expect(found, hasLength(1));
      expect(found.first.$1.name, 'Sam');
      expect(found.first.$2, DateTime(2026, 11, 14));
    });

    test('a birthday outside the trip is not found', () {
      final plan = trip(
        [const Traveller(id: 't1', name: 'Sam', birthday: '01-01')],
        DateTime(2026, 11, 12),
        3,
      );
      expect(plan.birthdaysDuring, isEmpty);
    });

    test('no birthdays set means an empty list, not an error', () {
      final plan = trip(
        [const Traveller(id: 't1', name: 'Sam')],
        DateTime(2026, 11, 12),
        3,
      );
      expect(plan.birthdaysDuring, isEmpty);
    });
  });
}
