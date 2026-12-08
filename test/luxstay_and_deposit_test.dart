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

  group('template lodges', () {
    test('each covers the year, prices every season, bundles its photos', () {
      for (final s in LuxStaySample.all) {
        for (var i = 0; i < 366; i++) {
          final d = DateTime(2028, 1, 1 + i);
          expect(
            s.seasons.where((x) => x.covers(d)).length,
            1,
            reason: '${s.name} on $d',
          );
        }
        expect(s.fromPrice.isFinite, isTrue, reason: s.name);
        for (final suite in s.suites) {
          for (final season in s.seasons) {
            expect(suite.rates[season.id], isNotNull, reason: suite.name);
          }
        }
        final photos = [
          ...s.photos,
          ?s.placePhoto,
          for (final suite in s.suites) ...suite.gallery,
          for (final e in s.experiences) e.photo,
          for (final x in s.extras) ?x.photo,
        ];
        for (final p in photos) {
          expect(File(p).existsSync(), isTrue, reason: '${s.name}: $p');
        }
      }
      final ids = LuxStaySample.all.map((s) => s.id).toSet();
      expect(ids.length, LuxStaySample.all.length);
    });

    test('a lodge is found by its name, its place or its country', () {
      List<String> find(String q) => [
        for (final s in LuxStaySample.all)
          if (s.matches(q)) s.id,
      ];
      expect(find('kalunda'), ['sample-kalunda']);
      expect(find(' Zanzibar '), ['sample-pwani']);
      expect(find('zimbabwe'), ['sample-kalunda', 'sample-nyangani']);
      expect(find(''), hasLength(LuxStaySample.all.length));
      expect(find('atlantis'), isEmpty);
    });
  });

  group('a stay being requested', () {
    StayDraft draft({StayParty party = const StayParty()}) => StayDraft(
      stay: stay,
      suite: river,
      checkIn: DateTime(2027, 7, 10),
      nights: 2,
      party: party,
    );

    test('a deposit goes with it and the rest is the balance; or all', () {
      final d = draft();
      expect(d.total, 7600);
      expect(d.dueWithRequest, stay.deposit);
      expect(d.balance, 7600 - stay.deposit);
      d.payment = StayPayment.full;
      expect(d.dueWithRequest, 7600);
      expect(d.balance, 0);
    });

    test('extras are added to what is requested', () {
      final d = draft();
      d.plan.extras['spa'] = 1;
      expect(d.total, 7600 + 140 * 2);
    });

    test('a honeymoon brings its offer only to two adults on their own', () {
      final couple = draft()..occasion = StayOccasion.honeymoon;
      expect(couple.honeymoonEligible, isTrue);
      expect(couple.quote.honeymoonSaving, 7400 * 0.25);
      final family = draft(party: const StayParty(childAges: [7]))
        ..occasion = StayOccasion.honeymoon;
      expect(family.honeymoonEligible, isFalse);
      expect(family.quote.honeymoonSaving, 0);
      final birthday = draft()..occasion = StayOccasion.birthday;
      expect(birthday.quote.honeymoonSaving, 0);
    });
  });

  group('magic touch', () {
    StayDraft draft({StayParty party = const StayParty()}) => StayDraft(
      stay: stay,
      suite: river,
      checkIn: DateTime(2027, 2, 12),
      nights: 3,
      party: party,
    );
    final byId = {for (final e in stay.experiences) e.id: e};

    test('fills every part of the stay, spread over the dates', () {
      final d = draft();
      // Arrival: 2 parts; two full days: 3 each; departure: the morning.
      expect(d.magicTouch(), 9);
      for (var day = 0; day <= d.nights; day++) {
        final ids = [
          for (final slot in d.slotsOn(day)) d.plan.picks[(day, slot)],
        ];
        expect(ids, everyElement(isNotNull), reason: 'day $day');
        expect(ids.toSet().length, ids.length, reason: 'twice on day $day');
      }
      for (final e in stay.experiences.where((e) => e.oncePerStay)) {
        expect(
          d.plan.picks.values.where((id) => id == e.id).length,
          lessThanOrEqualTo(1),
          reason: e.title,
        );
      }
      for (final MapEntry(key: (_, slot), value: id) in d.plan.picks.entries) {
        expect(byId[id]!.slots, contains(slot));
      }
    });

    test('leaves out what the youngest is too young for', () {
      final d = draft(party: const StayParty(childAges: [10]))..magicTouch();
      expect(d.plan.picks.values, isNot(contains('walk')));
    });

    test('keeps what was chosen by hand and deals the rest again', () {
      final d = draft();
      d.plan.picks[(1, DaySlot.morning)] = 'fishing';
      expect(d.magicTouch(), 8);
      final first = Map.of(d.plan.picks);
      expect(d.magicTouch(turn: 1), 8);
      expect(d.plan.picks[(1, DaySlot.morning)], 'fishing');
      expect(d.plan.picks, isNot(first));
    });
  });

  test('a car hire carries the refundable deposit its owner set', () {
    final cat =
        jsonDecode(
              File('test/fixtures/portal/catalogue_6.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    for (final t in cat['transports'] as List) {
      if (t['subtype'] == 'car_hire') t['security_deposit'] = 300;
    }
    final all =
        jsonDecode(
              File('test/fixtures/portal/destinations.json').readAsStringSync(),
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
