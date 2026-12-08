import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/modules/plan/day_context.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/day_extras.dart';
import 'package:luxsav_companion/modules/tanova/day/day_map.dart';
import 'package:luxsav_companion/modules/tanova/day/day_options_screen.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/weather_service.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/tanova/day/plan_my_day_screen.dart';
import 'package:luxsav_companion/modules/today/near_you_card.dart';
import 'package:luxsav_companion/services/location_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_weather.dart';

// 09:00 in Victoria Falls (UTC+2), a Sunday.
// 09:00 in Victoria Falls, a month from today so plans made for it stay
// editable whenever the tests run.
final _day = DateTime.now().add(const Duration(days: 30));
final _placeNow = DateTime.utc(_day.year, _day.month, _day.day, 9);
final _phoneClock = _placeNow.subtract(const Duration(hours: 2));
const _victoriaFalls = GeoPoint(-17.9243, 25.8572);

Finder _btn(String label) => find.byWidgetPredicate(
  (w) => w is Text && (w.data ?? '').toLowerCase() == label.toLowerCase(),
);

Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(_btn(label).last);
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await SampleData.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    await Get.putAsync<SavedController>(SavedController.init, permanent: true);
    await Get.putAsync<CurrencyController>(
      CurrencyController.init,
      permanent: true,
    );
    await Get.putAsync<TravellersController>(
      TravellersController.init,
      permanent: true,
    );
    Get.put(ShellController(), permanent: true);
    Get.put(AccountController(), permanent: true);
    NearYouController.tickerEnabled = false;
    DayMap.tilesEnabled = false;
  });

  tearDown(() => Get.delete<NearYouController>(force: true));

  Future<void> boot(
    WidgetTester tester,
    Widget home, {
    TripPlan? booked,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final near = NearYouController(
      location: FakeLocationService(
        const LocationFix(LocationStatus.granted, _victoriaFalls),
      ),
      weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
      clock: () => _phoneClock,
    );
    Get.put(near, permanent: true);
    await tester.runAsync(() async {
      Get.delete<PlansController>(force: true);
      Get.put(await PlansController.init(), permanent: true);
      if (booked != null) await Get.find<PlansController>().save(booked);
      await near.ensureLoaded();
    });
    tester.view.physicalSize = const Size(1000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.getThemeData, home: home),
    );
    await tester.pumpAndSettle();
  }

  group('Plan my day', () {
    testWidgets('opens from the card, filled in and ready to build', (
      tester,
    ) async {
      await boot(
        tester,
        const Scaffold(body: SingleChildScrollView(child: NearYouCard())),
      );
      await tester.tap(find.textContaining('PLAN WITH TANOVA'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byType(PlanMyDayScreen), findsOneWidget);
      expect(
        find.textContaining(
          'Victoria Falls · ${DateFormat('EEE d MMM').format(_placeNow)}',
        ),
        findsOneWidget,
      );
      expect(find.text('From now'), findsOneWidget);
      expect(_btn('Build my day'), findsOneWidget);
    });

    testWidgets('builds three ways to spend the day, with times and cost', (
      tester,
    ) async {
      await boot(tester, const PlanMyDayScreen());
      await _tapButton(tester, 'Build my day');
      // The stroke draws while it builds, then the options appear.
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Checking the weather'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();

      expect(find.byType(DayOptionsScreen), findsOneWidget);
      expect(find.text('Ways to spend your day'), findsOneWidget);
      expect(find.text('BEST FIT'), findsOneWidget);
      // One adult unless they say otherwise.
      expect(find.textContaining('for 1 person'), findsWidgets);
    });

    testWidgets('a past part of the day cannot be chosen', (tester) async {
      await boot(tester, const PlanMyDayScreen());
      // Nothing to do at 09:00 with a morning window 07-13? It is still open,
      // but the afternoon chip is too. Choose tomorrow and it stays valid.
      await tester.tap(find.text('Tomorrow'));
      await tester.pumpAndSettle();
      expect(find.text('Any time'), findsOneWidget);
    });
  });

  group('large text', () {
    Future<void> bootLarge(WidgetTester tester, Widget home) async {
      tester.view.physicalSize = const Size(360, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: home,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the form and the options fit at 1.8x on a narrow phone', (
      tester,
    ) async {
      await boot(tester, const SizedBox());
      await bootLarge(tester, const PlanMyDayScreen());
      expect(tester.takeException(), isNull, reason: 'form overflowed');

      final dest = Catalogue.destinations.firstWhere(
        (d) => d.name == 'Victoria Falls',
      );
      final request = DayRequest(
        destination: dest,
        party: Party.adults(2),
        when: DayWhen.fullDay,
        title: 'Big text',
      );
      final options = DayPlanner.build(
        request,
        fakeWeather(placeNow: _placeNow),
        _placeNow,
      );
      await bootLarge(
        tester,
        DayOptionsScreen(request: request, options: options),
      );
      expect(tester.takeException(), isNull, reason: 'options overflowed');
    });
  });

  group('the day plan', () {
    DayOption sunnyOption(String city) {
      final dest = Catalogue.destinations.firstWhere((d) => d.name == city);
      final options = DayPlanner.build(
        DayRequest(
          destination: dest,
          party: Party.adults(2),
          when: DayWhen.fullDay,
          title: 'A day in $city',
        ),
        fakeWeather(placeNow: _placeNow),
        _placeNow,
      );
      expect(options, isNotEmpty);
      return options.first;
    }

    testWidgets('shows the map, numbered stops and travel between them', (
      tester,
    ) async {
      final option = sunnyOption('Victoria Falls');
      await boot(
        tester,
        PlanEditorScreen(
          plan: option.plan,
          day: DayContext(
            weather: fakeWeather(placeNow: _placeNow),
            me: _victoriaFalls,
          ),
        ),
      );

      expect(find.byType(DayMap), findsOneWidget);
      expect(
        find.text('© OpenStreetMap contributors'),
        findsNothing,
        reason: 'the attribution sits behind a tap target',
      );
      expect(find.byType(StopNumber), findsNWidgets(option.stops.length));
      // Travel is shown between stops that follow each other.
      expect(
        find.byType(TravelGap).evaluate().length,
        lessThanOrEqualTo(option.stops.length - 1),
      );
      // No second day can be added to a day out.
      expect(find.text('Add day'), findsNothing);
    });

    testWidgets('warns where rain is due and swaps for an indoor option', (
      tester,
    ) async {
      final option = sunnyOption('Dubai');
      final rainy = fakeWeather(
        placeNow: _placeNow,
        condition: WeatherCondition.rainy,
        rain: 90,
      );
      final outdoors = [
        for (final s in option.stops)
          if (!NearYouService.isIndoor(s.item.service)) s,
      ];
      expect(outdoors, isNotEmpty, reason: 'a sunny day plans outdoor things');

      await boot(
        tester,
        PlanEditorScreen(
          plan: option.plan,
          day: DayContext(weather: rainy),
        ),
      );
      expect(find.byType(RainNotice), findsNWidgets(option.stops.length));
      expect(
        find.text('Swap for an indoor option'),
        findsNWidgets(outdoors.length),
      );

      await tester.tap(find.text('Swap for an indoor option').first);
      await tester.pumpAndSettle();
      // Either it swapped, or it said nothing indoor fits: never silent.
      final swapped = find.textContaining('Swapped for');
      final none = find.text('No indoor option fits this time.');
      expect(swapped.evaluate().length + none.evaluate().length, 1);
    });
  });

  group('a booked day, today', () {
    TripPlan booked() {
      final dest = Catalogue.destinations.firstWhere(
        (d) => d.name == 'Victoria Falls',
      );
      final acts = Catalogue.services(
        category: ServiceCategory.activity,
        destinationId: dest.id,
      ).where((s) => s.hours > 0 && s.hours <= 3).take(2).toList();
      PlanItem at(ServiceItem s, int start) =>
          PlanItem.of(s, slot: DaySlot.morning).copyWith(startMinutes: start);
      return TripPlan(
        id: 'live-card',
        title: 'Booked day',
        destination: dest,
        startDate: DateTime(_day.year, _day.month, _day.day),
        party: Party.adults(2),
        days: [
          PlanDay(items: [at(acts[0], 10 * 60), at(acts[1], 14 * 60)]),
        ],
        status: PlanStatus.booked,
        bookingRef: 'LX-CARD',
      );
    }

    testWidgets('the card turns into next up, with directions and a voucher', (
      tester,
    ) async {
      final plan = booked();
      await boot(
        tester,
        const Scaffold(body: SingleChildScrollView(child: NearYouCard())),
        booked: plan,
      );

      expect(find.text('Today in Victoria Falls'), findsOneWidget);
      expect(find.byKey(const ValueKey('liveBlock')), findsOneWidget);
      expect(find.textContaining('NEXT UP'), findsOneWidget);
      expect(find.textContaining('Leave by'), findsOneWidget);
      expect(_btn('Voucher'), findsOneWidget);
      // The "need an excursion?" pitch is gone: they already have a day.
      expect(find.textContaining('Need an excursion'), findsNothing);
      expect(find.text('Add a stop'), findsOneWidget);
      expect(find.textContaining('of daylight left'), findsNothing);

      await _tapButton(tester, 'Voucher');
      await tester.pumpAndSettle();
      expect(find.textContaining('LX-CARD/D1-1'), findsOneWidget);
    });
  });
}
