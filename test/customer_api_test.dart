import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/token_store.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object? body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: const {'content-type': 'application/json'},
);

const _profile = {
  'id': 21,
  'first_name': 'Amanda',
  'last_name': 'Moyo',
  'email': 'amanda@example.com',
  'phone': '+263771234567',
};

/// A luxsav.com that records what it was sent and answers from [answer].
class _Server {
  final requests = <http.Request>[];
  http.Response Function(http.Request r) answer = (_) => _json({'data': {}});

  http.Client client() => MockClient((request) async {
    requests.add(request);
    return answer(request);
  });

  http.Request get last => requests.last;
  Map<String, dynamic> get body =>
      jsonDecode(last.body) as Map<String, dynamic>;
}

void main() {
  late _Server server;
  late MemoryTokenStore tokens;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = _Server();
    tokens = MemoryTokenStore();
    TokenStore.current = tokens;
    TsokaTripService.baseUrl = 'https://luxsav.test';
    TsokaTripService.clientFactory = server.client;
    Get.reset();
  });

  tearDown(() {
    TsokaTripService.baseUrl = '';
    TsokaTripService.clientFactory = http.Client.new;
    TokenStore.current = SecureTokenStore();
  });

  group('signing up and in', () {
    test(
      'sign up sends the details and the terms, and returns a session',
      () async {
        server.answer = (_) => _json({
          'data': {'token': '1|abc', 'profile': _profile},
        }, 201);
        final s = await CustomerApi.register(
          first: 'Amanda',
          last: 'Moyo',
          email: 'amanda@example.com',
          password: 'password123',
          phone: '+263771234567',
        );

        expect(
          server.last.url.toString(),
          'https://luxsav.test/api/account/register',
        );
        expect(server.last.method, 'POST');
        expect(server.body['terms'], isTrue);
        expect(server.body['first_name'], 'Amanda');
        expect(server.body['phone'], '+263771234567');
        expect(s.token, '1|abc');
        expect(s.profile.first, 'Amanda');
        expect(s.profile.email, 'amanda@example.com');
      },
    );

    test('an empty phone is not sent', () async {
      server.answer = (_) => _json({
        'data': {'token': 't', 'profile': _profile},
      });
      await CustomerApi.register(
        first: 'A',
        last: 'B',
        email: 'a@b.co',
        password: 'password123',
      );
      expect(server.body.containsKey('phone'), isFalse);
    });

    test('a wrong password says so in the portal\'s words', () async {
      server.answer = (_) => _json({
        'error': {
          'code': 'invalid_credentials',
          'message': 'That email and password do not match.',
        },
      }, 401);
      await expectLater(
        CustomerApi.login('a@b.co', 'nope'),
        throwsA(
          isA<CustomerApiException>()
              .having((e) => e.code, 'code', 'invalid_credentials')
              .having((e) => e.message, 'message', contains('do not match')),
        ),
      );
    });

    test('a refused form says which field is wrong', () async {
      server.answer = (_) => _json({
        'message': 'The password must be at least 8 characters.',
        'errors': {
          'password': ['The password must be at least 8 characters.'],
        },
      }, 422);
      try {
        await CustomerApi.register(
          first: 'A',
          last: 'B',
          email: 'a@b.co',
          password: '123',
        );
        fail('should have thrown');
      } on CustomerApiException catch (e) {
        expect(e.code, 'validation');
        expect(e.fields['password'], contains('8 characters'));
        expect(e.message, contains('8 characters'));
      }
    });

    test('no connection is its own kind of failure', () async {
      TsokaTripService.clientFactory = () =>
          MockClient((_) async => throw http.ClientException('offline'));
      try {
        await CustomerApi.login('a@b.co', 'password123');
        fail('should have thrown');
      } on CustomerApiException catch (e) {
        expect(e.isOffline, isTrue);
      }
    });

    test(
      'a portal that is down is not shown as the traveller\'s mistake',
      () async {
        server.answer = (_) => http.Response('<html>Bad gateway</html>', 502);
        try {
          await CustomerApi.login('a@b.co', 'password123');
          fail('should have thrown');
        } on CustomerApiException catch (e) {
          expect(e.code, 'unavailable');
          expect(e.message, isNot(contains('html')));
        }
      },
    );

    test('the token goes in its own header on every signed-in call', () async {
      server.answer = (_) => _json({'data': _profile});
      await CustomerApi.me('1|abc');
      expect(server.last.headers['X-Customer-Token'], '1|abc');
      expect(server.last.method, 'GET');
    });
  });

  group('bookings', () {
    Map<String, dynamic> booking(String code, String status) => {
      'code': code,
      'status': status,
      'total': 218,
      'paid': status == 'paid' ? 218 : 0,
      'currency': 'USD',
      'service': {'type': 'tour', 'id': 29, 'title': 'Sunrise run'},
      'start_date': '2026-12-10',
      'end_date': '2026-12-10',
      'guests': 2,
      'created_at': '2026-09-24T11:38:52+00:00',
    };

    test(
      'a booking is made for the portal\'s own id, with a key for retries',
      () async {
        server.answer = (_) => _json({
          'data': booking('abcdef1234567890', 'awaiting_payment'),
        }, 201);
        final b = await CustomerApi.createBooking(
          't',
          serviceType: 'tour',
          serviceId: 29,
          start: DateTime(2026, 12, 10),
          adults: 2,
          children: 1,
          notes: 'Part of a trip',
          returnUrl: 'luxsav://booking',
          idempotencyKey: 'key-1',
        );

        expect(server.last.headers['Idempotency-Key'], 'key-1');
        expect(server.body, {
          'service_type': 'tour',
          'service_id': 29,
          'start_date': '2026-12-10',
          'adults': 2,
          'children': 1,
          'notes': 'Part of a trip',
          'return_url': 'luxsav://booking',
        });
        expect(b.status, BookingStatus.awaitingPayment);
        expect(b.status.isOpen, isTrue);
        expect(b.reference, 'ABCDEF12');
        expect(b.total, 218);
        expect(b.title, 'Sunrise run');
        expect(b.startDate, DateTime(2026, 12, 10));
      },
    );

    test('statuses read plainly', () {
      expect(BookingStatus.parse('paid').isPaid, isTrue);
      expect(BookingStatus.parse('confirmed').isPaid, isTrue);
      expect(BookingStatus.parse('completed').isPaid, isTrue);
      expect(BookingStatus.parse('awaiting_payment').isPaid, isFalse);
      expect(BookingStatus.parse('cancelled').isPaid, isFalse);
      expect(BookingStatus.parse('something new'), BookingStatus.unknown);
    });

    test(
      'paying returns the invoice page to pay at, one booking or several',
      () async {
        server.answer = (_) => _json({
          'data': {
            'code': 'c1',
            'pay_url': 'https://luxsav.com/tourpay/pay/abc',
            'approval_url': 'https://luxsav.com/tourpay/pay/abc',
            'amount': 218,
            'currency': 'USD',
            'invoice_number': 'INV-0001',
          },
        });
        final one = await CustomerApi.pay('t', 'c1');
        expect(one.url, 'https://luxsav.com/tourpay/pay/abc');
        expect(one.amount, 218);
        expect(one.currency, 'USD');
        expect(server.last.url.path, '/api/customer/bookings/c1/pay');

        // Several bookings are several invoices, in the order asked for.
        server.answer = (_) => _json({
          'data': {
            'code': 'c1',
            'codes': ['c1', 'c2'],
            'pay_url': 'https://luxsav.com/tourpay/pay/one',
            'approval_url': 'https://luxsav.com/tourpay/pay/one',
            'amount': 300,
            'items': [
              {
                'code': 'c1',
                'pay_url': 'https://luxsav.com/tourpay/pay/one',
                'amount': 100,
                'currency': 'USD',
              },
              {
                'code': 'c2',
                'pay_url': 'https://luxsav.com/tourpay/pay/two',
                'amount': 200,
                'currency': 'USD',
              },
            ],
          },
        });
        final many = await CustomerApi.payAll('t', ['c1', 'c2']);
        expect(server.last.url.path, '/api/customer/bookings/pay');
        expect(server.body, {
          'codes': ['c1', 'c2'],
        });
        expect(many.map((s) => s.code), ['c1', 'c2']);
        expect(many.map((s) => s.url), [
          'https://luxsav.com/tourpay/pay/one',
          'https://luxsav.com/tourpay/pay/two',
        ]);
      },
    );

    test('an older answer with only approval_url still works', () async {
      server.answer = (_) => _json({
        'data': {
          'code': 'c1',
          'approval_url': 'https://x.test/pay',
          'amount': 5,
        },
      });
      expect((await CustomerApi.pay('t', 'c1')).url, 'https://x.test/pay');
    });

    test(
      'an answer with no page to pay at is a failure, not a blank tab',
      () async {
        server.answer = (_) => _json({
          'data': {'code': 'c1', 'amount': 5},
        });
        await expectLater(
          CustomerApi.pay('t', 'c1'),
          throwsA(
            isA<CustomerApiException>().having(
              (e) => e.code,
              'code',
              'payment_failed',
            ),
          ),
        );
      },
    );

    test(
      'checking asks the portal and reports what the gateway said',
      () async {
        server.answer = (_) => _json({
          'data': {...booking('c1', 'awaiting_payment'), 'payment': 'pending'},
        });
        final pending = await CustomerApi.check('t', 'c1');
        expect(server.last.method, 'POST');
        expect(server.last.url.path, '/api/customer/bookings/c1/check');
        expect(pending.state, PaymentState.pending);
        expect(pending.booking.status, BookingStatus.awaitingPayment);

        server.answer = (_) => _json({
          'data': {...booking('c1', 'paid'), 'payment': 'paid'},
        });
        final done = await CustomerApi.check('t', 'c1');
        expect(done.state, PaymentState.paid);
        expect(done.booking.status.isPaid, isTrue);
        expect(PaymentState.parse('surprise'), PaymentState.none);
      },
    );

    test('a part-paid booking still owes and can be paid', () {
      final b = PortalBooking.fromJson({
        ...booking('c1', 'partially_paid'),
        'total': 400,
        'paid': 100,
        'balance': 300,
      });
      expect(b.status, BookingStatus.partiallyPaid);
      expect(b.status.isPaid, isFalse);
      expect(b.status.isOpen, isTrue);
      expect(b.balance, 300);
      // An older portal with no balance: worked out.
      expect(
        PortalBooking.fromJson({
          ...booking('c1', 'awaiting_payment'),
          'total': 400,
          'paid': 100,
        }).balance,
        300,
      );
    });

    test(
      'joining the waitlist sends the day and party, and reads the entry',
      () async {
        server.answer = (_) => _json({
          'data': {
            'id': 5,
            'tour_id': 29,
            'title': 'Sunrise run',
            'date': '2026-12-10',
            'party_size': 3,
            'status': 'waiting',
            'told_at': null,
          },
        }, 201);
        final e = await CustomerApi.joinWaitlist(
          't',
          tourId: 29,
          date: DateTime(2026, 12, 10),
          party: 3,
        );
        expect(server.last.url.path, '/api/customer/waitlist');
        expect(server.body, {
          'tour_id': 29,
          'date': '2026-12-10',
          'party_size': 3,
        });
        expect((e.id, e.partySize, e.told), (5, 3, false));
        expect(e.date, DateTime(2026, 12, 10));

        server.answer = (_) => _json({
          'error': {
            'code': 'seats_available',
            'message': 'There is room on that day, so you can book it now.',
          },
        }, 409);
        await expectLater(
          CustomerApi.joinWaitlist(
            't',
            tourId: 29,
            date: DateTime(2026, 12, 10),
            party: 1,
          ),
          throwsA(
            isA<CustomerApiException>().having(
              (e) => e.code,
              'code',
              'seats_available',
            ),
          ),
        );
      },
    );

    test('no payment method set up is reported, not hidden', () async {
      server.answer = (_) => _json({
        'error': {
          'code': 'payment_unavailable',
          'message': 'Online payment is not set up for this business yet.',
        },
      }, 503);
      await expectLater(
        CustomerApi.pay('t', 'c1'),
        throwsA(
          isA<CustomerApiException>().having(
            (e) => e.code,
            'code',
            'payment_unavailable',
          ),
        ),
      );
    });

    test('lists a customer\'s bookings and cancels an unpaid one', () async {
      server.answer = (_) => _json({
        'data': [
          booking('a1b2c3d4e5', 'paid'),
          booking('f6g7h8i9j0', 'awaiting_payment'),
        ],
      });
      final list = await CustomerApi.bookings('t');
      expect(list.map((b) => b.status), [
        BookingStatus.paid,
        BookingStatus.awaitingPayment,
      ]);

      server.answer = (_) =>
          _json({'data': booking('f6g7h8i9j0', 'cancelled')});
      final cancelled = await CustomerApi.cancel('t', 'f6g7h8i9j0');
      expect(cancelled.status, BookingStatus.cancelled);
      expect(server.last.url.path, endsWith('/cancel'));
    });
  });

  group('the account on the phone', () {
    Future<AccountController> account() async {
      final c = await AccountController.init();
      Get.put(c);
      return c;
    }

    test(
      'signing in keeps the token in secure storage, not with the settings',
      () async {
        final c = await account();
        await c.startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(
              id: 1,
              first: 'Amanda',
              last: 'Moyo',
              email: 'amanda@example.com',
            ),
          ),
        );

        expect(c.signedIn, isTrue);
        expect(c.name, 'Amanda Moyo');
        expect(c.contact, 'amanda@example.com');
        expect(tokens.token, '1|abc');
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getKeys().any(
            (k) => (prefs.get(k) ?? '').toString().contains('1|abc'),
          ),
          isFalse,
        );
      },
    );

    test(
      'the next launch is still signed in, and checks with the portal',
      () async {
        var c = await account();
        await c.startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(
              id: 1,
              first: 'Amanda',
              last: 'Moyo',
              email: 'amanda@example.com',
            ),
          ),
        );
        server.answer = (_) => _json({
          'data': {..._profile, 'first_name': 'Amanda Renamed'},
        });

        Get.reset();
        c = await account();
        expect(c.signedIn, isTrue);
        expect(c.token, '1|abc');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          c.first,
          'Amanda Renamed',
          reason: 'a change made elsewhere shows up',
        );
      },
    );

    test(
      'a token the portal no longer accepts signs the traveller out',
      () async {
        var c = await account();
        await c.startSession(
          const CustomerSession(
            '1|old',
            CustomerProfile(id: 1, first: 'A', last: 'B', email: 'a@b.co'),
          ),
        );
        server.answer = (_) => _json({
          'error': {'code': 'unauthenticated', 'message': 'Please sign in.'},
        }, 401);

        Get.reset();
        c = await account();
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(c.signedIn, isFalse);
        expect(tokens.token, isNull);
      },
    );

    test('details without a token are not a session', () async {
      var c = await account();
      await c.startSession(
        const CustomerSession(
          '1|abc',
          CustomerProfile(id: 1, first: 'A', last: 'B', email: 'a@b.co'),
        ),
      );
      tokens.token = null;

      Get.reset();
      c = await account();
      expect(c.signedIn, isFalse);
    });

    test('signing out clears the token and tells the portal', () async {
      final c = await account();
      await c.startSession(
        const CustomerSession(
          '1|abc',
          CustomerProfile(id: 1, first: 'A', last: 'B', email: 'a@b.co'),
        ),
      );
      server.answer = (_) => _json({
        'data': {'signed_out': true},
      });
      await c.signOut();

      expect(c.signedIn, isFalse);
      expect(tokens.token, isNull);
      expect(server.last.url.path, '/api/account/logout');
      expect(server.last.headers['X-Customer-Token'], '1|abc');
    });

    test('a name the portal refuses is not shown as saved', () async {
      final c = await account();
      await c.startSession(
        const CustomerSession(
          '1|abc',
          CustomerProfile(
            id: 1,
            first: 'Amanda',
            last: 'Moyo',
            email: 'a@b.co',
          ),
        ),
      );
      server.answer = (_) => _json({
        'error': {'code': 'unavailable', 'message': 'no'},
      }, 502);

      await expectLater(
        c.updateName('Someone', 'Else'),
        throwsA(isA<CustomerApiException>()),
      );
      expect(c.name, 'Amanda Moyo');
    });

    test(
      'deleting needs the password, and nothing goes if it is wrong',
      () async {
        final c = await account();
        await c.startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(id: 1, first: 'A', last: 'B', email: 'a@b.co'),
          ),
        );
        server.answer = (_) => _json({
          'error': {
            'code': 'invalid_credentials',
            'message': 'Your password is not right.',
          },
        }, 422);

        await expectLater(
          c.deleteAccount(password: 'wrong'),
          throwsA(isA<CustomerApiException>()),
        );
        expect(c.signedIn, isTrue);
        expect(tokens.token, '1|abc');

        server.answer = (_) => _json({
          'data': {'deleted': true},
        });
        await c.deleteAccount(password: 'password123');
        expect(server.last.method, 'DELETE');
        expect(server.body, {'password': 'password123'});
        expect(c.signedIn, isFalse);
        expect(tokens.token, isNull);
      },
    );
  });
}
