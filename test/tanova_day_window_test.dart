import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/services/day_planner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Catalogue.load);

  TanovaController plan(String? window) {
    final vf = Catalogue.destinations.firstWhere(
      (d) => d.name == 'Victoria Falls',
    );
    return TanovaController()
      ..destination = vf
      ..budget = 100000
      ..day = DateTime(2026, 10, 12)
      ..dayWindow = window == null
          ? null
          : TanovaController.searchWindows.firstWhere((w) => w.id == window);
  }

  Set<String> ids(TanovaController c) =>
      c.dayTripOptions().map((s) => s.id).toSet();

  // luxsav.com treats the window as a cap on how long a trip can run.
  test(
    'a morning or afternoon (six hours) only offers trips that fit in six',
    () {
      for (final w in ['morning', 'afternoon']) {
        final trips = plan(w).dayTripOptions();
        expect(trips, isNotEmpty, reason: w);
        for (final s in trips) {
          expect(
            s.durationHours,
            lessThanOrEqualTo(6),
            reason: '${s.name} in $w',
          );
        }
      }
    },
  );

  test('a full day (twelve hours) offers more than a morning', () {
    final full = plan('full_day').dayTripOptions();
    for (final s in full) {
      expect(s.durationHours, lessThanOrEqualTo(12));
    }
    expect(ids(plan('full_day')).containsAll(ids(plan('morning'))), isTrue);
    expect(
      ids(plan('full_day')).length,
      greaterThan(ids(plan('morning')).length),
    );
  });

  test('with no window chosen, every day-length trip is still offered', () {
    expect(ids(plan(null)).containsAll(ids(plan('full_day'))), isTrue);
  });

  test('trips are still 5 to 24 hours, whatever the window', () {
    for (final w in [null, 'morning', 'full_day']) {
      for (final s in plan(w).dayTripOptions()) {
        expect(s.durationHours, greaterThanOrEqualTo(5));
        expect(s.durationHours, lessThan(24));
      }
    }
  });

  group('occasions on the day-trip form', () {
    test('an occasion sets the time of day it belongs to', () {
      final c = plan(null)..setTheme(DayTheme.dinnerDate);
      expect(c.theme, DayTheme.dinnerDate);
      expect(c.dayWindow!.id, 'evening');
      c.setTheme(DayTheme.picnic);
      expect(c.dayWindow!.id, 'afternoon');
      c.setTheme(DayTheme.familyDay);
      expect(c.dayWindow!.id, 'full_day');
    });

    test('picking it again, or Anything, clears the occasion', () {
      final c = plan(null)..setTheme(DayTheme.nightOut);
      c.setTheme(DayTheme.nightOut);
      expect(c.theme, isNull);
      c.setTheme(DayTheme.picnic);
      c.setTheme(null);
      expect(c.theme, isNull);
    });

    test('Any time comes first and is the default', () {
      expect(TanovaController().dayWindow?.id, 'any');
    });

    test('the evening is offered here, but not among the website windows', () {
      expect(TanovaController.searchWindows.map((w) => w.id), [
        'any',
        'morning',
        'afternoon',
        'full_day',
        'evening',
      ]);
      expect(TanovaController.dayWindows.map((w) => w.id), [
        'morning',
        'afternoon',
        'full_day',
      ]);
    });

    test('a family day keeps trips easy', () {
      final c = plan('full_day')..theme = DayTheme.familyDay;
      final trips = c.dayTripOptions();
      expect(trips, isNotEmpty);
      for (final s in trips) {
        expect(s.thrill, Thrill.easy, reason: s.name);
      }
    });

    test('an occasion never adds trips, only reorders and trims', () {
      final all = ids(plan('full_day'));
      final foodie = plan('full_day')..theme = DayTheme.foodie;
      expect(all.containsAll(ids(foodie)), isTrue);
    });

    test('a dinner date offers tables open in the evening', () {
      final c = plan('evening')..theme = DayTheme.dinnerDate;
      final tables = c.mealRestaurants();
      expect(tables, isNotEmpty);
      for (final r in tables) {
        expect(r.isOpenDuring(19 * 60, 20 * 60 + 30), isTrue, reason: r.name);
        expect(r.destinationId, c.destination!.id);
      }
    });

    test('an occasion without a meal offers no restaurants', () {
      final c = plan('full_day')..theme = DayTheme.event;
      expect(c.mealRestaurants(), isEmpty);
      expect((plan(null)..theme = null).mealRestaurants(), isEmpty);
    });

    test('a foodie day offers tables for lunch and dinner', () {
      final c = plan('full_day')..theme = DayTheme.foodie;
      final tables = c.mealRestaurants();
      expect(tables.length, greaterThan(1));
      expect(tables.map((r) => r.id).toSet().length, tables.length);
    });
  });
}
