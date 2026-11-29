import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/modules/discover/country_screen.dart';
import 'package:luxsav_companion/modules/discover/stage_timeline.dart';
import 'package:luxsav_companion/modules/startup/catalogue_unavailable_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_weather.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/portal/$name.json').readAsStringSync())
        as Map<String, dynamic>;

/// The portal's real answers for Victoria Falls and Zanzibar, in which no
/// activity has a thrill level, a minimum age, coordinates or timed steps.
PortalData _portal() {
  final all = _fixture('destinations');
  return PortalParser.parse(
    PortalSnapshot(
      destinations: {
        'countries': all['countries'],
        'destinations': [
          for (final d in all['destinations'] as List)
            if (d['id'] == 6 || d['id'] == 11) d,
        ],
      },
      catalogues: {6: _fixture('catalogue_6'), 11: _fixture('catalogue_11')},
      fetchedAt: DateTime.utc(2026, 9, 24),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    await Get.putAsync<SavedController>(SavedController.init, permanent: true);
    await Get.putAsync<CurrencyController>(
      CurrencyController.init,
      permanent: true,
    );
  });

  setUp(() async {
    await Catalogue.load();
    Catalogue.usePortal(_portal());
  });

  group('an unknown thrill level', () {
    test('is never treated as easy', () {
      Thrill? unknown;
      expect(unknown.within(Thrill.easy), isFalse);
      expect(unknown.within(Thrill.moderate), isFalse);
      // With no limit on thrill, everything passes.
      expect(unknown.within(Thrill.thrill), isTrue);
    });

    test('a known level is judged against the limit', () {
      expect(Thrill.easy.within(Thrill.easy), isTrue);
      expect(Thrill.moderate.within(Thrill.easy), isFalse);
      expect(Thrill.moderate.within(Thrill.moderate), isTrue);
      expect(Thrill.thrill.within(Thrill.moderate), isFalse);
    });

    test('ranks in the middle where a level only orders things', () {
      Thrill? unknown;
      expect(unknown.rank, 1);
      expect(Thrill.easy.rank, 0);
      expect(Thrill.thrill.rank, 2);
    });

    test(
      'the portal\'s activities have none recorded, and none is invented',
      () {
        final acts = Catalogue.services(category: ServiceCategory.activity);
        expect(acts, isNotEmpty);
        expect(acts.every((s) => s.thrill == null), isTrue);
        expect(acts.every((s) => s.minAge == null), isTrue);
      },
    );

    test('a family day offers no activity it cannot vouch for', () {
      final c = TanovaController()
        ..destination = Catalogue.destinations.firstWhere((d) => d.id == 11)
        ..budget = 100000
        ..day = DateTime(2026, 10, 12)
        ..setTheme(DayTheme.familyDay);
      expect(c.dayTripOptions(), isEmpty);
    });

    test('an occasion with no limit on thrill still offers them', () {
      final c = TanovaController()
        ..destination = Catalogue.destinations.firstWhere((d) => d.id == 6)
        ..budget = 100000
        ..day = DateTime(2026, 10, 12)
        ..setTheme(DayTheme.event);
      c.dayWindow = TanovaController.searchWindows.firstWhere(
        (w) => w.id == 'full_day',
      );
      expect(c.dayTripOptions(), isNotEmpty);
    });

    test(
      'a dinner date still gets its table when no activity is known to suit',
      () {
        final now = DateTime.utc(2026, 9, 20, 14, 10);
        final request = DayRequest(
          destination: Catalogue.destinations.firstWhere((d) => d.id == 6),
          party: Party.adults(2),
          when: DayWhen.evening,
          theme: DayTheme.dinnerDate,
          title: 'Dinner',
        );
        final options = DayPlanner.build(
          request,
          fakeWeather(placeNow: now),
          now,
        );
        expect(options, isNotEmpty);
        for (final o in options) {
          expect(
            o.stops.any((s) => s.item.service.subtype == 'restaurant'),
            isTrue,
            reason: 'dinner is there',
          );
          // The dinner date's limit on thrill leaves out anything unrecorded.
          expect(
            o.stops.where((s) => s.item.service.subtype != 'restaurant'),
            isEmpty,
          );
        }
      },
    );
  });

  group('the timeline', () {
    Future<void> show(WidgetTester tester, ServiceItem item) async {
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: Scaffold(
            body: SingleChildScrollView(child: StageTimeline(item: item)),
          ),
        ),
      );
    }

    ServiceItem activity({
      List<ServiceStage> stages = const [],
      bool known = true,
    }) => ServiceItem(
      id: 'activity-1',
      category: ServiceCategory.activity,
      subtype: 'activity',
      name: 'Spice Tour',
      destinationId: 11,
      price: 45,
      priceUnit: 'per person',
      durationHours: 3,
      stages: stages,
      scheduleKnown: known,
      thrill: null,
    );

    testWidgets('invents no steps for the portal\'s activities', (
      tester,
    ) async {
      await show(tester, activity());
      expect(find.text('How it runs'), findsNothing);
    });

    testWidgets(
      'shows the steps the portal recorded, from the recorded start',
      (tester) async {
        await show(
          tester,
          activity(stages: [const ServiceStage(0, 'Meet', 'At the harbour')]),
        );
        expect(find.text('How it runs'), findsOneWidget);
        expect(find.text('Meet'), findsOneWidget);
        expect(find.textContaining('Starts at'), findsOneWidget);
      },
    );

    testWidgets(
      'with no recorded start it counts from "Start", not a clock time',
      (tester) async {
        await show(
          tester,
          activity(
            known: false,
            stages: [
              const ServiceStage(0, 'Meet', ''),
              const ServiceStage(45, 'Set off', ''),
            ],
          ),
        );
        expect(find.textContaining('Starts at'), findsNothing);
        expect(find.text('Start'), findsOneWidget);
        expect(find.text('+45 min'), findsOneWidget);
      },
    );
  });

  group('the country page', () {
    Future<void> show(WidgetTester tester, Country country) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: CountryScreen(country: country),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('leaves out facts the portal does not record', (tester) async {
      final country = Catalogue.countries.firstWhere(
        (c) => c.name == 'Zimbabwe',
      );
      expect(country.capital, isNull);
      await show(tester, country);
      expect(find.text('Capital'), findsNothing);
      expect(find.text('Currency'), findsNothing);
      expect(find.text('Dialling code'), findsNothing);
      // What it does have is shown.
      expect(find.text(country.summary), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the ones it has', (tester) async {
      await show(
        tester,
        const Country(
          name: 'Testland',
          summary: 'A place.',
          capital: 'Testville',
        ),
      );
      expect(find.text('Capital'), findsOneWidget);
      expect(find.text('Testville'), findsOneWidget);
      expect(find.text('Currency'), findsNothing);
    });
  });

  group('the first launch with no connection', () {
    testWidgets('says so and offers to try again', (tester) async {
      var tries = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: CatalogueUnavailableScreen(onRetry: () async => tries++),
        ),
      );
      expect(find.text('Let’s get you connected'), findsOneWidget);
      expect(find.textContaining('once'), findsOneWidget);

      await tester.tap(find.text('TRY AGAIN'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tries, 1);
    });
  });
}
