import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:luxsav_companion/services/app_version.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/deep_links.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/widgets/phone_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('links into the app', () {
    test('trip and listing links, on the web and in the app', () {
      final trip = DeepLinks.parse(Uri.parse('https://luxsav.com/t#H4sIAAA'));
      expect(trip, isA<TripLink>());
      expect((trip! as TripLink).code, 'https://luxsav.com/t#H4sIAAA');
      expect(
        DeepLinks.parse(Uri.parse('luxsav://trip/H4sIAAA')),
        isA<TripLink>(),
      );

      final web =
          DeepLinks.parse(Uri.parse('https://www.luxsav.com/s/5/activity-92'))!
              as ServiceLink;
      expect((web.destinationId, web.id), (5, 'activity-92'));
      final app =
          DeepLinks.parse(Uri.parse('luxsav://service/5/activity-92'))!
              as ServiceLink;
      expect(app.id, 'activity-92');
    });

    test('anything else is not ours', () {
      for (final u in [
        'https://luxsav.com/t', // no trip in it
        'https://luxsav.com/destinations',
        'https://evil.example/t#H4sIAAA',
        'https://luxsav.com/s/x/activity-92',
        'luxsav://booking?status=paid&code=ABC',
      ]) {
        expect(DeepLinks.parse(Uri.parse(u)), isNull, reason: u);
      }
    });
  });

  group('phone numbers', () {
    test('a number typed at home gets its country code', () {
      final za = PhoneInputController(country: DialCountry.byIso('ZA'));
      za.text.text = '064 691 7115';
      expect(za.international, '+27646917115');
      expect(za.looksComplete, isTrue);

      za.text.text = '00263 77 123 4567';
      expect(za.international, '+263771234567');
      za.text.text = '+44 20 7946 0000';
      expect(za.international, '+442079460000');
      za.text.text = '12';
      expect(za.looksComplete, isFalse);
    });

    test('a full number finds its country, longest code first', () {
      expect(DialCountry.ofInternational('263771234567')?.iso, 'ZW');
      expect(DialCountry.ofInternational('27646917115')?.iso, 'ZA');
      expect(DialCountry.byIso('zw')!.flag, '🇿🇼');
    });
  });

  test('a purchase id is stable and never shows the booking codes', () {
    final a = AnalyticsService.anonymousId(['ABC123XYZ', 'QQQ999']);
    expect(a, AnalyticsService.anonymousId(['QQQ999', 'ABC123XYZ']));
    expect(a, isNot(contains('ABC123')));
    expect(a, isNot(AnalyticsService.anonymousId(['ABC123XYZ'])));
  });

  test('versions compare as numbers', () {
    expect(AppVersion.isOlder('3.0.0', '3.0.1'), isTrue);
    expect(AppVersion.isOlder('3.10.0', '3.9.9'), isFalse);
    expect(AppVersion.isOlder('3.0.0+10', '3.0.0'), isFalse);
    expect(AppVersion.isOlder('2.9', '3'), isTrue);
    expect(AppVersion.isOlder('3.0.0', '0.0.0'), isFalse);
  });

  group('saved follows the account', () {
    final puts = <Map<String, dynamic>>[];
    var server = <String>['stay-16'];

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
      await Catalogue.load();
    });

    setUp(() {
      puts.clear();
      server = ['stay-16'];
      TsokaTripService.baseUrl = 'https://luxsav.test';
      TsokaTripService.clientFactory = () => MockClient((r) async {
        if (r.method == 'PUT') {
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          puts.add(body);
          final ids = [for (final i in body['ids'] as List) '$i'];
          server = body['merge'] == true
              ? [...server, ...ids.where((i) => !server.contains(i))]
              : ids;
        }
        return http.Response(
          jsonEncode({
            'data': {'ids': server},
          }),
          200,
        );
      });
    });

    tearDown(() {
      TsokaTripService.baseUrl = '';
      TsokaTripService.clientFactory = http.Client.new;
      Get.delete<SavedController>(force: true);
    });

    test('signing in merges, a heart goes up, signing out clears', () async {
      final saved = await SavedController.init();
      final item = Catalogue.services().first;
      await saved.toggle(item); // signed out: only on the phone
      expect(puts, isEmpty);

      await saved.attach('9|tok');
      expect(puts.single, {
        'ids': [item.id],
        'merge': true,
      });
      expect(server, ['stay-16', item.id]);

      await saved.toggle(item); // un-heart, signed in
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(puts.last, {
        'ids': ['stay-16'],
      });
      expect(server, ['stay-16']);

      await saved.detach();
      expect(saved.isSaved(item), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('saved_service_ids'), isNull);
    });

    test('the account answers what to delete with', () async {
      String? body;
      TsokaTripService.clientFactory = () => MockClient((r) async {
        body = r.body;
        return http.Response(
          jsonEncode({
            'data': {'deleted': true},
          }),
          200,
        );
      });
      await CustomerApi.deleteAccount('9|tok', ' ann@example.com ');
      expect(jsonDecode(body!), {
        'password': ' ann@example.com ',
        'confirm_email': 'ann@example.com',
      });
      await CustomerApi.deleteAccount('9|tok', 'hunter22');
      expect(jsonDecode(body!), {'password': 'hunter22'});
    });
  });
}
