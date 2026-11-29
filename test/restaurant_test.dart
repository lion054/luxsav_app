import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/restaurant.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Catalogue.load);

  Restaurant r({
    String? opens,
    String? closes,
    String? cuisine,
    String? price,
  }) => Restaurant(
    id: 1,
    name: 'Test',
    destinationId: 1,
    opens: opens,
    closes: closes,
    cuisine: cuisine,
    priceText: price,
  );

  group('opening hours', () {
    test('open between opening and closing, closed either side', () {
      final x = r(opens: '12:00', closes: '23:00');
      expect(x.isOpenAt(11 * 60 + 59), isFalse);
      expect(x.isOpenAt(12 * 60), isTrue);
      expect(x.isOpenAt(22 * 60 + 59), isTrue);
      expect(x.isOpenAt(23 * 60), isFalse);
    });

    test('hours past midnight wrap around', () {
      final x = r(opens: '18:00', closes: '01:00');
      expect(x.isOpenAt(23 * 60), isTrue);
      expect(x.isOpenAt(30), isTrue);
      expect(x.isOpenAt(2 * 60), isFalse);
      expect(x.isOpenAt(17 * 60), isFalse);
    });

    test('unknown hours count as open', () {
      expect(r().isOpenAt(3 * 60), isTrue);
    });

    test('open during part of a stretch', () {
      final x = r(opens: '12:00', closes: '15:00');
      expect(x.isOpenDuring(10 * 60, 12 * 60 + 30), isTrue);
      expect(x.isOpenDuring(16 * 60, 20 * 60), isFalse);
    });
  });

  test('the card line joins what is known', () {
    expect(
      r(cuisine: 'Thai', price: r'$10 per person').subtitle,
      r'Thai · $10 per person',
    );
    expect(r(cuisine: 'Thai').subtitle, 'Thai');
    expect(r().subtitle, '');
  });

  test('the same restaurant listed twice appears once', () {
    for (final d in Catalogue.destinations) {
      final names = Catalogue.restaurantsFor(
        d.id,
      ).map((r) => r.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), ''));
      expect(names.toSet().length, names.length, reason: d.name);
    }
  });

  group('the bundled restaurants', () {
    test('every one lands on a destination', () {
      var total = 0;
      for (final d in Catalogue.destinations) {
        final list = Catalogue.restaurantsFor(d.id);
        total += list.length;
        expect(list.every((x) => x.destinationId == d.id), isTrue);
      }
      // 101 in the portal, minus the ones it lists twice.
      expect(total, lessThan(101));
      expect(total, greaterThan(90));
    });

    test('place names are matched however the portal spells them', () {
      final capeTown = Catalogue.destinations
          .firstWhere((d) => d.name == 'Capetown')
          .id;
      final inyanga = Catalogue.destinations
          .firstWhere((d) => d.name == 'Inyanga')
          .id;
      expect(Catalogue.destinationIdForPlace('Capetown'), capeTown);
      expect(Catalogue.destinationIdForPlace('Cape Town'), capeTown);
      expect(Catalogue.destinationIdForPlace('Nyanga'), inyanga);
      expect(Catalogue.destinationIdForPlace('Inyanga'), inyanga);
      expect(Catalogue.destinationIdForPlace('Atlantis'), isNull);
    });

    test('a live list replaces the bundled one for that place only', () {
      final vf = Catalogue.destinations
          .firstWhere((d) => d.name == 'Victoria Falls')
          .id;
      final dubai = Catalogue.destinations
          .firstWhere((d) => d.name == 'Dubai')
          .id;
      final bundled = Catalogue.restaurantsFor(vf);
      final dubaiBefore = Catalogue.restaurantsFor(dubai).length;
      Catalogue.replaceRestaurantsFor(vf, [r()]);
      expect(Catalogue.restaurantsFor(vf), hasLength(1));
      expect(Catalogue.restaurantsFor(dubai), hasLength(dubaiBefore));
      Catalogue.replaceRestaurantsFor(vf, bundled);
    });
  });
}
