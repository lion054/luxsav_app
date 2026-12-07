import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/booking/booking_timeline.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a ticket reads the team, parking, Wi-Fi, arrival, ride and tip', () {
    final v = BookingVoucher.fromJson({
      'code': 'abc',
      'ref': 'KDR-4821',
      'team': [
        {'type': 'crew', 'name': 'Rudo', 'role': 'guide'},
        {'type': 'vehicle', 'name': 'Quantum', 'plate': 'ABC 123'},
      ],
      'meet_at': {
        'address': 'Gorge rim',
        'map_url': 'https://maps.google.com/?q=x',
        'parking': 'Free at the gate',
      },
      'wifi': {'name': 'RiverLodge', 'password': 'zambezi'},
      'arrival': {
        'eta': '15:30',
        'ids_given': 1,
        'guests': 2,
        'details_url': 'https://portal/guest-form/x',
      },
      'ride': {
        'picked_up_at': '2026-12-09T07:45:00+02:00',
        'dropped_off_at': null,
      },
      'tip': {
        'can_tip': true,
        'given': 10,
        'currency': 'USD',
        'suggested': [5, 10, 20],
      },
    });
    expect(v.team.map((t) => t.kind), ['guide', 'vehicle']);
    expect(v.team.last.name, 'Quantum · ABC 123');
    expect(v.parking, 'Free at the gate');
    expect([v.wifiName, v.wifiPassword], ['RiverLodge', 'zambezi']);
    expect([v.arrivalEta, v.idsGiven, v.partySize], ['15:30', 1, 2]);
    expect(v.detailsUrl, isNotNull);
    expect(v.pickedUpAt, isNotNull);
    expect(v.droppedOffAt, isNull);
    expect(
      [v.canTip, v.tipGiven, v.tipSuggested],
      [
        true,
        10.0,
        [5, 10, 20],
      ],
    );
  });

  test('an older portal without the new details still reads', () {
    final v = BookingVoucher.fromJson({'code': 'abc'});
    expect(v.team, isEmpty);
    expect(v.canTip, isFalse);
    expect(v.wifiName, isNull);
    expect(v.detailsUrl, isNull);
  });

  final followed = {
    'code': 'abc',
    'start_time': '08:30',
    'pickup': 'Gwango Lodge',
    'team': [
      {
        'type': 'crew',
        'name': 'Rudo Banda',
        'role': 'guide',
        'photo_url': null,
      },
    ],
    'timeline': [
      {'key': 'paid', 'state': 'done', 'at': null},
      {'key': 'team', 'state': 'done', 'at': null},
      {'key': 'brief', 'state': 'done', 'at': '2026-12-09T17:00:00+02:00'},
      {'key': 'on_the_way', 'state': 'skipped', 'at': null},
      {'key': 'checked_in', 'state': 'done', 'at': '2026-12-10T09:05:00+02:00'},
      {'key': 'finished', 'state': 'now', 'at': null},
      {'key': 'review', 'state': 'next', 'at': null},
    ],
    'partners': [
      {
        'service': 'Sunset cruise',
        'by': 'Zambezi Cruises',
        'date': '2026-12-10',
        'time': '17:00',
        'status': 'checked_in',
      },
    ],
  };

  test('a ticket reads its timeline and the partners on the trip', () {
    final v = BookingVoucher.fromJson(followed);
    expect(v.timeline.map((s) => s.key).toList(), [
      'paid',
      'team',
      'brief',
      'on_the_way',
      'checked_in',
      'finished',
      'review',
    ]);
    expect(v.timeline.where((s) => s.done).length, 4);
    expect(v.timeline[3].state, 'skipped');
    expect(v.timeline[4].at, isNotNull);
    expect(v.partners.single.by, 'Zambezi Cruises');
    expect(v.partners.single.status, 'checked_in');
    expect(BookingTimeline.shows(v), isTrue);
    expect(
      BookingTimeline.shows(BookingVoucher.fromJson({'code': 'abc'})),
      isFalse,
    );
  });

  testWidgets('the timeline names the guide, the brief and the partner', (
    tester,
  ) async {
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      Get.reset();
      await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
      await Get.putAsync<ThemeController>(
        ThemeController.init,
        permanent: true,
      );
    });
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.getThemeData,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BookingTimeline(voucher: BookingVoucher.fromJson(followed)),
          ),
        ),
      ),
    );
    expect(find.text('Your guide: Rudo Banda'), findsOneWidget);
    expect(find.text('08:30 · Gwango Lodge'), findsOneWidget);
    expect(find.text('Finished'), findsOneWidget);
    expect(find.text('Sunset cruise with Zambezi Cruises'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
