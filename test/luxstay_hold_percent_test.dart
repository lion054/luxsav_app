import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';

/// A lodge whose hold is a share of the stay and whose rooms price a single
/// guest themselves: the same sums as the portal's LuxStayQuote.
void main() {
  final j = Map<String, dynamic>.from(
    (jsonDecode(
              File('test/fixtures/luxstays_the_hide.json').readAsStringSync(),
            )
            as List)
        .first as Map,
  );
  j['deposit'] = 0;
  j['deposit_percent'] = 10;
  final suites = [
    for (final s in j['suites'] as List) Map<String, dynamic>.from(s as Map),
  ];
  final rates = Map<String, dynamic>.from(suites.first['rates'] as Map);
  suites.first['single_rates'] = {for (final k in rates.keys) k: 900};
  j['suites'] = suites;
  final stay = LuxStay.fromJson(j);
  final suite = stay.suites.first;

  test('one adult alone pays the room\'s own single rate', () {
    final q = StayQuote.of(
      stay,
      suite,
      DateTime(2028, 7, 10),
      2,
      const StayParty(adults: 1),
    );
    expect(q.rooms, 1800);
  });

  test('the hold is 10% of the stay', () {
    final d = StayDraft(
      stay: stay,
      suite: suite,
      checkIn: DateTime(2028, 7, 10),
      nights: 2,
      party: const StayParty(adults: 2),
    );
    expect(d.canHold, isTrue);
    expect(d.hold, closeTo(d.total * 0.10, 0.01));
    expect(d.dueWithRequest, d.hold);
    expect(d.balance, closeTo(d.total * 0.90, 0.01));
  });

  test('a fixed hold is unchanged', () {
    j['deposit'] = 200;
    j['deposit_percent'] = 0;
    final fixed = LuxStay.fromJson(j);
    expect(fixed.holdFor(5000), 200);
  });
}
