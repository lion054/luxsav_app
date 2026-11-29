import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/booking/plan_ground_section.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/portal/$name.json').readAsStringSync())
        as Map<String, dynamic>;

http.Response _json(Object? body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  200,
  headers: const {'content-type': 'application/json'},
);

/// Getting around at Victoria Falls, as luxsav.com's /api/ground gives it.
const _ground = {
  'data': {
    'transfer': {'id': 2, 'name': 'Some Transfers', 'price': 35},
    'cars': [
      {
        'id': 4,
        'type': 'car_hire',
        'name': 'Car Hire - Economy',
        'per_day': 55,
        'options': [
          {'value': 'sedan', 'name': 'Sedan', 'supplement': 0},
          {'value': 'suv', 'name': 'SUV', 'supplement': 30},
        ],
      },
      {
        'id': 3,
        'type': 'chauffeured_car',
        'name': 'Chauffeured Car - Full Day',
        'per_day': 120,
        'options': [
          {'value': 'sedan', 'name': 'Sedan', 'supplement': 0},
        ],
      },
    ],
    'passes': [
      {
        'id': 5,
        'type': 'transport_pass',
        'name': 'Daily Transport Pass',
        'per_day': 35,
        'options': [
          {
            'value': 'daily',
            'name': 'Daily Pass',
            'supplement': 20,
            'per_person': true,
          },
        ],
      },
    ],
  },
};

void main() {
  late Map<String, Map<String, dynamic>> bookings;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    final all = _fixture('destinations');
    Catalogue.usePortal(
      PortalParser.parse(
        PortalSnapshot(
          destinations: {
            'countries': all['countries'],
            'destinations': (all['destinations'] as List)
                .where((d) => d['id'] == 6)
                .toList(),
          },
          catalogues: {6: _fixture('catalogue_6')},
          fetchedAt: DateTime.utc(2026, 9, 24, 12),
        ),
      ),
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    bookings = {};
    TsokaTripService.baseUrl = 'https://luxsav.test';
    TsokaTripService.clientFactory = () => MockClient((r) async {
      if (r.url.path == '/api/ground') return _json(_ground);
      if (r.url.path == '/api/customer/bookings') {
        return _json({'data': bookings.values.toList()});
      }
      return http.Response('', 404);
    });
    Get.delete<PlansController>(force: true);
    Get.put(await PlansController.init());
    Get.delete<NotificationsController>(force: true);
    Get.put(await NotificationsController.init());
  });

  tearDown(() {
    TsokaTripService.baseUrl = '';
    TsokaTripService.clientFactory = http.Client.new;
  });

  TripPlan plan({List<PlanTransport> transports = const []}) {
    final activity = Catalogue.service('activity-2')!;
    return TripPlan(
      id: 'p1',
      title: '3 Days Victoria Falls',
      destination: Catalogue.destination(6),
      startDate: DateTime(2027, 3, 1),
      party: Party.adults(2),
      days: [
        PlanDay(items: [PlanItem.of(activity)]),
        const PlanDay(items: []),
        const PlanDay(items: []),
      ],
      transports: transports,
    );
  }

  group('getting around', () {
    test(
      'self-drive, chauffeured, transfers and passes, each with options',
      () async {
        final g = PlanGround(plan());
        await g.load();
        expect(g.options.selfDrive.single.name, 'Car Hire - Economy');
        expect(g.options.chauffeured.single.name, 'Chauffeured Car - Full Day');
        expect(g.options.transferId, 2);
        expect(g.options.passes.single.vehicles.single.name, 'Daily Pass');
        // Nothing chosen on the trip: transfers to each activity.
        expect(g.mode, GroundMode.transfers);
      },
    );

    test(
      'a car chosen on the trip is the one the booking starts with',
      () async {
        final hire = Catalogue.service('transport-4')!;
        final g = PlanGround(
          plan(
            transports: [
              PlanTransport(
                service: hire,
                vehicle: hire.vehicles.firstWhere((v) => v.name == 'SUV'),
                days: 3,
              ),
            ],
          ),
        );
        await g.load();
        expect(g.mode, GroundMode.car);
        expect(g.car!.id, 4);
        expect(g.vehicle!.name, 'SUV');
        expect(g.body()['transport'], '4:suv');
      },
    );

    test(
      'a pass is billed through Tanova, with no pick-ups or transfers',
      () async {
        final g = PlanGround(plan());
        await g.load();
        g.choose(GroundMode.pass, withCar: g.options.passes.single);
        final body = g.body();
        expect(body['transport'], '5:daily');
        expect(body.containsKey('transfer_id'), isFalse);
        expect(body.containsKey('car_mode'), isFalse);
        expect((body['stops'] as List).single['own_way'], isTrue);
        // US$20 a person a day, two people, three days.
        expect(g.estimate, 120);
      },
    );
  });

  group('paying later', () {
    Map<String, dynamic> booking(String code, String status) => {
      'code': code,
      'status': status,
      'total': 200,
      'paid': status == 'paid' ? 200 : 0,
      'currency': 'USD',
      'service': {'type': 'tour', 'id': 2, 'title': 'Tour'},
      'start_date': '2027-03-01',
      'end_date': '2027-03-01',
      'guests': 2,
    };

    Future<TripPlan> waiting() async {
      final p = plan().copyWith(
        status: PlanStatus.awaitingPayment,
        bookingRef: 'ABCDEF12',
        bookingCodes: ['abcdef1234', 'bcdefa1234'],
      );
      await Get.find<PlansController>().save(p);
      return p;
    }

    test('a trip awaiting payment is in Trips, not Saved', () async {
      await waiting();
      final plans = Get.find<PlansController>();
      expect(plans.trips.map((p) => p.id), contains('p1'));
      expect(plans.drafts.map((p) => p.id), isNot(contains('p1')));
    });

    test('it stays waiting until every booking is paid', () async {
      await waiting();
      bookings['abcdef1234'] = booking('abcdef1234', 'paid');
      bookings['bcdefa1234'] = booking('bcdefa1234', 'awaiting_payment');
      final plans = Get.find<PlansController>();
      expect(await plans.syncPayments('t'), 0);
      expect(plans.byId('p1')!.status, PlanStatus.awaitingPayment);

      bookings['bcdefa1234'] = booking('bcdefa1234', 'confirmed');
      expect(await plans.syncPayments('t'), 1);
      expect(plans.byId('p1')!.status, PlanStatus.booked);
      expect(plans.byId('p1')!.bookingRef, 'ABCDEF12');
    });

    test('cancelled by LuxSav, it goes back to being a draft', () async {
      await waiting();
      bookings['abcdef1234'] = booking('abcdef1234', 'cancelled');
      bookings['bcdefa1234'] = booking('bcdefa1234', 'cancelled');
      final plans = Get.find<PlansController>();
      expect(await plans.syncPayments('t'), 1);
      expect(plans.byId('p1')!.status, PlanStatus.draft);
      expect(plans.byId('p1')!.bookingCodes, isEmpty);
    });

    test('the status and codes are kept on the phone', () {
      final p = plan().copyWith(
        status: PlanStatus.awaitingPayment,
        bookingCodes: ['abc'],
      );
      final back = TripPlan.fromJson(
        jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>,
        known: {for (final t in p.party.travellers) t.id: t},
      );
      expect(back.status, PlanStatus.awaitingPayment);
      expect(back.bookingCodes, ['abc']);
    });
  });
}
