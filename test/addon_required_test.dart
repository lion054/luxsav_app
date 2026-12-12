import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/widgets/addon_tile.dart';

void main() {
  // Park entry by residency: one must be taken, the first to begin with.
  final park = ServiceAddon.listFrom([
    {'key': 0, 'name': 'Park entry: Zimbabwe resident', 'price': 5, 'choose_one': true, 'required': true},
    {'key': 1, 'name': 'Park entry: SADC resident', 'price': 18, 'choose_one': true, 'required': true},
    {'key': 2, 'name': 'Park entry: International visitor', 'price': 24, 'choose_one': true, 'required': true},
  ]);

  test('a required set starts on its first option', () {
    expect(AddonChoice.defaults(park), {0});
  });

  test('a required option is swapped, never cleared', () {
    final chosen = AddonChoice.toggle(park, {0}, park[2]);
    expect(chosen, {2});
    expect(AddonChoice.toggle(park, chosen, park[2]), {2});
  });

  test('an ordinary paid pick-one set still starts empty', () {
    final meals = ServiceAddon.listFrom([
      {'key': 0, 'name': 'Lunch', 'price': 20, 'choose_one': true},
      {'key': 1, 'name': 'Dinner', 'price': 30, 'choose_one': true},
    ]);
    expect(AddonChoice.defaults(meals), isEmpty);
    expect(AddonChoice.toggle(meals, {1}, meals[1]), isEmpty);
  });
}
