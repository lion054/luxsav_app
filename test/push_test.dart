import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    TsokaTripService.baseUrl = '';
    TsokaTripService.clientFactory = http.Client.new;
  });

  test('a notification from LuxSav lands in the inbox, once', () async {
    final c = await NotificationsController.init();
    for (var i = 0; i < 2; i++) {
      await c.fromPush(
        id: 'm1',
        kind: 'trip',
        title: 'Tomorrow: Sunset cruise',
        body: 'Pick-up 16:30 at Gwango Lodge.',
      );
    }
    final mine = c.items.where((n) => n.id == 'push:m1').toList();
    expect(mine, hasLength(1));
    expect(mine.single.kind, NotificationKind.pickup);
    expect(mine.single.body, 'Pick-up 16:30 at Gwango Lodge.');
  });

  test('the phone is registered with the account, and forgotten', () async {
    final sent = <http.Request>[];
    TsokaTripService.baseUrl = 'https://luxsav.test';
    TsokaTripService.clientFactory = () => MockClient((r) async {
      sent.add(r);
      return http.Response(
        jsonEncode({
          'data': {'registered': true},
        }),
        201,
      );
    });
    await CustomerApi.registerDevice('1|abc', 'fcm-token', platform: 'ios');
    await CustomerApi.forgetDevice('1|abc', 'fcm-token');

    expect(sent.map((r) => '${r.method} ${r.url.path}'), [
      'POST /api/customer/device',
      'DELETE /api/customer/device',
    ]);
    expect(sent.first.headers['X-Customer-Token'], '1|abc');
    expect(jsonDecode(sent.first.body), {
      'token': 'fcm-token',
      'platform': 'ios',
    });
  });
}
