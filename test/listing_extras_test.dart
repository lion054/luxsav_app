import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
  });

  test('a stay brings its house rules and times; empty rules are left out', () {
    final d = Catalogue.destinations.first;
    final s = PortalParser.service({
      'id': 'stay-1',
      'category': 'stay',
      'name': 'River Lodge',
      'price': 300,
      'check_in': '14:00',
      'check_out': ' ',
      'policies': [
        {'title': 'Children', 'content': 'Welcome from 6.'},
        {'title': 'Pets', 'content': ''},
      ],
    }, d);
    expect(s.checkIn, '14:00');
    expect(s.checkOut, isNull);
    expect(s.houseRules.map((r) => r.question), ['Children']);
    expect(s.houseRules.single.answer, 'Welcome from 6.');
  });

  test(
    'suggestions are the same kind, in the same country, never the item itself',
    () {
      final item = Catalogue.services(category: ServiceCategory.activity).first;
      final country = item.destination.country;
      final similar = Catalogue.similarTo(item);
      expect(similar, isNotEmpty);
      expect(similar.length, lessThanOrEqualTo(8));
      for (final s in similar) {
        expect(s.id, isNot(item.id));
        expect(s.category, ServiceCategory.activity);
        expect(s.destination.country, country);
      }
      // The same place comes before elsewhere in the country.
      final sameAt = similar.lastIndexWhere(
        (s) => s.destinationId == item.destinationId,
      );
      final elsewhereAt = similar.indexWhere(
        (s) => s.destinationId != item.destinationId,
      );
      if (sameAt >= 0 && elsewhereAt >= 0) {
        expect(sameAt, lessThan(elsewhereAt));
      }
    },
  );

  test('transport gets no suggestions', () {
    final t = Catalogue.services(category: ServiceCategory.transport);
    if (t.isNotEmpty) {
      expect(Catalogue.similarTo(t.first), isEmpty);
    }
  });
}
