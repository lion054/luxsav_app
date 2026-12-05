import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/auth/phone_sign_in_sheet.dart';
import 'package:luxsav_companion/services/token_store.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sent = <String, Map<String, dynamic>>{};
  var newAccount = false;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
  });

  setUp(() async {
    sent.clear();
    TokenStore.current = MemoryTokenStore();
    Get.delete<AccountController>(force: true);
    Get.put(await AccountController.init());
    TsokaTripService.baseUrl = 'https://luxsav.test';
    TsokaTripService.clientFactory = () => MockClient((r) async {
      final body = jsonDecode(r.body) as Map<String, dynamic>;
      sent[r.url.path] = body;
      if (r.url.path.endsWith('/start')) {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'data': {
                'channel': 'whatsapp',
                'to': '+276 ••• 115',
                'new_account': newAccount,
              },
            }),
          ),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'data': {
            'token': '9|xyz',
            'profile': {
              'id': 4,
              'first_name': 'Ann',
              'last_name': 'Ray',
              'email': 'ann@example.com',
              'phone': '+27646917115',
            },
          },
        }),
        200,
      );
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
        home: const Scaffold(body: PhoneSignInSheet()),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a code on WhatsApp signs them in', (tester) async {
    newAccount = false;
    await open(tester);
    await tester.enterText(find.byType(TextField), '+27 64 691 7115');
    await tap(tester, 'SEND CODE');
    expect(
      find.text('We sent a code on WhatsApp to +276 ••• 115.'),
      findsOneWidget,
    );
    // An existing account: the sixth digit signs them in, no tap needed.
    await tester.enterText(find.byType(TextField), '481516');
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pumpAndSettle();

    expect(sent['/api/account/phone/start'], {'phone': '+27646917115'});
    expect(sent['/api/account/phone/verify'], {
      'phone': '+27646917115',
      'code': '481516',
      'device_name': 'LuxSav app',
    });
    expect(Get.find<AccountController>().signedIn, isTrue);
  });

  testWidgets('a local number is sent with the country picked for it', (
    tester,
  ) async {
    newAccount = false;
    await open(tester);
    // Pick Zimbabwe from the list, then type the number as written at home.
    await tester.tap(find.byIcon(Icons.arrow_drop_down));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'zimb');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zimbabwe'));
    await tester.pumpAndSettle();
    expect(find.text('+263'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '077 123 4567');
    await tap(tester, 'SEND CODE');
    expect(sent['/api/account/phone/start'], {'phone': '+263771234567'});
  });

  testWidgets('too short a number is caught before anything is sent', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), '1234');
    await tap(tester, 'SEND CODE');
    expect(sent, isEmpty);
    expect(find.textContaining('looks too short'), findsOneWidget);
  });

  testWidgets('a new number asks for name, email and the terms first', (
    tester,
  ) async {
    newAccount = true;
    await open(tester);
    await tester.enterText(find.byType(TextField), '+263771234567');
    await tap(tester, 'SEND CODE');
    await tester.enterText(find.byType(TextField).at(0), '481516');
    await tap(tester, 'LOG IN');
    expect(find.textContaining('This number is new to LuxSav'), findsOneWidget);
    expect(sent.containsKey('/api/account/phone/verify'), isFalse);

    await tester.enterText(find.byType(TextField).at(1), 'Tari');
    await tester.enterText(find.byType(TextField).at(2), 'Moyo');
    await tester.enterText(find.byType(TextField).at(3), 'tari@example.com');
    await tester.tap(find.byType(Checkbox));
    await tap(tester, 'LOG IN');
    expect(sent['/api/account/phone/verify']!['email'], 'tari@example.com');
    expect(sent['/api/account/phone/verify']!['terms'], true);
  });
}
