import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/tanova/concierge_chat.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Map<String, dynamic>> asked;
  late http.Response Function() answer;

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
  });

  setUp(() {
    asked = [];
    TsokaTripService.baseUrl = 'https://luxsav.test';
    TsokaTripService.clientFactory = () => MockClient((r) async {
      asked.add(jsonDecode(r.body) as Map<String, dynamic>);
      return answer();
    });
  });

  tearDown(() {
    TsokaTripService.baseUrl = '';
    TsokaTripService.clientFactory = http.Client.new;
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.getThemeData,
        home: const Scaffold(
          body: ConciergeChat(
            greeting: 'Hello from LuxSav',
            hint: 'Ask…',
            destinationId: 6,
          ),
        ),
      ),
    );
  }

  Future<void> say(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
    tester.takeException(); // sample photos have no bytes in tests
  }

  testWidgets(
    'answers from LuxSav, with the listings it named as cards and a person on offer',
    (tester) async {
      final real = Catalogue.services().first;
      answer = () => http.Response(
        jsonEncode({
          'data': {
            'text': 'You will love this one.',
            'ids': [real.id, 'activity-424242'],
            'handoff': true,
          },
        }),
        200,
      );
      await open(tester);
      await say(tester, 'What should we do tonight?');

      expect(asked.single['destination_id'], 6);
      expect(asked.single['messages'], [
        {'role': 'user', 'content': 'What should we do tonight?'},
      ]);
      expect(find.text('You will love this one.'), findsOneWidget);
      expect(find.text(real.name), findsOneWidget, reason: 'its card');
      expect(find.text('Talk to LuxSav on WhatsApp'), findsOneWidget);
    },
  );

  testWidgets('offline, it says so and tries again on a tap', (tester) async {
    answer = () => throw Exception('no signal');
    await open(tester);
    await say(tester, 'Hello?');
    expect(find.textContaining('could not reach LuxSav'), findsOneWidget);

    answer = () => http.Response(
      jsonEncode({
        'data': {'text': 'Here now.', 'ids': [], 'handoff': false},
      }),
      200,
    );
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Here now.'), findsOneWidget);
    expect(find.textContaining('could not reach LuxSav'), findsNothing);
    expect(
      (asked.last['messages'] as List).length,
      1,
      reason: 'the failed line is not sent as part of the conversation',
    );
  });
}
