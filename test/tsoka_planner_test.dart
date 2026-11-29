import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/modules/tanova/day/day_options_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/tsoka_planner_service.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/portal/$name.json').readAsStringSync())
        as Map<String, dynamic>;

http.Response _json(Object? body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: const {'content-type': 'application/json'},
);

/// A luxsav.com that answers the planner endpoints from captured portal
/// answers, and remembers what it was asked.
class _Planner {
  final requests = <String, Map<String, dynamic>>{};
  int status = 200;
  Object? Function(String path)? answer;

  http.Client client() => MockClient((request) async {
    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : (request.body.startsWith('{')
              ? jsonDecode(request.body) as Map<String, dynamic>
              : Uri.splitQueryString(request.body));
    requests[request.url.path] = body;
    if (status != 200) return http.Response('nope', status);
    return _json(answer!(request.url.path));
  });
}

Destination _victoriaFalls() =>
    Catalogue.destinations.firstWhere((d) => d.name == 'Victoria Falls');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Planner planner;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    final all = _fixture('destinations');
    Catalogue.usePortal(
      PortalParser.parse(
        PortalSnapshot(
          destinations: {
            'countries': all['countries'],
            'destinations': (all['destinations'] as List)
                .where((d) => d['id'] == 6 || d['id'] == 11)
                .toList(),
          },
          catalogues: {
            6: _fixture('catalogue_6'),
            11: _fixture('catalogue_11'),
          },
          fetchedAt: DateTime.utc(2026, 9, 24, 12),
        ),
      ),
    );
  });

  setUp(() {
    planner = _Planner();
    TsokaTripService.baseUrl = 'https://luxsav.test';
    TsokaTripService.clientFactory = planner.client;
  });

  tearDown(() {
    TsokaTripService.baseUrl = '';
    TsokaTripService.clientFactory = http.Client.new;
  });

  DayRequest request({DayTheme? theme, double? budget = 500}) => DayRequest(
    destination: _victoriaFalls(),
    party: Party.adults(2),
    when: theme?.when ?? DayWhen.rest,
    interests: const {'adventure'},
    budget: budget,
    theme: theme,
    title: 'Your day',
  );

  final placeNow = DateTime.utc(2026, 11, 2, 10);

  group('a day planned by the portal', () {
    test('becomes options made of the catalogue entries it chose', () async {
      planner.answer = (_) => _fixture('day_6');
      final options = await TsokaPlannerService.dayPlan(
        request(),
        null,
        placeNow,
      );

      expect(options, isNotNull);
      expect(options!.length, 2);
      final first = options.first;
      expect(first.style, DayStyle.bestFit);
      expect(
        [for (final s in first.stops) s.item.service.id],
        ['activity-29', 'activity-70'],
      );
      // When each stop starts is the portal's word.
      expect(first.stops.first.item.start, 780);
      expect(first.stops.last.item.start, 1140);
      // The stops are the app's own catalogue entries, photos and all.
      expect(
        first.stops.first.item.service,
        same(Catalogue.service('activity-29')),
      );
      expect(first.plan.destination.name, 'Victoria Falls');
      expect(first.total, greaterThan(0));
    });

    test('is asked the way the portal expects', () async {
      planner.answer = (_) => _fixture('day_6');
      await TsokaPlannerService.dayPlan(request(), null, placeNow);

      final sent = planner.requests['/api/tanova/day']!;
      expect(sent['location_id'], _victoriaFalls().id);
      expect(sent['when'], 'rest');
      expect(sent['now_minutes'], 600);
      expect(sent['budget'], 500);
      expect(sent['interests'], ['adventure']);
      expect(sent['party'], [
        {'age': null, 'child': false},
        {'age': null, 'child': false},
      ]);
      expect(sent.containsKey('occasion'), isFalse);
    });

    test('an occasion is sent by its name and can be just a meal', () async {
      planner.answer = (_) => _fixture('day_6_dinner');
      final options = await TsokaPlannerService.dayPlan(
        request(theme: DayTheme.dinnerDate, budget: null),
        null,
        placeNow,
      );

      expect(planner.requests['/api/tanova/day']!['occasion'], 'dinner_date');
      expect(planner.requests['/api/tanova/day']!.containsKey('budget'), false);
      expect(options, isNotEmpty);
      final stop = options!.first.stops.single;
      expect(stop.item.service.id, startsWith('restaurant:'));
      expect(stop.item.start, 19 * 60);
      expect(
        options.map((o) => o.stops.single.item.service.id).toSet().length,
        options.length,
        reason: 'each option eats somewhere different',
      );
    });

    test('every occasion has a name the portal knows', () {
      final names = [
        for (final t in DayTheme.values) TsokaPlannerService.occasionId(t),
      ];
      expect(names, [
        'night_out',
        'dinner_date',
        'picnic',
        'event',
        'family_day',
        'celebration',
        'foodie',
      ]);
    });

    test('a stop the app does not know is left out, not invented', () async {
      final answer = _fixture('day_6');
      (answer['options'] as List).first['stops'].add({
        'service_id': 'activity-99999',
        'kind': 'activity',
        'start_minutes': 900,
        'end_minutes': 960,
      });
      planner.answer = (_) => answer;
      final options = await TsokaPlannerService.dayPlan(
        request(),
        null,
        placeNow,
      );
      expect(options!.first.stops.length, 2);
    });

    test(
      'an empty answer means nothing fits, which is not a failure',
      () async {
        planner.answer = (_) => {'window': null, 'options': []};
        expect(
          await TsokaPlannerService.dayPlan(request(), null, placeNow),
          isEmpty,
        );
      },
    );

    test(
      'a portal that cannot be reached is a failure, not an empty day',
      () async {
        planner.status = 502;
        expect(
          await TsokaPlannerService.dayPlan(request(), null, placeNow),
          isNull,
        );
        TsokaTripService.clientFactory = () =>
            MockClient((_) async => throw const SocketException('offline'));
        expect(
          await TsokaPlannerService.dayPlan(request(), null, placeNow),
          isNull,
        );
      },
    );

    test('without a portal there is nothing to ask', () async {
      TsokaTripService.baseUrl = '';
      expect(
        await TsokaPlannerService.dayPlan(request(), null, placeNow),
        isNull,
      );
    });
  });

  group('day trips planned by the portal', () {
    test('come back as catalogue entries, with somewhere to eat', () async {
      planner.answer = (_) => {
        'trips': ['day_trip-1', 'nope-1', 'activity-29'],
        'restaurants': ['restaurant:40', 'restaurant:1', 'restaurant:999'],
      };
      final found = await TsokaPlannerService.dayTrips(
        destination: _victoriaFalls(),
        party: Party.adults(2),
        budget: 1000,
        start: '07:00',
        end: '19:00',
        theme: DayTheme.familyDay,
      );

      final sent = planner.requests['/api/tanova/day-trips']!;
      expect(sent['occasion'], 'family_day');
      expect(sent['start'], '07:00');
      expect(sent['budget'], 1000);
      expect(found, isNotNull);
      // Ids the app doesn't have are dropped.
      expect(found!.trips.map((s) => s.id), ['day_trip-1', 'activity-29']);
      expect(found.restaurants.map((r) => r.id), [40, 1]);
    });

    test('fail plainly when the portal does', () async {
      planner.status = 500;
      expect(
        await TsokaPlannerService.dayTrips(
          destination: _victoriaFalls(),
          party: Party.adults(2),
          budget: 1000,
        ),
        isNull,
      );
    });

    test(
      'the controller asks the portal, and says so when it cannot',
      () async {
        planner.answer = (_) => {
          'trips': ['activity-29'],
          'restaurants': <String>[],
        };
        final c = TanovaController()
          ..destination = _victoriaFalls()
          ..budget = 800
          ..setDayWindow(TanovaController.dayWindows.first);
        final found = await c.loadDayTrips();
        expect(found!.trips.map((s) => s.id), ['activity-29']);
        expect(planner.requests['/api/tanova/day-trips']!['start'], '07:00');

        planner.status = 502;
        expect(await c.loadDayTrips(), isNull);
      },
    );
  });

  group('a multi-day trip generated by the portal', () {
    setUp(() => planner.answer = (_) => _fixture('generate_6'));

    TanovaController search() => TanovaController()
      ..tripType = TripType.multiDay
      ..destination = _victoriaFalls()
      ..budget = 3000
      ..dateRange = DateTimeRange(
        start: DateTime(2026, 11, 2),
        end: DateTime(2026, 11, 5),
      );

    test('uses the entries in the catalogue, and its restaurants', () async {
      final c = search();
      await c.buildItineraries();
      expect(c.searchFailed, isFalse);

      final options = c.buildPackages();
      expect(options.length, 8);
      final ids = [
        for (final o in options)
          for (final i in o.plan.allItems) i.service.id,
      ];
      expect(ids, isNotEmpty);
      // Nothing was made up: every stop is something the portal lists.
      expect(ids.where((id) => id.startsWith('tsoka:')), isEmpty);
      expect(ids, contains('package-466'));
      expect(ids.where((id) => id.startsWith('restaurant:')), isNotEmpty);
      for (final id in ids) {
        expect(Catalogue.service(id), isNotNull, reason: id);
      }
    });

    test(
      'shows nothing of its own when the portal cannot be reached',
      () async {
        planner.status = 502;
        final c = search();
        await c.buildItineraries();

        expect(c.searchFailed, isTrue);
        expect(c.buildPackages(), isEmpty);
        expect(c.results().built, isEmpty);
      },
    );

    test('at most ten results with the packages that fit', () async {
      final c = search();
      await c.buildItineraries();
      final r = c.results();
      expect(r.built.length + r.ready.length, lessThanOrEqualTo(10));
      expect(r.built.length, greaterThanOrEqualTo(5));
    });
  });

  testWidgets('a planner that cannot be reached says so and offers to retry', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.getThemeData,
        home: DayOptionsScreen(
          request: request(),
          options: const [],
          failed: true,
          whiteLabel: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Tanova couldn’t plan your day'), findsOneWidget);
    expect(find.text('TRY AGAIN'), findsOneWidget);
    // Not the "nothing fits" screen.
    expect(find.text(Loc.alized.dp_none_h), findsNothing);
  });
}
