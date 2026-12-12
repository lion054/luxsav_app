import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';

/// The Hide's four lodges exactly as the portal serves them
/// (GET /api/v/luxstays, also each catalogue stay's `luxstay`). The sums
/// below are the ones the portal's LuxStayQuote charges, so the price a
/// traveller sees is the price they book.
final lodges = [
  for (final j
      in jsonDecode(
            File('test/fixtures/luxstays_the_hide.json').readAsStringSync(),
          )
          as List)
    LuxStay.fromJson(j as Map<String, dynamic>),
];

LuxStay lodge(String name) => lodges.firstWhere((l) => l.name == name);

void main() {
  final stay = lodge('The Hide');
  final tent = stay.suites.firstWhere((s) => s.name == 'Deluxe Tent');
  final family = stay.suites.firstWhere((s) => s.name == 'Family Deluxe Tent');

  group('read from the portal', () {
    test('four lodges, each with suites, seasons, photos and its hotel', () {
      expect(lodges.map((l) => l.name), [
        'The Hide',
        'The Private Hide',
        'Tom’s Little Hide',
        'The Dove’s Nest',
      ]);
      for (final l in lodges) {
        expect(l.hotelId, isNotNull, reason: l.name);
        expect(l.suites, isNotEmpty, reason: l.name);
        expect(l.suites.every((s) => s.roomId != null), isTrue);
        expect(l.photos, isNotEmpty, reason: l.name);
        expect(l.experiences, isNotEmpty, reason: l.name);
        expect(l.deposit, 200, reason: 'the hold fee');
        for (var i = 0; i < 366; i++) {
          final d = DateTime(2028, 1, 1 + i);
          expect(l.seasons.where((x) => x.covers(d)).length, 1);
        }
      }
      expect(lodge('The Dove’s Nest').minNights, 3);
      expect(stay.minChildAge, 10);
      expect(stay.story, contains('\n\n'), reason: 'paragraphs kept');
    });

    test('a catalogue stay with `luxstay` becomes a LuxStay, not a stay', () {
      final raw =
          jsonDecode(
                File('test/fixtures/luxstays_the_hide.json').readAsStringSync(),
              )
              as List;
      final data = PortalParser.parse(
        PortalSnapshot(
          destinations: {
            'countries': const [],
            'destinations': [
              {'id': 35, 'name': 'Hwange', 'country': 'Zimbabwe'},
            ],
          },
          catalogues: {
            35: {
              'stays': [
                {
                  'id': 'stay-${raw.first['hotel_id']}',
                  'name': 'The Hide',
                  'luxstay': raw.first,
                },
              ],
            },
          },
          fetchedAt: DateTime.utc(2026, 12, 11),
        ),
      );
      expect(data.luxStays.single.name, 'The Hide');
      expect(data.services, isEmpty);
    });
  });

  group('priced as the portal prices the booking', () {
    test('two adults, three high nights, levy and the private vehicle', () {
      final d = StayDraft(
        stay: stay,
        suite: tent,
        checkIn: DateTime(2027, 7, 10),
        nights: 3,
        party: const StayParty(),
      )..plan.extras['vehicle'] = 1;
      expect(d.quote.rooms, 5010);
      expect(d.quote.levy, 264);
      expect(d.extras, 1380);
      expect(d.total, 6654);
    });

    test('one adult alone pays the 25% supplement', () {
      final q = StayQuote.of(
        stay,
        tent,
        DateTime(2027, 7, 10),
        3,
        const StayParty(adults: 1),
      );
      expect(q.singleSupplement, isTrue);
      expect(q.total, 3263.25);
    });

    test('the main camp takes children from ten', () {
      final q = StayQuote.of(
        stay,
        family,
        DateTime(2027, 7, 10),
        2,
        const StayParty(childAges: [7]),
      );
      expect(q.fits, isFalse);
      final ok = StayQuote.of(
        stay,
        family,
        DateTime(2027, 7, 10),
        1,
        const StayParty(childAges: [11, 14]),
      );
      // 10 to 12 half, 13 and over as an adult.
      expect(
        ok.fits,
        isFalse,
        reason: 'three paying adults in a two-adult tent',
      );
      final two = StayQuote.of(
        stay,
        family,
        DateTime(2027, 7, 10),
        1,
        const StayParty(childAges: [11, 12]),
      );
      expect(two.rooms, 835 * 2 + 835 * 0.5 * 2);
    });

    test(
      'Tom’s house: four adults at the rate, the rest and children less',
      () {
        final toms = lodge('Tom’s Little Hide');
        final q = StayQuote.of(
          toms,
          toms.suites.single,
          DateTime(2027, 1, 10),
          2,
          const StayParty(adults: 6, childAges: [3, 10]),
        );
        expect(q.nights.map((n) => n.amount), [3500, 3500]);
      },
    );
  });

  group('how the traveller goes about it', () {
    StayDraft draft() => StayDraft(
      stay: stay,
      suite: tent,
      checkIn: DateTime(2027, 7, 10),
      nights: 3,
      party: const StayParty(),
    );

    test('a hold pays the hold fee now; the rest after confirmation', () {
      final d = draft();
      expect(d.payment, StayPayment.hold);
      expect(d.dueWithRequest, 200);
      expect(d.balance, d.total - 200);
    });

    test('a full booking pays nothing now and everything after', () {
      final d = draft()..payment = StayPayment.full;
      expect(d.dueWithRequest, 0);
      expect(d.balance, d.total);
    });
  });

  group('magic touch', () {
    StayDraft draft({StayParty party = const StayParty()}) => StayDraft(
      stay: stay,
      suite: tent,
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

    test('keeps what was chosen by hand and deals the rest again', () {
      final d = draft();
      d.plan.picks[(1, DaySlot.morning)] = 'walk';
      expect(d.magicTouch(), 8);
      expect(d.magicTouch(turn: 1), 8);
      expect(d.plan.picks[(1, DaySlot.morning)], 'walk');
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
