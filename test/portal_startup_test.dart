import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/common/common.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/app_ready.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/luxsav_app.dart';
import 'package:luxsav_companion/modules/bottom_tab/bottom_tab_screen.dart';
import 'package:luxsav_companion/modules/onboarding/welcome_screen.dart';
import 'package:luxsav_companion/modules/startup/catalogue_gate.dart';
import 'package:luxsav_companion/routes/routes.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The same start-up as main() with the portal's real catalogue (not the
/// bundled sample data), and every tab opened: the way the released app runs.
void main() {
  Map<String, dynamic> fixture(String name) =>
      jsonDecode(File('test/fixtures/portal/$name.json').readAsStringSync())
          as Map<String, dynamic>;

  http.Client portal() {
    final all = fixture('destinations');
    return MockClient((request) async {
      http.Response json(Object? body) => http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: const {'content-type': 'application/json'},
      );
      if (request.url.path == '/api/destinations') return json(all);
      final id = request.url.queryParameters['location_id'];
      return json(fixture('catalogue_$id'));
    });
  }

  testWidgets('the app starts and every tab opens on the portal\'s catalogue', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    TsokaTripService.baseUrl = 'https://luxsav.test';
    PortalCatalogueService.clientFactory = portal;
    addTearDown(() {
      TsokaTripService.baseUrl = '';
      PortalCatalogueService.clientFactory = http.Client.new;
    });
    NearYouController.tickerEnabled = false;

    await tester.runAsync(() async {
      await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
      await Get.putAsync<ThemeController>(
        ThemeController.init,
        permanent: true,
      );
      AppReady.reset();
      await AppReady.begin();
    });
    Get.put(ShellController(), permanent: true);
    Get.put(AccountController(), permanent: true);

    expect(AppReady.state.value, AppReadiness.ready);
    expect(Catalogue.usesPortal, isTrue);
    expect(Catalogue.destinations.map((d) => d.name), contains('Zanzibar'));
    // No dummy trips for a real traveller.
    expect(Get.find<PlansController>().plans, isEmpty);

    await tester.pumpWidget(const LuxSavApp());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    navigatorKey.currentState!.pushNamed(RoutesName.home);
    await tester.pump(const Duration(seconds: 1));
    for (final tab in ShellTab.values) {
      Get.find<ShellController>().select(tab);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull, reason: '$tab');
    }
  });

  testWidgets('with no connection the welcome screen still opens, and the '
      'tabs wait behind a retry', (tester) async {
    var online = false;
    SharedPreferences.setMockInitialValues({});
    TsokaTripService.baseUrl = 'https://luxsav.test';
    PortalCatalogueService.clientFactory = () => online
        ? portal()
        : MockClient((_) async => http.Response('Not found', 404));
    addTearDown(() {
      TsokaTripService.baseUrl = '';
      PortalCatalogueService.clientFactory = http.Client.new;
      AppReady.reset();
    });
    NearYouController.tickerEnabled = false;
    Get.reset();

    await tester.runAsync(() async {
      await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
      await Get.putAsync<ThemeController>(
        ThemeController.init,
        permanent: true,
      );
      Get.put(ShellController(), permanent: true);
      await Get.putAsync<AccountController>(
        AccountController.init,
        permanent: true,
      );
      AppReady.reset();
      await AppReady.begin();
    });
    expect(AppReady.state.value, AppReadiness.unavailable);

    // Onboarding and sign in need nothing from the portal.
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.text(Loc.alized.plan_first_trip.toUpperCase()), findsOneWidget);
    await tester.tap(find.text(Loc.alized.sign_in.toUpperCase()));
    await tester.pumpAndSettle();
    expect(find.text('Log in or sign up'), findsOneWidget);
    Navigator.of(tester.element(find.text('Log in or sign up'))).pop();
    await tester.pumpAndSettle();

    // The tabs say so, and come back when the connection does.
    await tester.pumpWidget(const MaterialApp(home: CatalogueGate()));
    expect(find.text('TRY AGAIN'), findsOneWidget);
    expect(find.byType(BottomTabScreen), findsNothing);

    online = true;
    await tester.runAsync(AppReady.retry);
    await tester.pump(const Duration(seconds: 1));
    expect(AppReady.state.value, AppReadiness.ready);
    expect(find.byType(BottomTabScreen), findsOneWidget);
  });
}
