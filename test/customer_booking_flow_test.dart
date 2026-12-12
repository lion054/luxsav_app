import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/logic/controllers/live_wallet_controller.dart';
import 'package:luxsav_companion/services/payment_page.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/auth/customer_auth_sheet.dart';
import 'package:luxsav_companion/modules/booking/booking_confirmation_screen.dart';
import 'package:luxsav_companion/modules/booking/booking_screen.dart';
import 'package:luxsav_companion/modules/booking/my_bookings_screen.dart';
import 'package:luxsav_companion/modules/booking/payment_wait_sheet.dart';
import 'package:luxsav_companion/modules/booking/portal_checkout.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/token_store.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/portal/$name.json').readAsStringSync())
        as Map<String, dynamic>;

http.Response _json(Object? body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: const {'content-type': 'application/json'},
);

class _Launcher extends UrlLauncherPlatform with MockPlatformInterfaceMixin {
  final opened = <String>[];
  final modes = <PreferredLaunchMode>[];
  var closed = 0;

  @override
  Future<void> closeWebView() async => closed++;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    modes.add(options.mode);
    return true;
  }
}

/// luxsav.com with the portal behind it: accounts and bookings, and the
/// business's payment pages, which the traveller "pays" by setting [paid] (all
/// of them) or adding a code to [paidCodes] (one at a time, as a trip's
/// invoices are).
class _Portal {
  final requests = <http.Request>[];
  final bookings = <String, Map<String, dynamic>>{};
  final reviews = <String, Map<String, dynamic>>{};
  bool paid = false;
  final paidCodes = <String>{};
  bool paymentOff = false;

  /// The nth booking made (1-based) is refused as sold out.
  int? soldOutAt;
  var _n = 0;

  bool _isPaid(String code) => paid || paidCodes.contains(code);

  static const profile = {
    'id': 21,
    'first_name': 'Amanda',
    'last_name': 'Moyo',
    'email': 'amanda@example.com',
    'phone': '',
  };

  Map<String, dynamic> _view(Map<String, dynamic> b) => {
    ...b,
    'status': _isPaid('${b['code']}') && b['status'] == 'awaiting_payment'
        ? 'paid'
        : b['status'],
    'paid': _isPaid('${b['code']}') ? b['total'] : 0,
    'balance': _isPaid('${b['code']}') ? 0 : b['total'],
    'can_review': b['can_review'] ?? false,
    // The portal gives a paid booking its voucher.
    'voucher': _isPaid('${b['code']}')
        ? {
            'code': b['code'],
            'start_time': '16:30',
            'pickup': 'Gwango Elephant Lodge',
            'checked_in_at': null,
          }
        : null,
  };

  http.Client client() => MockClient((request) async {
    requests.add(request);
    final path = request.url.path;
    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;

    if (path == '/api/account/register' || path == '/api/account/login') {
      if (path.endsWith('login') && body['password'] != 'password123') {
        return _json({
          'error': {
            'code': 'invalid_credentials',
            'message': 'That email and password do not match.',
          },
        }, 401);
      }
      return _json({
        'data': {'token': '1|abc', 'profile': profile},
      }, 201);
    }
    if (path == '/api/account/forgot-password') {
      return _json({
        'data': {'sent': true},
      });
    }
    if (path == '/api/account/me') return _json({'data': profile});

    if (path == '/api/customer/waitlist' && request.method == 'POST') {
      return _json({
        'data': {
          'id': 5,
          'tour_id': body['tour_id'],
          'title': 'Tour',
          'date': body['date'],
          'party_size': body['party_size'],
          'status': 'waiting',
          'told_at': null,
        },
      }, 201);
    }
    if (path == '/api/customer/bookings' && request.method == 'POST') {
      if (soldOutAt == _n + 1) {
        return _json({
          'error': {
            'code': 'sold_out',
            'message': 'That day is full.',
            'seats_left': 0,
          },
        }, 409);
      }
      final code = 'code${(++_n).toString().padLeft(4, '0')}abcdef12';
      final b = {
        'code': code,
        'status': 'awaiting_payment',
        'total': 109.0 * (body['adults'] as int),
        'paid': 0,
        'currency': 'USD',
        'service': {'type': 'tour', 'id': body['service_id'], 'title': 'Tour'},
        'start_date': body['start_date'],
        'end_date': body['start_date'],
        'guests': body['adults'],
        'created_at': '2026-09-24T11:00:00+00:00',
      };
      bookings[code] = b;
      return _json({'data': b}, 201);
    }
    if (path == '/api/customer/trip/checkout') {
      // luxsav.com's trip checkout: everything on one Tanova bill.
      final items = (body['items'] as List).cast<Map<String, dynamic>>();
      final codes = <String>[];
      for (final it in items) {
        final code = 'code${(++_n).toString().padLeft(4, '0')}abcdef12';
        final stay = it['type'] == 'stay';
        bookings[code] = {
          'code': code,
          'status': 'awaiting_payment',
          'total': stay ? 180.0 * (it['nights'] as int) : 109.0,
          'paid': 0,
          'currency': 'USD',
          'service': {
            'type': stay ? 'hotel' : 'tour',
            'id': it['id'],
            'title': it['name'] ?? 'Booking',
          },
          'start_date': it['date'],
          'end_date': it['date'],
          'guests': it['guests'] ?? 1,
          'created_at': '2026-09-24T11:00:00+00:00',
        };
        codes.add(code);
      }
      return _json({
        'data': {
          'codes': codes,
          'total': 0,
          'checkout_url': 'https://luxsav.test/trip/${codes.join(',')}',
        },
      }, 201);
    }
    if (path == '/api/customer/bookings/pay' || path.endsWith('/pay')) {
      if (paymentOff) {
        return _json({
          'error': {
            'code': 'payment_unavailable',
            'message': 'Online payment is not set up for this business yet.',
          },
        }, 503);
      }
      final parts = path.split('/');
      final codes = path == '/api/customer/bookings/pay'
          ? (body['codes'] as List).cast<String>()
          : [parts[parts.length - 2]];
      Map<String, dynamic> item(String c) => {
        'code': c,
        'pay_url': 'https://pay.test/invoice/$c',
        'approval_url': 'https://pay.test/invoice/$c',
        'amount': bookings[c]?['total'] ?? 0,
        'currency': 'USD',
      };
      return _json({
        'data': codes.length == 1
            ? item(codes.first)
            : {
                ...item(codes.first),
                'codes': codes,
                'items': codes.map(item).toList(),
              },
      });
    }
    if (path.endsWith('/check')) {
      final parts = path.split('/');
      final code = parts[parts.length - 2];
      return _json({
        'data': {
          ..._view(bookings[code]!),
          'payment': _isPaid(code) ? 'paid' : 'pending',
        },
      });
    }
    if (path == '/api/customer/bookings' && request.method == 'GET') {
      return _json({
        'data': [for (final b in bookings.values) _view(b)],
      });
    }
    if (path.endsWith('/review')) {
      final parts = path.split('/');
      final code = parts[parts.length - 2];
      reviews[code] = body;
      bookings[code]!['can_review'] = false;
      return _json({
        'data': {'status': 'pending', 'stars': body['stars']},
      }, 201);
    }
    if (path.endsWith('/cancel')) {
      final parts = path.split('/');
      final code = parts[parts.length - 2];
      bookings[code]!['status'] = 'cancelled';
      return _json({'data': _view(bookings[code]!)});
    }
    final code = path.split('/').last;
    if (bookings.containsKey(code)) {
      return _json({'data': _view(bookings[code]!)});
    }
    return http.Response('nope', 404);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Portal portal;
  late _Launcher launcher;
  late MemoryTokenStore tokens;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    portal = _Portal();
    launcher = _Launcher();
    UrlLauncherPlatform.instance = launcher;
    tokens = MemoryTokenStore();
    TokenStore.current = tokens;
    TsokaTripService.baseUrl = 'https://luxsav.test';
    TsokaTripService.clientFactory = portal.client;
    PaymentWaitSheet.poll = const Duration(hours: 1);

    final all = _fixture('destinations');
    Catalogue.usePortal(
      PortalParser.parse(
        PortalSnapshot(
          destinations: {
            'countries': all['countries'],
            'destinations': (all['destinations'] as List)
                .where((d) => d['id'] == 6)
                .toList(),
          },
          catalogues: {6: _fixture('catalogue_6')},
          fetchedAt: DateTime.utc(2026, 9, 24, 12),
        ),
      ),
    );

    for (final t in [
      SavedController,
      CurrencyController,
      TravellersController,
      ShellController,
      AccountController,
      PlansController,
      NotificationsController,
    ]) {
      // Fresh controllers for every test.
      switch (t) {
        case const (SavedController):
          Get.delete<SavedController>(force: true);
          Get.put(await SavedController.init());
        case const (CurrencyController):
          Get.delete<CurrencyController>(force: true);
          Get.put(await CurrencyController.init());
        case const (TravellersController):
          Get.delete<TravellersController>(force: true);
          Get.put(await TravellersController.init());
        case const (ShellController):
          Get.delete<ShellController>(force: true);
          Get.put(ShellController());
        case const (AccountController):
          Get.delete<AccountController>(force: true);
          Get.put(await AccountController.init());
        case const (PlansController):
          Get.delete<PlansController>(force: true);
          Get.put(await PlansController.init());
        case const (NotificationsController):
          Get.delete<NotificationsController>(force: true);
          Get.put(await NotificationsController.init());
      }
    }
  });

  tearDown(() {
    TsokaTripService.baseUrl = '';
    TsokaTripService.clientFactory = http.Client.new;
    TokenStore.current = SecureTokenStore();
    PaymentWaitSheet.poll = const Duration(seconds: 5);
  });

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> boot(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.getThemeData, home: home),
    );
    await tester.pumpAndSettle();
  }

  ServiceItem tour() => Catalogue.service('activity-29')!;

  Future<void> signUpInSheet(WidgetTester tester) async {
    await tester.tap(find.text('Create account').first);
    await tester.pumpAndSettle();
    // The booking form behind the sheet has fields of its own.
    final fields = find.descendant(
      of: find.byType(CustomerAuthSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'Amanda');
    await tester.enterText(fields.at(1), 'Moyo');
    await tester.enterText(fields.at(2), 'amanda@example.com');
    await tester.enterText(fields.at(3), 'password123');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tapButton(tester, 'CREATE ACCOUNT');
  }

  group('signing in and up', () {
    testWidgets('against the portal the sheet is a real account form', (
      tester,
    ) async {
      await boot(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  AuthSheet.show(context, reason: 'Sign in to book.'),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Log in or sign up'), findsOneWidget);
      expect(find.text('Sign in to book.'), findsOneWidget);
      expect(find.text('Log in'), findsWidgets);
      expect(find.text('Create account'), findsWidgets);
      expect(find.text('Forgot your password?'), findsOneWidget);
      // Nothing pretends: no Google, Apple or code by SMS.
      expect(find.textContaining('Google'), findsNothing);
      expect(find.textContaining('Apple'), findsNothing);
      expect(find.textContaining('any code works'), findsNothing);
    });

    testWidgets(
      'a new account needs a name, an email, a password and the terms',
      (tester) async {
        await boot(
          tester,
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => AuthSheet.show(context),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Create account').first);
        await tester.pumpAndSettle();

        await tapButton(tester, 'CREATE ACCOUNT');
        expect(find.text('Enter your first and last name.'), findsOneWidget);

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'Amanda');
        await tester.enterText(fields.at(1), 'Moyo');
        await tester.enterText(fields.at(2), 'not-an-email');
        await tapButton(tester, 'CREATE ACCOUNT');
        expect(find.text('Enter a valid email.'), findsOneWidget);

        await tester.enterText(fields.at(2), 'amanda@example.com');
        await tester.enterText(fields.at(3), 'short');
        await tapButton(tester, 'CREATE ACCOUNT');
        expect(find.text('Use at least 8 characters.'), findsWidgets);

        await tester.enterText(fields.at(3), 'password123');
        await tapButton(tester, 'CREATE ACCOUNT');
        expect(
          find.text('Please agree to the terms to continue.'),
          findsOneWidget,
        );
        expect(
          portal.requests.where((r) => r.url.path.contains('register')),
          isEmpty,
          reason: 'nothing is sent until the form is right',
        );
      },
    );

    testWidgets('signing up makes the account and signs in', (tester) async {
      bool? result;
      await boot(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await AuthSheet.show(context),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await signUpInSheet(tester);

      expect(result, isTrue);
      final me = Get.find<AccountController>();
      expect(me.signedIn, isTrue);
      expect(me.name, 'Amanda Moyo');
      expect(tokens.token, '1|abc');
      final sent =
          jsonDecode(
                portal.requests
                    .firstWhere((r) => r.url.path.endsWith('register'))
                    .body,
              )
              as Map<String, dynamic>;
      expect(sent['terms'], isTrue);
      expect(sent['email'], 'amanda@example.com');
    });

    testWidgets('a wrong password is said plainly and nobody is signed in', (
      tester,
    ) async {
      await boot(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => AuthSheet.show(context),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'amanda@example.com');
      await tester.enterText(fields.at(1), 'wrong');
      await tapButton(tester, 'LOG IN');

      expect(
        find.text('That email and password do not match.'),
        findsOneWidget,
      );
      expect(Get.find<AccountController>().signedIn, isFalse);
    });

    testWidgets(
      'forgot password asks for the email, then says a link is on its way',
      (tester) async {
        await boot(
          tester,
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => AuthSheet.show(context),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Forgot your password?'));
        await tester.pumpAndSettle();
        expect(find.text('Enter your email first.'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).first,
          'amanda@example.com',
        );
        await tester.tap(find.text('Forgot your password?'));
        await tester.pumpAndSettle();
        expect(find.textContaining('we’ve sent a link'), findsOneWidget);
        expect(
          portal.requests.any(
            (r) => r.url.path == '/api/account/forgot-password',
          ),
          isTrue,
        );
      },
    );
  });

  group('booking an activity', () {
    Future<void> chooseDay(WidgetTester tester) async {
      await tester.tap(find.text('Choose a day'));
      await tester.pumpAndSettle();
      await tapButton(tester, 'CONFIRM DAY');
    }

    Future<void> fillTraveller(WidgetTester tester) async {
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, 'Amanda Moyo');
      await tester.enterText(fields.at(1), 'amanda@example.com');
      await tester.pump();
    }

    testWidgets(
      'signed out, it asks for an account first and carries on after',
      (tester) async {
        await boot(
          tester,
          BookingScreen(
            title: 'Bamba Tram',
            subtitle: 'Victoria Falls',
            item: tour(),
          ),
        );
        await chooseDay(tester);
        await fillTraveller(tester);
        await tester.ensureVisible(find.text('CONFIRM & PAY'));
        await tapButton(tester, 'CONFIRM & PAY');

        expect(
          find.text(
            'Sign in to book. Your bookings are kept with your account.',
          ),
          findsOneWidget,
        );
        await signUpInSheet(tester);

        // Signed in, the booking was made and its payment page opened.
        expect(launcher.opened, ['https://pay.test/invoice/code0001abcdef12']);
        expect(find.text('Complete your payment'), findsOneWidget);
      },
    );

    testWidgets(
      'a package is booked on the portal as its tour, priced per person',
      (tester) async {
        await Get.find<AccountController>().startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(
              id: 21,
              first: 'Amanda',
              last: 'Moyo',
              email: 'amanda@example.com',
            ),
          ),
        );
        final pkg = ServiceItem(
          id: 'package-466',
          category: ServiceCategory.package,
          subtype: 'package',
          name: 'Three days at the Falls',
          destinationId: tour().destinationId,
          price: 450,
          priceUnit: 'per person',
        );
        await boot(
          tester,
          BookingScreen(title: pkg.name, subtitle: 'Victoria Falls', item: pkg),
        );
        await chooseDay(tester);
        await tester.ensureVisible(find.text('CONFIRM & PAY'));
        await tapButton(tester, 'CONFIRM & PAY');

        final made = portal.requests.firstWhere(
          (r) => r.method == 'POST' && r.url.path == '/api/customer/bookings',
        );
        final sent = jsonDecode(made.body) as Map<String, dynamic>;
        expect(sent['service_type'], 'tour');
        expect(sent['service_id'], 466);
        expect(sent['adults'], 1);
        expect(launcher.opened.single, contains('pay.test'));
      },
    );

    testWidgets(
      'paid on the payment page, it is confirmed with the portal\'s reference',
      (tester) async {
        await Get.find<AccountController>().startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(
              id: 21,
              first: 'Amanda',
              last: 'Moyo',
              email: 'amanda@example.com',
            ),
          ),
        );
        await boot(
          tester,
          BookingScreen(
            title: 'Bamba Tram',
            subtitle: 'Victoria Falls',
            item: tour(),
          ),
        );
        await chooseDay(tester);
        await tester.ensureVisible(find.text('CONFIRM & PAY'));
        await tapButton(tester, 'CONFIRM & PAY');

        // The booking is on the portal, for this service, with a key for retries.
        final made = portal.requests.firstWhere(
          (r) => r.method == 'POST' && r.url.path == '/api/customer/bookings',
        );
        final sent = jsonDecode(made.body) as Map<String, dynamic>;
        expect(sent['service_type'], 'tour');
        expect(sent['service_id'], 29);
        expect(sent['adults'], 1); // one adult unless they say otherwise
        expect(sent['return_url'], 'luxsav://booking');
        expect(made.headers['Idempotency-Key'], isNotEmpty);
        expect(made.headers['X-Customer-Token'], '1|abc');
        expect(launcher.opened.single, contains('pay.test'));

        // Paid inside the app, on the secure sheet, never the phone's browser.
        expect(launcher.modes.single, PreferredLaunchMode.inAppBrowserView);

        // Not paid yet: it says so and stays.
        await tapButton(tester, 'I\'VE PAID');
        expect(find.textContaining('hasn\'t come through'), findsOneWidget);
        expect(find.byType(BookingConfirmationScreen), findsNothing);

        // The gateway has confirmed it: the next check finishes the booking.
        portal.paid = true;
        await tapButton(tester, 'I\'VE PAID');
        expect(find.byType(BookingConfirmationScreen), findsOneWidget);
        expect(find.text('CODE0001'), findsOneWidget);
      },
    );

    testWidgets(
      'a stay on its own is booked on Tanova and paid, never sent to e-mail',
      (tester) async {
        await Get.find<AccountController>().startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(
              id: 21,
              first: 'Amanda',
              last: 'Moyo',
              email: 'amanda@example.com',
            ),
          ),
        );
        final stay = Catalogue.service('stay-1')!;
        await boot(
          tester,
          BookingScreen(
            title: stay.name,
            subtitle: 'Victoria Falls',
            item: stay,
          ),
        );
        await tester.tap(find.text('Choose dates').first);
        await tester.pumpAndSettle();
        // The 20th of next month: always in the future.
        await tester.tap(find.text('20').at(1));
        await tester.pump();
        await tester.tap(find.text('3 nights'));
        await tester.pump();
        await tapButton(tester, 'CONFIRM DATES');
        await fillTraveller(tester);
        await tester.ensureVisible(find.text('CONFIRM & PAY'));
        await tapButton(tester, 'CONFIRM & PAY');

        final made = portal.requests.singleWhere(
          (r) => r.url.path == '/api/customer/trip/checkout',
        );
        final sent = jsonDecode(made.body) as Map<String, dynamic>;
        final item = (sent['items'] as List).single as Map<String, dynamic>;
        expect(item['type'], 'stay');
        expect(item['id'], 1);
        expect(item['nights'], 3);
        expect(made.headers['X-Customer-Token'], '1|abc');
        expect(launcher.opened.single, contains('pay.test'));
        expect(launcher.opened.single, isNot(contains('mailto')));

        // Not confirmed until the payment is in.
        expect(find.byType(BookingConfirmationScreen), findsNothing);
        portal.paid = true;
        await tapButton(tester, 'I\'VE PAID');
        expect(find.byType(BookingConfirmationScreen), findsOneWidget);
      },
    );

    testWidgets(
      'back from the payment page, it confirms without a tap; leaving it says nothing was charged',
      (tester) async {
        await Get.find<AccountController>().startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(
              id: 21,
              first: 'Amanda',
              last: 'Moyo',
              email: 'amanda@example.com',
            ),
          ),
        );
        await boot(
          tester,
          BookingScreen(
            title: 'Bamba Tram',
            subtitle: 'Victoria Falls',
            item: tour(),
          ),
        );
        await chooseDay(tester);
        await tester.ensureVisible(find.text('CONFIRM & PAY'));
        await tapButton(tester, 'CONFIRM & PAY');

        // They closed the page without paying.
        PaymentPage.handle(
          Uri.parse('luxsav://booking?status=cancelled&code=CODE0001abcdef12'),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Nothing was charged'), findsOneWidget);
        expect(launcher.closed, 1, reason: 'the payment sheet is closed');

        // They paid: the page hands them back and the portal is asked at once.
        portal.paid = true;
        PaymentPage.handle(
          Uri.parse('luxsav://booking?status=paid&code=CODE0001abcdef12'),
        );
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.byType(BookingConfirmationScreen), findsOneWidget);
      },
    );

    testWidgets('a price shown in another currency says what is charged', (
      tester,
    ) async {
      await boot(
        tester,
        BookingScreen(
          title: 'Bamba Tram',
          subtitle: 'Victoria Falls',
          item: tour(),
        ),
      );
      await chooseDay(tester);
      expect(find.textContaining('charged in US dollars'), findsNothing);

      // Euros are billed as euros (at par): no note.
      Get.find<CurrencyController>().select(CurrencyController.currencies[1]);
      await tester.pumpAndSettle();
      await boot(
        tester,
        BookingScreen(
          title: 'Bamba Tram',
          subtitle: 'Victoria Falls',
          item: tour(),
        ),
      );
      expect(find.textContaining('charged in US dollars'), findsNothing);

      // Rand are a guide: the charge is in dollars, and it says so.
      Get.find<CurrencyController>().select(
        CurrencyController.currencies.firstWhere((c) => c.code == 'ZAR'),
      );
      await tester.pumpAndSettle();
      await boot(
        tester,
        BookingScreen(
          title: 'Bamba Tram',
          subtitle: 'Victoria Falls',
          item: tour(),
        ),
      );
      expect(
        find.textContaining('charged in US dollars: US\$'),
        findsOneWidget,
      );
    });

    testWidgets('a full day offers the waitlist, and joining it is recorded', (
      tester,
    ) async {
      portal.soldOutAt = 1;
      await Get.find<AccountController>().startSession(
        const CustomerSession(
          '1|abc',
          CustomerProfile(
            id: 21,
            first: 'Amanda',
            last: 'Moyo',
            email: 'amanda@example.com',
          ),
        ),
      );
      await boot(
        tester,
        BookingScreen(
          title: 'Bamba Tram',
          subtitle: 'Victoria Falls',
          item: tour(),
        ),
      );
      await chooseDay(tester);
      await tester.ensureVisible(find.text('CONFIRM & PAY'));
      await tapButton(tester, 'CONFIRM & PAY');

      expect(find.text('That day is full'), findsOneWidget);
      expect(
        find.textContaining('tell you if a place opens up'),
        findsOneWidget,
      );
      await tester.tap(find.text('Tell me'));
      await tester.pumpAndSettle();

      final joined = portal.requests.firstWhere(
        (r) => r.url.path == '/api/customer/waitlist',
      );
      final sent = jsonDecode(joined.body) as Map<String, dynamic>;
      expect(sent['tour_id'], 29);
      expect(sent['party_size'], 1); // one adult unless they say otherwise
      expect(find.textContaining('on the list'), findsOneWidget);
      expect(launcher.opened, isEmpty);
    });

    testWidgets(
      'choosing to pay later leaves the booking to pay from My bookings',
      (tester) async {
        await Get.find<AccountController>().startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(
              id: 21,
              first: 'Amanda',
              last: 'Moyo',
              email: 'amanda@example.com',
            ),
          ),
        );
        await boot(
          tester,
          BookingScreen(
            title: 'Bamba Tram',
            subtitle: 'Victoria Falls',
            item: tour(),
          ),
        );
        await chooseDay(tester);
        await tester.ensureVisible(find.text('CONFIRM & PAY'));
        await tapButton(tester, 'CONFIRM & PAY');
        await tester.tap(find.text('Pay later'));
        await tester.pumpAndSettle();

        expect(find.byType(BookingConfirmationScreen), findsNothing);
        expect(find.textContaining('saved'), findsWidgets);
        expect(portal.bookings.values.single['status'], 'awaiting_payment');
      },
    );

    testWidgets('no payment method set up says so, and nothing is held', (
      tester,
    ) async {
      portal.paymentOff = true;
      await Get.find<AccountController>().startSession(
        const CustomerSession(
          '1|abc',
          CustomerProfile(
            id: 21,
            first: 'Amanda',
            last: 'Moyo',
            email: 'amanda@example.com',
          ),
        ),
      );
      await boot(
        tester,
        BookingScreen(
          title: 'Bamba Tram',
          subtitle: 'Victoria Falls',
          item: tour(),
        ),
      );
      await chooseDay(tester);
      await tester.ensureVisible(find.text('CONFIRM & PAY'));
      await tapButton(tester, 'CONFIRM & PAY');

      expect(
        find.text('Online payment is not set up for this business yet.'),
        findsOneWidget,
      );
      expect(launcher.opened, isEmpty);
      expect(find.byType(BookingConfirmationScreen), findsNothing);
      // The booking that was made to be paid is not left holding seats.
      expect(portal.bookings.values.single['status'], 'cancelled');
    });
  });

  group('my bookings', () {
    Map<String, dynamic> made(
      String code,
      String status, {
      String title = 'Bamba Tram',
    }) => {
      'code': code,
      'status': status,
      'total': 218.0,
      'paid': 0,
      'currency': 'USD',
      'service': {'type': 'tour', 'id': 29, 'title': title},
      'start_date': '2026-12-10',
      'end_date': '2026-12-10',
      'guests': 2,
      'created_at': '2026-09-24T11:00:00+00:00',
    };

    Future<void> signedIn() => Get.find<AccountController>().startSession(
      const CustomerSession(
        '1|abc',
        CustomerProfile(
          id: 21,
          first: 'Amanda',
          last: 'Moyo',
          email: 'amanda@example.com',
        ),
      ),
    );

    testWidgets('a trip that has happened is rated as a real review, once', (
      tester,
    ) async {
      portal.bookings['rate1111rate2222'] = {
        ...made('rate1111rate2222', 'paid'),
        'can_review': true,
      };
      await signedIn();
      await boot(tester, const MyBookingsScreen());

      await tapButton(tester, 'RATE IT');
      expect(find.text('How was your trip?'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.star_border).at(3));
      await tester.pump();
      await tester.enterText(
        find.byType(TextField).last,
        'Our guide was wonderful',
      );
      await tapButton(tester, 'SEND');

      expect(portal.reviews['rate1111rate2222'], {
        'stars': 4,
        'comment': 'Our guide was wonderful',
      });
      expect(find.textContaining('publish your review'), findsOneWidget);
      expect(find.text('RATE IT'), findsNothing, reason: 'rated once');
    });

    testWidgets('a paid booking says what cancelling would cost today', (
      tester,
    ) async {
      portal.bookings['cxl11111cxl22222'] = {
        ...made('cxl11111cxl22222', 'paid'),
        'cancellation': {
          'text': '30 days or fewer before the trip: 25% of the price.',
          'fee_percent': 25,
          'fee': 54.5,
          'refund_due': 163.5,
        },
      };
      portal.paidCodes.add('cxl11111cxl22222');
      await signedIn();
      await boot(tester, const MyBookingsScreen());
      expect(
        find.textContaining('Cancelling now costs 25% of the price'),
        findsOneWidget,
      );
      expect(find.textContaining('163.5 would come back'), findsOneWidget);
    });

    testWidgets('lists them with where each one stands', (tester) async {
      portal.bookings['aaaa1111bbbb2222'] = made('aaaa1111bbbb2222', 'paid');
      portal.paid = false;
      portal.bookings['cccc3333dddd4444'] = made(
        'cccc3333dddd4444',
        'awaiting_payment',
        title: 'Chobe day',
      );
      await signedIn();
      await boot(tester, const MyBookingsScreen());

      expect(find.text('Bamba Tram'), findsOneWidget);
      expect(find.text('Chobe day'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Awaiting payment'), findsOneWidget);
      expect(find.text('Booking reference AAAA1111'), findsOneWidget);
      // Only the unpaid one can be paid or cancelled.
      expect(find.text('PAY NOW'), findsOneWidget);
      expect(find.text('Cancel booking'), findsOneWidget);
    });

    testWidgets('says so when there is nothing yet', (tester) async {
      await signedIn();
      await boot(tester, const MyBookingsScreen());
      expect(find.text('No bookings yet'), findsOneWidget);
    });

    testWidgets('an unpaid booking can be paid from here', (tester) async {
      portal.bookings['cccc3333dddd4444'] = made(
        'cccc3333dddd4444',
        'awaiting_payment',
      );
      await signedIn();
      await boot(tester, const MyBookingsScreen());

      await tapButton(tester, 'PAY NOW');
      expect(launcher.opened, ['https://pay.test/invoice/cccc3333dddd4444']);
      expect(find.text('Complete your payment'), findsOneWidget);

      portal.paid = true;
      await tapButton(tester, 'I\'VE PAID');
      // Back on the list, now paid.
      expect(find.text('Complete your payment'), findsNothing);
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('PAY NOW'), findsNothing);
    });

    testWidgets('an unpaid booking can be cancelled after asking', (
      tester,
    ) async {
      portal.bookings['cccc3333dddd4444'] = made(
        'cccc3333dddd4444',
        'awaiting_payment',
      );
      await signedIn();
      await boot(tester, const MyBookingsScreen());

      await tester.tap(find.text('Cancel booking'));
      await tester.pumpAndSettle();
      expect(
        find.text('Cancel this booking? Nothing has been charged.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel booking').last);
      await tester.pumpAndSettle();

      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('PAY NOW'), findsNothing);
      expect(portal.bookings['cccc3333dddd4444']!['status'], 'cancelled');
    });

    testWidgets('a portal that cannot be reached is not an empty list', (
      tester,
    ) async {
      await signedIn();
      TsokaTripService.clientFactory = () =>
          MockClient((_) async => throw http.ClientException('offline'));
      await boot(tester, const MyBookingsScreen());

      expect(find.text('No bookings yet'), findsNothing);
      expect(
        find.textContaining('couldn’t load your bookings'),
        findsOneWidget,
      );
    });
  });

  group('a trip of several bookings', () {
    Future<void> signedIn() => Get.find<AccountController>().startSession(
      const CustomerSession(
        '1|abc',
        CustomerProfile(
          id: 21,
          first: 'Amanda',
          last: 'Moyo',
          email: 'amanda@example.com',
        ),
      ),
    );

    List<BookingRequest> two() => [
      for (final id in ['activity-29', 'activity-29'])
        BookingRequest(
          service: Catalogue.service(id)!,
          start: DateTime(2026, 12, 10),
          adults: 2,
        ),
    ];

    testWidgets('are paid one invoice after another, each opening in turn', (
      tester,
    ) async {
      await signedIn();
      final made = await PortalCheckout.create('1|abc', two(), 'attempt');
      final steps = await PortalCheckout.startPayment('1|abc', made);
      expect(steps.map((s) => s.code), made.map((b) => b.code));
      expect(steps.map((s) => s.url).toSet(), hasLength(2));

      List<PortalBooking>? result;
      await boot(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await PaymentWaitSheet.show(
                context,
                token: '1|abc',
                steps: steps,
                bookings: made,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Payment 1 of 2'), findsOneWidget);

      // Nothing paid: it stays on the first.
      await tapButton(tester, 'I\'VE PAID');
      expect(find.text('Payment 1 of 2'), findsOneWidget);
      expect(launcher.opened, isEmpty);

      // The first is paid: the second page opens, and it is not done yet.
      portal.paidCodes.add(made[0].code);
      await tapButton(tester, 'I\'VE PAID');
      expect(find.text('Payment 2 of 2'), findsOneWidget);
      expect(launcher.opened, [steps[1].url]);
      expect(result, isNull);

      // The second is paid: it closes with both, paid.
      portal.paidCodes.add(made[1].code);
      await tapButton(tester, 'I\'VE PAID');
      expect(find.text('Complete your payment'), findsNothing);
      expect(result!.map((b) => b.status.isPaid), [true, true]);
    });

    testWidgets('one being sold out cancels the ones already made', (
      tester,
    ) async {
      await signedIn();
      portal.soldOutAt = 2;

      await expectLater(
        PortalCheckout.create('1|abc', two(), 'attempt'),
        throwsA(
          isA<CustomerApiException>().having((e) => e.code, 'code', 'sold_out'),
        ),
      );
      expect(portal.bookings.values.single['status'], 'cancelled');
    });

    testWidgets('a dropped connection keeps them, so a retry finds them', (
      tester,
    ) async {
      await signedIn();
      await PortalCheckout.create('1|abc', two().take(1).toList(), 'attempt');
      TsokaTripService.clientFactory = () =>
          MockClient((_) async => throw http.ClientException('offline'));

      await expectLater(
        PortalCheckout.create('1|abc', two(), 'attempt'),
        throwsA(
          isA<CustomerApiException>().having(
            (e) => e.isOffline,
            'offline',
            true,
          ),
        ),
      );
      expect(portal.bookings.values.single['status'], 'awaiting_payment');
    });
  });

  group('wallet', () {
    testWidgets(
      'one ticket per paid booking, its QR the booking\'s own code, with the pick-up',
      (tester) async {
        await Get.find<AccountController>().startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(
              id: 21,
              first: 'Amanda',
              last: 'Moyo',
              email: 'amanda@example.com',
            ),
          ),
        );
        final soon = DateTime.now().add(const Duration(days: 3));
        final day =
            '${soon.year}-${soon.month.toString().padLeft(2, '0')}-${soon.day.toString().padLeft(2, '0')}';
        Map<String, dynamic> booking(String code) => {
          'code': code,
          'status': 'awaiting_payment',
          'total': 218.0,
          'paid': 0,
          'currency': 'USD',
          'service': {'type': 'tour', 'id': 29, 'title': 'Bamba Tram'},
          'start_date': day,
          'end_date': day,
          'guests': 2,
          'created_at': '2026-09-24T11:00:00+00:00',
        };
        portal.bookings['WALLETPAID1'] = booking('WALLETPAID1');
        portal.bookings['WALLETOPEN2'] = booking('WALLETOPEN2');
        portal.paidCodes.add('WALLETPAID1');

        Get.delete<LiveWalletController>(force: true);
        await boot(tester, const WalletScreen());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        final codes = tester
            .widgetList<QrImageView>(find.byType(QrImageView))
            .toList();
        expect(codes, hasLength(1), reason: 'the unpaid booking has no ticket');
        expect(find.text('WALLETPAID1'), findsOneWidget);
        expect(find.text('Pick-up: Gwango Elephant Lodge'), findsOneWidget);
        // What the operator app scans: the bare code, nothing made up around it.
        expect(find.textContaining('/D1-'), findsNothing);
      },
    );
  });

  group('what the portal cannot book', () {
    testWidgets(
      'a trip of meals only says nothing is paid ahead, with no e-mail hand-off and no fake confirmation',
      (tester) async {
        final vf = Catalogue.destinations.firstWhere(
          (d) => d.name == 'Victoria Falls',
        );
        final meal = Catalogue.restaurantsFor(vf.id).first.asStop;
        final plan = TripPlan(
          id: 'plan-x',
          title: 'Dinner',
          destination: vf,
          startDate: DateTime(2026, 12, 1),
          party: Party.adults(2),
          days: [
            PlanDay(items: [PlanItem.of(meal)]),
          ],
        );
        await Get.find<AccountController>().startSession(
          const CustomerSession(
            '1|abc',
            CustomerProfile(
              id: 21,
              first: 'Amanda',
              last: 'Moyo',
              email: 'amanda@example.com',
            ),
          ),
        );
        await boot(
          tester,
          BookingScreen(
            title: 'Dinner',
            subtitle: 'Victoria Falls',
            plan: plan,
          ),
        );
        final fields = find.byType(TextField);
        await tester.enterText(fields.first, 'Amanda Moyo');
        await tester.enterText(fields.at(1), 'amanda@example.com');
        await tester.pump();
        await tester.ensureVisible(find.text('CONFIRM & PAY'));
        await tapButton(tester, 'CONFIRM & PAY');

        expect(find.text('Nothing to pay ahead'), findsOneWidget);
        expect(find.text('EMAIL LUXSAV'), findsNothing);
        expect(
          portal.requests.where(
            (r) => r.url.path.startsWith('/api/customer/bookings'),
          ),
          isEmpty,
        );
        expect(
          Get.find<PlansController>().plans.where((p) => p.id == 'plan-x'),
          isEmpty,
        );
      },
    );
  });
}
