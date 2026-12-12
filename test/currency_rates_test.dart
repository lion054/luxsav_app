import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Uri> asked;

  setUp(() {
    SharedPreferences.setMockInitialValues({'currency': 'ZAR'});
    asked = [];
    TsokaTripService.baseUrl = 'https://luxsav.test';
  });

  tearDown(() {
    TsokaTripService.baseUrl = '';
    TsokaTripService.clientFactory = http.Client.new;
  });

  test('prices use LuxSav\'s own rates from Tanova once fetched', () async {
    TsokaTripService.clientFactory = () => MockClient((r) async {
      asked.add(r.url);
      return http.Response(
        jsonEncode({
          'data': {
            'base': 'USD',
            'rates': {'ZAR': 20.0, 'EUR': 0.9},
          },
        }),
        200,
      );
    });
    final c = await CurrencyController.init();
    c.select(CurrencyController.currencies.firstWhere((x) => x.code == 'ZAR'));
    await c.refreshRates();

    expect(asked.last.path, '/api/customer/rates');
    expect(asked.last.query, contains('ZAR'));
    expect(c.liveRates, isTrue);
    expect(
      c.convert(100),
      2000,
      reason: 'LuxSav\'s rate, not the built-in one',
    );
  });

  test(
    'offline, the last rates are kept; never any, the built-in ones',
    () async {
      TsokaTripService.clientFactory = () =>
          MockClient((r) async => throw Exception('no signal'));
      final c = await CurrencyController.init();
      c.select(
        CurrencyController.currencies.firstWhere((x) => x.code == 'ZAR'),
      );
      await c.refreshRates();
      expect(c.liveRates, isFalse);
      expect(
        c.convert(100),
        1854,
        reason: 'the built-in rate, with the 3% markup',
      );
    },
  );
}
