// Manual verification against a locally-served luxsav.com + tsokaportal, like
// tsoka_trip_service_live_test.dart: signs up a real customer, books a tour,
// and cleans up after itself. Skipped when the local servers aren't up.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Is luxsav.com itself (not just something) answering on :8000? Its own
/// occasions route says so; another server on the port answers a redirect or a
/// page.
Future<bool> luxsavIsUp() async {
  try {
    final client = HttpClient();
    final request = await client
        .getUrl(Uri.parse('http://127.0.0.1:8000/api/tanova/occasions'))
        .timeout(const Duration(seconds: 2));
    request.followRedirects = false;
    final response = await request.close().timeout(const Duration(seconds: 4));
    await response.drain<void>();
    client.close();
    return response.statusCode == 200;
  } catch (_) {
    return false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test(
    'a customer signs up, books, and deletes their account',
    () async {
      SharedPreferences.setMockInitialValues({});
      TsokaTripService.baseUrl = 'http://127.0.0.1:8000';
      final email = 'live${DateTime.now().millisecondsSinceEpoch}@example.com';

      if (!await luxsavIsUp()) {
        markTestSkipped('local luxsav.com (:8000) is not running');
        return;
      }
      // A local luxsav.com may well point at the LIVE Tanova (its .env does by
      // default): this test makes real accounts and bookings, so it only runs
      // when asked, against a dev portal (LUXSAV_DEV_PORTAL=1).
      if (Platform.environment['LUXSAV_DEV_PORTAL'] != '1') {
        markTestSkipped('set LUXSAV_DEV_PORTAL=1 with luxsav on a dev portal');
        return;
      }

      final session = await CustomerApi.register(
        first: 'Live',
        last: 'Test',
        email: email,
        password: 'password123',
      );
      expect(session.profile.email, email);
      final token = session.token;

      // The same email cannot sign up twice, and a wrong password is refused.
      await expectLater(
        CustomerApi.register(
          first: 'Live',
          last: 'Test',
          email: email,
          password: 'password123',
        ),
        throwsA(
          isA<CustomerApiException>().having(
            (e) => e.code,
            'code',
            'email_taken',
          ),
        ),
      );
      await expectLater(
        CustomerApi.login(email, 'wrong-password'),
        throwsA(
          isA<CustomerApiException>().having(
            (e) => e.code,
            'code',
            'invalid_credentials',
          ),
        ),
      );
      expect(
        (await CustomerApi.login(email, 'password123')).profile.first,
        'Live',
      );

      // A booking, kept on retry, visible in the list, and cancellable while unpaid.
      Future<PortalBooking> book(String key) => CustomerApi.createBooking(
        token,
        serviceType: 'tour',
        serviceId: 29,
        start: DateTime.now().add(const Duration(days: 60)),
        adults: 2,
        returnUrl: 'luxsav://booking',
        idempotencyKey: key,
      );
      final first = await book('live-$email');
      expect(first.status, BookingStatus.awaitingPayment);
      expect(first.total, greaterThan(0));
      final retry = await book('live-$email');
      expect(retry.code, first.code, reason: 'a retry finds the same booking');

      final list = await CustomerApi.bookings(token);
      expect(list.map((b) => b.code), [first.code]);

      // No payment method is set up on a dev portal: said plainly, nothing charged.
      await expectLater(
        CustomerApi.pay(token, first.code),
        throwsA(
          isA<CustomerApiException>().having(
            (e) => e.code,
            'code',
            'payment_unavailable',
          ),
        ),
      );

      expect(
        (await CustomerApi.cancel(token, first.code)).status,
        BookingStatus.cancelled,
      );

      await CustomerApi.deleteAccount(token, 'password123');
      await expectLater(
        CustomerApi.me(token),
        throwsA(
          isA<CustomerApiException>().having(
            (e) => e.isSignedOut,
            'signed out',
            isTrue,
          ),
        ),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
