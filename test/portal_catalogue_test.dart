import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/catalogue_bootstrap.dart';
import 'package:luxsav_companion/data/plan_repository.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/portal/$name.json').readAsStringSync())
        as Map<String, dynamic>;

PortalSnapshot _snapshot({bool changed = false}) {
  final vf = _fixture('catalogue_6');
  final zanzibar = _fixture('catalogue_11');
  if (changed) {
    (zanzibar['activities'] as List).first['name'] = 'Renamed on the portal';
  }
  final all = _fixture('destinations');
  // Just the two places the fixtures cover.
  final places = (all['destinations'] as List)
      .where((d) => d['id'] == 6 || d['id'] == 11)
      .toList();
  return PortalSnapshot(
    destinations: {'countries': all['countries'], 'destinations': places},
    catalogues: {6: vf, 11: zanzibar},
    fetchedAt: DateTime.utc(2026, 9, 24, 12),
  );
}

http.Response _json(Object? body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  200,
  headers: const {'content-type': 'application/json'},
);

/// A portal that answers from the fixtures.
http.Client _portal({bool changed = false, int status = 200}) {
  final s = _snapshot(changed: changed);
  return MockClient((request) async {
    if (status != 200) return http.Response('nope', status);
    final path = request.url.path;
    if (path == '/api/destinations') {
      return _json(s.destinations);
    }
    if (path == '/api/catalogue') {
      final id = int.parse(request.url.queryParameters['location_id']!);
      return _json(s.catalogues[id]);
    }
    return http.Response('unknown', 404);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load(); // the bundled sample data, to prove it goes away
    TsokaTripService.baseUrl = 'https://luxsav.test';
    PortalCatalogueService.clientFactory = () => _portal();
  });

  tearDown(() {
    TsokaTripService.baseUrl = '';
    PortalCatalogueService.clientFactory = http.Client.new;
  });

  group('parsing the portal', () {
    late PortalData data;
    setUp(() => data = PortalParser.parse(_snapshot()));

    test('places and countries come from the portal, with its ids', () {
      expect(data.destinations.map((d) => d.name), [
        'Victoria Falls',
        'Zanzibar',
      ]);
      final vf = data.destinations.first;
      expect(vf.id, 6);
      expect(vf.country, 'Zimbabwe');
      expect(vf.image, startsWith('http'));
      expect(vf.teaser, isNotEmpty);
      expect(vf.location, isNotNull);
      expect(data.countries.keys, containsAll(['Zimbabwe', 'Tanzania']));
    });

    ServiceItem byId(String id) => data.services.firstWhere((s) => s.id == id);

    test('an activity keeps what the portal recorded and nothing else', () {
      final spice = byId('activity-72');
      expect(spice.category, ServiceCategory.activity);
      expect(spice.name, 'Spice Tour');
      expect(spice.price, 45);
      expect(spice.priceUnit, 'per person');
      expect(spice.durationHours, 3);
      expect(spice.type, 'Cultural Experience');
      expect(spice.destinationId, 11);
      expect(spice.slot, DaySlot.morning);
      expect(spice.scheduleKnown, isTrue);
      expect(spice.image, startsWith('http'));
      expect(spice.description, isNotEmpty);
      expect(ServiceLabels_includes(spice), contains('Cultural guide'));
      // Not recorded, so not known.
      expect(spice.thrill, isNull);
      expect(spice.minAge, isNull);
      expect(spice.stages, isEmpty);
    });

    test(
      'with no coordinates it sits at the place\'s centre, marked approximate',
      () {
        final spice = byId('activity-72');
        final zanzibar = data.destinations.firstWhere((d) => d.id == 11);
        expect(spice.locationApprox, isTrue);
        expect(spice.location!.lat, zanzibar.location!.lat);
      },
    );

    test('a long trip takes the whole day', () {
      final chobe = byId('day_trip-1');
      expect(chobe.subtype, 'day_trip');
      expect(chobe.durationHours, 10);
      expect(chobe.slot, DaySlot.fullDay);
    });

    test('a package has its nights and, unrecorded, no board', () {
      final p = byId('package-463');
      expect(p.category, ServiceCategory.package);
      expect(p.packageNights, 1);
      expect(p.board, isNull);
      expect(p.itinerary, isEmpty);
    });

    test('stays are priced per night and carry their rooms', () {
      final s = byId('stay-1');
      expect(s.category, ServiceCategory.stay);
      expect(s.priceUnit, 'per night');
      expect(s.rooms, isNotEmpty);
      expect(s.rooms.first.price, greaterThan(0));
    });

    test('transport carries its vehicles and maps to a mode', () {
      final t = data.services.firstWhere(
        (s) =>
            s.category == ServiceCategory.transport &&
            s.subtype == 'chauffeured_car',
      );
      expect(t.vehicles, isNotEmpty);
      expect(t.transportMode, TransportMode.withDriver);
      expect(t.priceUnit, 'per day');
    });

    test('restaurants arrive with their place', () {
      final vf = data.restaurants.where((r) => r.destinationId == 6);
      expect(vf, isNotEmpty);
      expect(vf.any((r) => r.opens != null), isTrue);
    });

    test('every service belongs to a place in the list', () {
      final ids = data.destinations.map((d) => d.id).toSet();
      expect(data.services.every((s) => ids.contains(s.destinationId)), isTrue);
    });

    test(
      'an activity the portal gives no time slot for has no known schedule',
      () {
        final d = data.destinations.first;
        final item = PortalParser.service({
          'id': 'activity-9',
          'category': 'activity',
          'subtype': 'activity',
          'name': 'Sunset Walk',
          'price': 10,
          'duration_hours': 2,
          'slot': null,
          'start_minutes': null,
        }, d);
        expect(item.scheduleKnown, isFalse);
        expect(item.thrill, isNull);
        expect(item.minAge, isNull);
      },
    );

    test('a listing keeps its own photographs, and only those', () {
      final d = data.destinations.first;
      final item = PortalParser.service({
        'id': 'activity-9',
        'category': 'activity',
        'subtype': 'activity',
        'name': 'Sunset Walk',
        'price': 10,
        'image': 'https://x.test/a.jpg',
        'images': ['https://x.test/a.jpg', 'https://x.test/b.jpg', null],
      }, d);
      expect(item.images, ['https://x.test/a.jpg', 'https://x.test/b.jpg']);
      final none = PortalParser.service({
        'id': 'activity-10',
        'category': 'activity',
        'subtype': 'activity',
        'name': 'Night Walk',
        'price': 10,
      }, d);
      expect(none.images, isEmpty);
    });
  });

  group('replacing the bundled data', () {
    test('nothing of the sample data survives', () {
      expect(Catalogue.destinations.any((d) => d.name == 'Capetown'), isTrue);
      final before = Catalogue.revision.value;

      Catalogue.usePortal(PortalParser.parse(_snapshot()));

      expect(Catalogue.usesPortal, isTrue);
      expect(Catalogue.revision.value, before + 1);
      expect(Catalogue.destinations.map((d) => d.name), [
        'Victoria Falls',
        'Zanzibar',
      ]);
      expect(Catalogue.destinations.any((d) => d.name == 'Capetown'), isFalse);
      // Only the portal's services remain.
      final portalIds = PortalParser.parse(
        _snapshot(),
      ).services.map((s) => s.id).toSet();
      expect(
        Catalogue.services().every((s) => portalIds.contains(s.id)),
        isTrue,
      );
      expect(Catalogue.restaurantsFor(6), isNotEmpty);
      expect(
        Catalogue.countries.map((c) => c.name),
        containsAll(['Zimbabwe', 'Tanzania']),
      );
    });

    test('the sample data is used only when no server is configured', () async {
      TsokaTripService.baseUrl = '';
      final source = await CatalogueBootstrap.start();
      expect(source, CatalogueSource.design);
      expect(Catalogue.usesPortal, isFalse);
    });
  });

  group('the traveller\'s own trips', () {
    test(
      'the sample trips are not shown against the portal\'s catalogue',
      () async {
        await SampleData.load();
        final sampleMode = await LocalPlanRepository().load();
        expect(
          sampleMode,
          isNotEmpty,
          reason: 'sample data still shows in design builds',
        );

        Catalogue.usePortal(PortalParser.parse(_snapshot()));
        final live = await LocalPlanRepository().load();
        expect(live, isEmpty);
      },
    );

    test(
      'a trip saved against places that no longer exist is skipped, not a crash',
      () async {
        SharedPreferences.setMockInitialValues({
          'luxsav_plans_v1': [
            jsonEncode({
              'id': 'old',
              'destination': 4,
              'title': 'From an older build',
            }),
          ],
        });
        Catalogue.usePortal(PortalParser.parse(_snapshot()));
        expect(await LocalPlanRepository().load(), isEmpty);
      },
    );
  });

  group('the snapshot', () {
    test('survives being saved and read back', () {
      final s = _snapshot();
      final back = PortalSnapshot.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
      );
      expect(back.fetchedAt, s.fetchedAt);
      expect(back.catalogues.keys, [6, 11]);
      expect(back.sameContentAs(s), isTrue);
    });

    test('tells a real change from a new timestamp', () {
      final s = _snapshot();
      final later = _snapshot()..catalogues[6]!['generated_at'] = 'tomorrow';
      expect(later.sameContentAs(s), isTrue);
      expect(_snapshot(changed: true).sameContentAs(s), isFalse);
    });
  });

  group('fetching', () {
    test('asks for the places, then each place', () async {
      final calls = <String>[];
      PortalCatalogueService.clientFactory = () {
        final inner = _portal();
        return MockClient((r) {
          calls.add(r.url.path + (r.url.hasQuery ? '?${r.url.query}' : ''));
          return inner
              .send(http.Request(r.method, r.url))
              .then(http.Response.fromStream);
        });
      };
      final s = await PortalCatalogueService.fetch();
      expect(calls.first, '/api/destinations');
      expect(
        calls,
        containsAll([
          '/api/catalogue?location_id=6',
          '/api/catalogue?location_id=11',
        ]),
      );
      expect(s.catalogues.keys.toSet(), {6, 11});
    });

    test(
      'asks for the traveller\'s language, and only when there is one',
      () async {
        final calls = <String>[];
        PortalCatalogueService.clientFactory = () {
          final inner = _portal();
          return MockClient((r) {
            calls.add(r.url.path + (r.url.hasQuery ? '?${r.url.query}' : ''));
            return inner
                .send(http.Request(r.method, r.url))
                .then(http.Response.fromStream);
          });
        };
        addTearDown(() => PortalCatalogueService.language = '');

        PortalCatalogueService.language = 'fr';
        await PortalCatalogueService.fetch();
        expect(calls.first, '/api/destinations?lang=fr');
        expect(calls, contains('/api/catalogue?location_id=6&lang=fr'));

        calls.clear();
        PortalCatalogueService.language = '';
        await PortalCatalogueService.fetch();
        expect(calls.first, '/api/destinations');
      },
    );

    test('a portal that answers with an error is unavailable', () async {
      PortalCatalogueService.clientFactory = () => _portal(status: 502);
      expect(PortalCatalogueService.fetch(), throwsA(isA<PortalUnavailable>()));
    });

    test('a portal that cannot be reached is unavailable', () async {
      PortalCatalogueService.clientFactory = () =>
          MockClient((_) async => throw const SocketException('down'));
      expect(PortalCatalogueService.fetch(), throwsA(isA<PortalUnavailable>()));
    });

    test('with no server configured it does not try', () async {
      TsokaTripService.baseUrl = '';
      expect(PortalCatalogueService.fetch(), throwsA(isA<PortalUnavailable>()));
    });
  });

  group('starting up', () {
    test('the first launch loads from the portal and keeps a copy', () async {
      final source = await CatalogueBootstrap.start();
      expect(source, CatalogueSource.network);
      expect(Catalogue.usesPortal, isTrue);
      expect(Catalogue.destinations, hasLength(2));
      expect(await PortalCatalogueService.readCache(), isNotNull);
    });

    test('with no connection and nothing saved it says so', () async {
      PortalCatalogueService.clientFactory = () => _portal(status: 502);
      expect(await CatalogueBootstrap.start(), CatalogueSource.unavailable);
      // Nothing half-loaded: the sample data was not switched on.
      expect(Catalogue.usesPortal, isFalse);
    });

    test(
      'later launches open from the saved copy, even with no connection',
      () async {
        await PortalCatalogueService.writeCache(_snapshot());
        PortalCatalogueService.clientFactory = () =>
            MockClient((_) async => throw const SocketException('offline'));

        final source = await CatalogueBootstrap.start();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(source, CatalogueSource.cache);
        expect(Catalogue.usesPortal, isTrue);
        expect(Catalogue.destinations, hasLength(2));
      },
    );

    test('a background refresh with nothing new changes nothing', () async {
      final cached = _snapshot();
      await PortalCatalogueService.writeCache(cached);
      final before = Catalogue.revision.value;
      expect(await CatalogueBootstrap.refresh(current: cached), isFalse);
      expect(Catalogue.revision.value, before);
    });

    test('a background refresh with news swaps it in and keeps it', () async {
      final cached = _snapshot();
      await PortalCatalogueService.writeCache(cached);
      Catalogue.usePortal(PortalParser.parse(cached));
      final before = Catalogue.revision.value;
      PortalCatalogueService.clientFactory = () => _portal(changed: true);

      expect(await CatalogueBootstrap.refresh(current: cached), isTrue);

      expect(Catalogue.revision.value, before + 1);
      expect(
        Catalogue.services().any((s) => s.name == 'Renamed on the portal'),
        isTrue,
      );
      final saved = await PortalCatalogueService.readCache();
      expect(saved!.sameContentAs(cached), isFalse);
    });

    test('a background refresh that fails keeps what the app has', () async {
      final cached = _snapshot();
      Catalogue.usePortal(PortalParser.parse(cached));
      PortalCatalogueService.clientFactory = () => _portal(status: 500);
      expect(await CatalogueBootstrap.refresh(current: cached), isFalse);
      expect(Catalogue.destinations, hasLength(2));
    });

    test('a saved copy that cannot be read is ignored and replaced', () async {
      SharedPreferences.setMockInitialValues({
        PortalCatalogueService.cacheKey: '{"not": "a snapshot"}',
      });
      expect(await CatalogueBootstrap.start(), CatalogueSource.network);
    });
  });
}

// ignore: non_constant_identifier_names
String ServiceLabels_includes(ServiceItem s) => s.includes;
