import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_sample.dart';

void main() {
  const stay = LuxStaySample.kalunda;
  final river = stay.suites.firstWhere((s) => s.id == 'river');
  final family = stay.suites.firstWhere((s) => s.id == 'family');

  group('full-board price, as the rate sheet works it', () {
    test('two adults, peak: rate × 2 a night, levy on top', () {
      final q = StayQuote.of(
        stay,
        river,
        DateTime(2027, 7, 10),
        2,
        const StayParty(),
      );
      expect(q.rooms, 1850 * 2 * 2);
      expect(q.offer, isNull, reason: 'no offer in peak for 2 nights');
      expect(q.levy, 50 * 2 * 2);
      expect(q.total, 7400 + 200);
    });

    test('a lone adult pays the 50% single supplement', () {
      final q = StayQuote.of(
        stay,
        river,
        DateTime(2027, 7, 10),
        2,
        const StayParty(adults: 1),
      );
      expect(q.singleSupplement, isTrue);
      expect(q.rooms, 1850 * 1.5 * 2);
    });

    test('children: under 6 free, 6 to 16 half', () {
      final q = StayQuote.of(
        stay,
        river,
        DateTime(2027, 7, 10),
        1,
        const StayParty(adults: 2, childAges: [4]),
      );
      expect(q.rooms, 1850 * 2);
      final r = StayQuote.of(
        stay,
        family,
        DateTime(2027, 7, 10),
        1,
        const StayParty(adults: 2, childAges: [8, 12]),
      );
      expect(r.rooms, 6900, reason: 'a family suite is priced per suite');
      expect(r.levy, 2 * 50 + 2 * 20);
    });

    test('green season: stay 3, pay 2, the cheapest night free', () {
      final q = StayQuote.of(
        stay,
        river,
        DateTime(2027, 2, 1),
        3,
        const StayParty(),
      );
      expect(q.offer?.id, 's3p2');
      expect(q.offerSaving, 1250 * 2);
    });

    test('a week outside peak takes the best offer, not all of them', () {
      final q = StayQuote.of(
        stay,
        river,
        DateTime(2027, 4, 5),
        7,
        const StayParty(),
      );
      expect(q.offer?.id, 's7p5');
      expect(q.offerSaving, 1650 * 2 * 2);
    });

    test('honeymoon takes a quarter off what is left', () {
      final q = StayQuote.of(
        stay,
        river,
        DateTime(2027, 7, 10),
        2,
        const StayParty(),
        honeymoon: true,
      );
      expect(q.honeymoonSaving, 7400 * 0.25);
    });

    test('a party too big for the suite does not fit', () {
      final q = StayQuote.of(
        stay,
        river,
        DateTime(2027, 7, 10),
        2,
        const StayParty(adults: 2, childAges: [5, 7]),
      );
      expect(q.fits, isFalse);
    });

    test('seasons cover every day of the year, across New Year', () {
      expect(stay.seasonOn(DateTime(2027, 12, 31)).id, 'high');
      expect(stay.seasonOn(DateTime(2028, 1, 7)).id, 'high');
      expect(stay.seasonOn(DateTime(2028, 1, 8)).id, 'mid');
      expect(stay.seasonOn(DateTime(2027, 8, 31)).id, 'peak');
    });
  });

  test('a car hire carries the refundable deposit its owner set', () {
    final cat =
        jsonDecode(
              File(
                'test/fixtures/portal/catalogue_6.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    for (final t in cat['transports'] as List) {
      if (t['subtype'] == 'car_hire') t['security_deposit'] = 300;
    }
    final all =
        jsonDecode(
              File(
                'test/fixtures/portal/destinations.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final data = PortalParser.parse(
      PortalSnapshot(
        destinations: {
          'countries': all['countries'],
          'destinations': [
            for (final d in all['destinations'] as List)
              if (d['id'] == 6) d,
          ],
        },
        catalogues: {6: cat},
        fetchedAt: DateTime.utc(2026, 12, 8),
      ),
    );
    final hire = data.services.firstWhere((s) => s.subtype == 'car_hire');
    expect(hire.securityDeposit, 300);
    final driver = data.services.firstWhere(
      (s) => s.subtype == 'chauffeured_car',
    );
    expect(driver.securityDeposit, isNull);
  });
}
