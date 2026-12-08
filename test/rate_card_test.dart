import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/discover/destination_screen.dart';

ServiceItem _a(String name, double price, [String? section]) => ServiceItem(
  id: 'activity-${name.hashCode}',
  category: ServiceCategory.activity,
  subtype: 'activity',
  priceUnit: 'per person',
  name: name,
  destinationId: 6,
  price: price,
  section: section,
);

void main() {
  test(
    'activities read like the rate card: by kind, in no fixed order within',
    () {
      final card = RateCard.of([
        _a('Zambezi Cruise', 79, 'River Experiences'),
        _a('Bungee Jump', 194, 'Adrenaline & Adventure'),
        _a('Flying Fox', 78, 'Adrenaline & Adventure'),
        _a('Classic Combo', 232, 'Combo trips'),
        _a('Something new', 10),
      ]);
      expect(card.map((s) => s.title), [
        'Adrenaline',
        'River',
        'Combos',
        'More to do',
      ]);
      // Listings are shown in random order everywhere: same items, any order.
      expect(
        card.first.items.map((i) => i.name),
        unorderedEquals(['Flying Fox', 'Bungee Jump']),
      );
    },
  );

  test('without sections the plain list stays', () {
    expect(RateCard.of([_a('Walk', 5)]), isEmpty);
  });
}
