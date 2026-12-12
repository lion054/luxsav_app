import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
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
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/modules/tanova/tanova_screen.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/location_service.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_weather.dart';

final _placeNow = DateTime.utc(2026, 9, 20, 9);
final _phoneClock = DateTime.utc(2026, 9, 20, 7);

class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 100),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TanovaScope(child: TanovaScreen(animationController: _c)),
  );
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
  });

  tearDown(() {
    Get.delete<NearYouController>(force: true);
    Get.delete<TanovaController>(force: true);
  });

  Future<void> open(WidgetTester tester, {required bool met}) async {
    SharedPreferences.setMockInitialValues({
      if (met) 'luxsav_meet_tanova_v1': true,
    });
    final near = NearYouController(
      location: FakeLocationService(
        const LocationFix(
          LocationStatus.granted,
          GeoPoint(-17.9243, 25.8572), // Victoria Falls
        ),
      ),
      weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
      clock: () => _phoneClock,
    );
    Get.put(near, permanent: true);
    await tester.runAsync(() async {
      Get.delete<PlansController>(force: true);
      Get.put(await PlansController.init(), permanent: true);
      await near.ensureLoaded();
    });
    tester.view.physicalSize = const Size(1000, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.getThemeData, home: const _Host()),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the tab leads with Plan my day for where you are', (
    tester,
  ) async {
    await open(tester, met: true);

    expect(find.text('Where to?'), findsOneWidget);
    expect(find.text('Plan my day'), findsOneWidget);
    expect(find.textContaining('Victoria Falls · 24°'), findsOneWidget);
    expect(find.text('What are you planning?'), findsOneWidget);
    expect(find.text('Meet Tanova'), findsNothing);
  });

  testWidgets('a first visit explains Tanova once', (tester) async {
    await open(tester, met: false);
    expect(find.text('Meet Tanova'), findsOneWidget);

    await tester.tap(find.text('GET STARTED'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Meet Tanova'), findsNothing);
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    expect(prefs!.getBool('luxsav_meet_tanova_v1'), isTrue);
  });

  testWidgets('without a place it asks where you are', (tester) async {
    SharedPreferences.setMockInitialValues({'luxsav_meet_tanova_v1': true});
    final near = NearYouController(
      location: FakeLocationService(
        const LocationFix(LocationStatus.serviceOff),
      ),
      weather: FakeWeatherService(null),
      clock: () => _phoneClock,
    );
    Get.put(near, permanent: true);
    await tester.runAsync(() async {
      Get.delete<PlansController>(force: true);
      Get.put(await PlansController.init(), permanent: true);
      await near.ensureLoaded();
    });
    tester.view.physicalSize = const Size(1000, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.getThemeData, home: const _Host()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Where are you today?'), findsOneWidget);
  });

  Finder budgetField() => find.byWidgetPredicate(
    (w) => w is TextField && w.keyboardType == TextInputType.number,
  );

  testWidgets(
    'a budget under the minimum says so, and settles to what is used',
    (tester) async {
      await open(tester, met: true);
      expect(find.textContaining('The minimum is'), findsNothing);

      await tester.enterText(budgetField(), '5');
      await tester.pump();
      expect(Get.find<TanovaController>().budget, TanovaController.minBudget);
      expect(find.textContaining('The minimum is'), findsOneWidget);

      // Leaving the field shows the budget that will really be used.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(budgetField()).controller!.text, '100');
      expect(find.textContaining('The minimum is'), findsNothing);
    },
  );

  testWidgets('a proper budget carries no warning', (tester) async {
    await open(tester, met: true);
    await tester.enterText(budgetField(), '3000');
    await tester.pump();
    expect(Get.find<TanovaController>().budget, 3000);
    expect(find.textContaining('The minimum is'), findsNothing);
  });

  testWidgets('the day-trip form offers the same occasions as Plan my day', (
    tester,
  ) async {
    await open(tester, met: true);
    expect(find.text('What’s the occasion?'), findsNothing);

    await tester.tap(find.text('Day trip'));
    await tester.pumpAndSettle();
    expect(find.text('What’s the occasion?'), findsOneWidget);
    for (final t in [
      'Anything',
      'Night out',
      'Dinner date',
      'Picnic',
      'Live event',
      'Family day',
      'Celebration',
      'Foodie day',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    // Four times of day, the evening among them.
    expect(find.text('Evening'), findsOneWidget);

    await tester.tap(find.text('Dinner date'));
    await tester.pumpAndSettle();
    final c = Get.find<TanovaController>();
    expect(c.theme, DayTheme.dinnerDate);
    expect(c.dayWindow!.id, 'evening');

    await tester.tap(find.text('Anything'));
    await tester.pumpAndSettle();
    expect(c.theme, isNull);
  });
}
