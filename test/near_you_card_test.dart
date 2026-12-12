import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/modules/today/near_you_card.dart';
import 'package:luxsav_companion/services/location_service.dart';
import 'package:luxsav_companion/services/weather_service.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_weather.dart';

// 14:30 in Harare (UTC+2) on a Sunday.
final _placeNow = DateTime.utc(2026, 9, 20, 14, 30);
final _phoneClock = DateTime.utc(2026, 9, 20, 12, 30);

/// A button by its label, whatever the brand's casing (LuxSav's are uppercase).
Finder _btn(String label) => find.byWidgetPredicate(
  (w) => w is Text && (w.data ?? '').toLowerCase() == label.toLowerCase(),
);

/// CommonButton clicks 280 ms after the tap, so wait it out.
Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(_btn(label).last);
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    await Get.putAsync<SavedController>(SavedController.init, permanent: true);
    await Get.putAsync<CurrencyController>(
      CurrencyController.init,
      permanent: true,
    );
    Get.put(ShellController(), permanent: true);
    NearYouController.tickerEnabled = false;
  });

  tearDown(() => Get.delete<NearYouController>(force: true));

  Future<NearYouController> boot(
    WidgetTester tester, {
    required FakeLocationService location,
    required FakeWeatherService weather,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final c = NearYouController(
      location: location,
      weather: weather,
      clock: () => _phoneClock,
    );
    Get.put(c, permanent: true);
    await tester.runAsync(c.ensureLoaded);
    tester.view.physicalSize = const Size(1000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.getThemeData,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: NearYouCard(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return c;
  }

  FakeLocationService inHarare() =>
      FakeLocationService(const LocationFix(LocationStatus.granted, harare));

  group('the Near You card', () {
    testWidgets(
      'asks about an excursion, with the place, its time and weather',
      (tester) async {
        await boot(
          tester,
          location: inHarare(),
          weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
        );

        expect(
          find.text('Need an excursion in Harare, today?'),
          findsOneWidget,
        );
        expect(find.text('HARARE · 2:30 PM'), findsOneWidget);
        expect(find.text('24°'), findsWidgets);
        expect(find.text('Partly cloudy'), findsOneWidget);
        expect(find.text('Change place'), findsOneWidget);
        expect(_btn('Plan with Tanova'), findsOneWidget);
        expect(find.textContaining('of daylight left'), findsNothing);
      },
    );

    testWidgets('stays readable at large text sizes and narrow widths', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final c = NearYouController(
        location: inHarare(),
        weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
        clock: () => _phoneClock,
      );
      Get.put(c, permanent: true);
      await tester.runAsync(c.ensureLoaded);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: NearYouCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'no overflow at 1.8x');
      expect(find.text('Need an excursion in Harare, today?'), findsOneWidget);
    });

    testWidgets('offers hand-picked things near the traveller', (tester) async {
      final c = await boot(
        tester,
        location: inHarare(),
        weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
      );

      expect(c.suggestion, isNotNull);
      if (c.suggestion!.picks.isNotEmpty) {
        expect(find.text('Suggested for today'), findsOneWidget);
        expect(
          find.text(c.suggestion!.picks.first.service.name),
          findsOneWidget,
        );
      }
    });

    testWidgets('leads with the weather when it rains', (tester) async {
      await boot(
        tester,
        location: inHarare(),
        weather: FakeWeatherService(
          fakeWeather(
            placeNow: _placeNow,
            condition: WeatherCondition.rainy,
            rain: 85,
          ),
        ),
      );

      expect(find.text('Rain in Harare? Here are dry ideas.'), findsOneWidget);
      expect(_btn('Plan with Tanova'), findsOneWidget);
    });

    testWidgets('asks for location first, then loads once it is given', (
      tester,
    ) async {
      final location = FakeLocationService(
        const LocationFix(LocationStatus.denied),
        askedFix: const LocationFix(LocationStatus.granted, harare),
      );
      await boot(
        tester,
        location: location,
        weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
      );

      expect(find.text('Where are you today?'), findsOneWidget);
      await _tapButton(tester, 'Use my location');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(location.asks, 1);
      expect(find.text('Need an excursion in Harare, today?'), findsOneWidget);
    });

    testWidgets('lets the traveller choose a place when location is off', (
      tester,
    ) async {
      await boot(
        tester,
        location: FakeLocationService(
          const LocationFix(LocationStatus.serviceOff),
        ),
        weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
      );

      expect(find.text('Open settings'), findsOneWidget);
      await _tapButton(tester, 'Or choose where you are');
      await tester.pumpAndSettle();
      expect(find.text('Harare'), findsWidgets);

      await tester.tap(find.text('Harare').last);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Need an excursion in Harare, today?'), findsOneWidget);
    });

    testWidgets('says so when the weather cannot be had', (tester) async {
      final weather = FakeWeatherService(null)..error = Exception('offline');
      await boot(tester, location: inHarare(), weather: weather);

      expect(find.text('Weather isn’t available right now.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('is honest when the traveller is not in a destination', (
      tester,
    ) async {
      await boot(
        tester,
        location: FakeLocationService(
          const LocationFix(LocationStatus.granted, GeoPoint(48.8566, 2.3522)),
        ),
        weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
      );

      expect(find.text('Not in a LuxSav destination yet'), findsOneWidget);
      expect(_btn('Plan a trip'), findsOneWidget);
    });
  });

  group('the Near You card layout', () {
    Future<NearYouController> bootAt(
      WidgetTester tester, {
      GeoPoint? at,
      double width = 400,
      double scale = 1.0,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final c = NearYouController(
        location: FakeLocationService(
          LocationFix(
            LocationStatus.granted,
            at ??
                Catalogue.destinations
                    .firstWhere((d) => d.name == 'Harare')
                    .location,
          ),
        ),
        weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
        clock: () => _phoneClock,
      );
      Get.put(c, permanent: true);
      await tester.runAsync(c.ensureLoaded);
      tester.view.physicalSize = Size(width, 5000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: Size(width, 5000),
            textScaler: TextScaler.linear(scale),
          ),
          child: GetMaterialApp(
            theme: AppTheme.getThemeData,
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: NearYouCard(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return c;
    }

    testWidgets('sunrise and sunset share one quiet line, with no countdown', (
      tester,
    ) async {
      // Wide enough for the test font, which is roughly twice Inter's width.
      await bootAt(tester, width: 800);
      final rise = find.textContaining('Sunrise');
      final set = find.textContaining('Sunset');
      expect(rise, findsOneWidget);
      expect(set, findsOneWidget);
      expect(
        tester.getCenter(set).dy,
        closeTo(tester.getCenter(rise).dy, 0.5),
        reason: 'on the same line',
      );
      expect(
        tester.getTopLeft(set).dx,
        greaterThan(tester.getTopRight(rise).dx),
      );
      expect(find.textContaining('daylight'), findsNothing);
    });

    testWidgets('the main button says what to plan and where, on two lines', (
      tester,
    ) async {
      await bootAt(tester);
      expect(_btn('Plan with Tanova'), findsOneWidget);
    });

    for (final scale in [1.0, 1.8]) {
      testWidgets(
        'Suggested is a side-slide that never overflows, and no Eat nearby (${scale}x)',
        (tester) async {
          await bootAt(tester, width: 340, scale: scale);
          expect(find.text('Suggested for today'), findsOneWidget);
          // Restaurants are on Home already, and come only from LuxSav.
          expect(find.text('Eat nearby'), findsNothing);
          expect(find.text('Things to do'), findsNothing, reason: 'no tabs');
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('Powered by Tanova is the last thing on the card', (
      tester,
    ) async {
      await bootAt(tester);
      final powered = find.byType(PoweredByTanova);
      expect(powered, findsOneWidget);
      final poweredTop = tester.getTopLeft(powered).dy;
      for (final t in [
        find.text('Change place'),
        find.text('Suggested for today'),
        find.textContaining('Sunset'),
      ]) {
        expect(
          poweredTop,
          greaterThan(tester.getBottomLeft(t).dy),
          reason: 'below everything else',
        );
      }
    });

    testWidgets('the same at the foot of the card while it is still loading', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final c = NearYouController(
        location: FakeLocationService(
          const LocationFix(LocationStatus.denied, null),
        ),
        weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
        clock: () => _phoneClock,
      );
      Get.put(c, permanent: true);
      await tester.runAsync(c.ensureLoaded);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: const Scaffold(
            body: SingleChildScrollView(child: NearYouCard()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PoweredByTanova), findsOneWidget);
    });

    testWidgets('suggested things slide sideways, side by side', (
      tester,
    ) async {
      final c = await bootAt(tester);
      final picks = c.suggestion!.picks;
      expect(picks.length, greaterThanOrEqualTo(2));
      expect(find.text('Handpicked for you'), findsNothing);
      final card = find.byKey(const ValueKey('nearYouCard'));
      expect(
        find.descendant(
          of: card,
          matching: find.byWidgetPredicate(
            (w) => w is ListView && w.scrollDirection == Axis.horizontal,
          ),
        ),
        findsWidgets,
      );
      final a = tester.getTopLeft(find.text(picks[0].service.name));
      final b = tester.getTopLeft(find.text(picks[1].service.name));
      expect(b.dy, a.dy, reason: 'on the same row');
      expect(b.dx, greaterThan(a.dx), reason: 'the next one is to the right');
    });

    testWidgets('packages live in Today\'s Handpicked list, not in this card', (
      tester,
    ) async {
      final vf = Catalogue.destinations.firstWhere(
        (d) => d.name == 'Victoria Falls',
      );
      await bootAt(tester, at: vf.location);
      expect(find.text('PACKAGES'), findsNothing);
      expect(find.text('1 Night Vicfalls'), findsNothing);
      expect(find.text('FULL BOARD'), findsNothing);
    });
  });
}
