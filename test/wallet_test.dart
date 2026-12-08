import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/logic/controllers/wallet_controller.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/services/nearby_places_service.dart';
import 'package:luxsav_companion/services/voucher_pdf.dart';
import 'package:luxsav_companion/services/wallet_pass_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder _btn(String label) => find.byWidgetPredicate(
  (w) => w is Text && (w.data ?? '').toLowerCase() == label.toLowerCase(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await SampleData.load();
  });

  TripPlan booked() => Get.find<PlansController>().plans.firstWhere(
    (p) => p.status == PlanStatus.booked && !p.isFinished,
  );

  Future<void> boot() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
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
    await Get.putAsync<PlansController>(PlansController.init, permanent: true);
    Get.put(ShellController(), permanent: true);
    Get.put(AccountController(), permanent: true);
  }

  group('the passes', () {
    setUp(boot);

    test('a ticket shares as a one-page PDF', () async {
      final v = Voucher.of(booked()).first;
      final bytes = await VoucherPdf.build(v);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });

    test('a Google Wallet object carries the code and what it is for', () {
      final plan = booked();
      final v = Voucher.of(plan).first;
      final g = WalletPassBuilder.google(v, plan, issuerId: '3388000');
      expect(g['id'], startsWith('3388000.'));
      expect(g['id'], isNot(contains('/')), reason: 'ids allow no slashes');
      expect(g['classId'], '3388000.luxsav_voucher');
      expect(g['barcode'], containsPair('type', 'QR_CODE'));
      expect(g['barcode'], containsPair('value', v.reference));
      expect(
        (g['header'] as Map)['defaultValue'],
        containsPair('value', v.service.name),
      );
      // It has to survive being sent as JSON.
      expect(() => jsonEncode(g), returnsNormally);
    });

    test('an Apple pass is an event ticket with a QR code', () {
      final plan = booked();
      final v = Voucher.of(plan).first;
      final a = WalletPassBuilder.apple(v, plan);
      expect(a['formatVersion'], 1);
      expect(a['serialNumber'], v.reference);
      expect(a['eventTicket'], isA<Map>());
      final code = (a['barcodes'] as List).single as Map;
      expect(code['format'], 'PKBarcodeFormatQR');
      expect(code['message'], v.reference);
      expect(
        a['relevantDate'],
        isNotNull,
        reason: 'the pass surfaces at the time',
      );
      expect(() => jsonEncode(a), returnsNormally);
    });

    test('adding remembers, and the controller knows', () async {
      final plan = booked();
      final c = WalletController();
      await c.load();
      final v = Voucher.of(plan).first;
      expect(c.isAdded(v.reference, WalletTarget.google), isFalse);
      final r = await c.add(v, plan, WalletTarget.google);
      expect(r, WalletResult.preview);
      expect(c.isAdded(v.reference, WalletTarget.google), isTrue);
      expect(c.isAdded(v.reference, WalletTarget.apple), isFalse);
      // It is still there after a restart.
      final again = WalletController();
      await again.load();
      expect(again.isAdded(v.reference, WalletTarget.google), isTrue);
    });

    test('adding a whole trip adds every ticket', () async {
      final plan = booked();
      final c = WalletController();
      await c.load();
      await c.addAll(plan, WalletTarget.apple);
      expect(c.allAdded(plan, WalletTarget.apple), isTrue);
    });
  });

  /// Runs [body] as if on [platform], and always puts the platform back.
  Future<void> onPlatform(
    TargetPlatform platform,
    Future<void> Function() body,
  ) async {
    debugDefaultTargetPlatformOverride = platform;
    try {
      await body();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  group('the Wallet page', () {
    setUp(() async {
      // These tests look at the buttons a signing service would bring.
      WalletPassService.current = PreviewWalletPassService(live: true);
      await boot();
    });
    tearDown(() => WalletPassService.current = PreviewWalletPassService());

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 4200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: const WalletScreen(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('no "Add to Wallet" while passes cannot really be added', (
      tester,
    ) async {
      WalletPassService.current = PreviewWalletPassService();
      await onPlatform(TargetPlatform.android, () async {
        await tester.runAsync(boot);
        await open(tester);
        expect(_btn('Add to Google Wallet'), findsNothing);
        expect(_btn('Add to Apple Wallet'), findsNothing);
      });
    });

    testWidgets(
      'shows tickets with a code and the wallet button for this phone',
      (tester) async {
        await onPlatform(TargetPlatform.android, () async {
          await tester.runAsync(boot);
          await open(tester);

          expect(find.text('Wallet'), findsOneWidget);
          expect(find.text(booked().title), findsWidgets);
          expect(find.text('Booking reference'.toUpperCase()), findsWidgets);
          expect(_btn('Add to Google Wallet'), findsWidgets);
          expect(
            _btn('Add to Apple Wallet'),
            findsNothing,
            reason: 'an Android phone has no Apple Wallet',
          );
        });
      },
    );

    testWidgets('an iPhone gets Apple Wallet', (tester) async {
      await onPlatform(TargetPlatform.iOS, () async {
        await tester.runAsync(boot);
        await open(tester);
        expect(_btn('Add to Apple Wallet'), findsWidgets);
        expect(_btn('Add to Google Wallet'), findsNothing);
      });
    });

    testWidgets('adding a ticket turns its button into "In Google Wallet"', (
      tester,
    ) async {
      await onPlatform(TargetPlatform.android, () async {
        await tester.runAsync(boot);
        await open(tester);

        final first = _btn('Add to Google Wallet').evaluate().length;
        await tester.tap(_btn('Add to Google Wallet').first);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
        expect(_btn('In Google Wallet'), findsWidgets);
        expect(_btn('Add to Google Wallet').evaluate().length, lessThan(first));
        expect(
          find.textContaining('Preview'),
          findsOneWidget,
          reason: 'it says the pass is not real yet',
        );
      });
    });

    testWidgets('the code opens at full size', (tester) async {
      await onPlatform(TargetPlatform.android, () async {
        await tester.runAsync(boot);
        await open(tester);
        await tester.tap(find.text('Show').first);
        await tester.pumpAndSettle();
        expect(
          find.text('Show this code at the gate or the lodge.'),
          findsOneWidget,
        );
      });
    });

    testWidgets('with nothing booked it says so and offers a way in', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await boot();
        for (final p in [...Get.find<PlansController>().plans]) {
          await Get.find<PlansController>().save(
            p.copyWith(status: PlanStatus.draft),
          );
        }
      });
      await open(tester);
      expect(find.text(Loc.alized.no_vouchers_title), findsOneWidget);
    });
  });

  group('nearby restaurants', () {
    const harare = GeoPoint(-17.8252, 31.0335);

    test('reads Overpass: nearest first, unnamed and duplicates dropped', () {
      final json =
          jsonDecode(
                File('test/fixtures/overpass_harare.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final places = OverpassNearbyPlacesService.parse(json, harare);
      final names = places.map((p) => p.name).toList();
      expect(names.where((n) => n == 'Victoria Grill'), hasLength(1));
      expect(names, isNot(contains(null)));
      expect(places, hasLength(4), reason: 'the unnamed one is dropped');
      for (var i = 1; i < places.length; i++) {
        expect(
          places[i].distanceKm,
          greaterThanOrEqualTo(places[i - 1].distanceKm),
        );
      }
      final grill = places.firstWhere((p) => p.name == 'Victoria Grill');
      expect(grill.cuisine, 'Steak house');
      expect(
        places.firstWhere((p) => p.name == 'Bean There').kind,
        PlaceKind.cafe,
      );
      // A way has no lat and lon of its own: its centre is used.
      expect(places.any((p) => p.name == 'Garden Bistro'), isTrue);
    });

    test('distances read as metres and kilometres', () {
      const near = NearbyPlace(
        id: 'a',
        name: 'A',
        kind: PlaceKind.restaurant,
        location: harare,
        distanceKm: 0.456,
      );
      const far = NearbyPlace(
        id: 'b',
        name: 'B',
        kind: PlaceKind.restaurant,
        location: harare,
        distanceKm: 1.23,
      );
      expect(near.distanceLabel, '460 m');
      expect(far.distanceLabel, '1.2 km');
    });

    test(
      'remembers an answer, and falls back to it when the network fails',
      () async {
        final inner = FakeNearbyPlacesServiceForCache();
        var now = DateTime(2026, 9, 21, 12);
        final cached = CachedNearbyPlacesService(inner, clock: () => now);
        await cached.food(harare);
        await cached.food(harare);
        expect(inner.calls, 1, reason: 'the second is from memory');
        now = now.add(const Duration(hours: 2));
        inner.fail = true;
        expect(
          await cached.food(harare),
          isNotEmpty,
          reason: 'stale beats nothing',
        );
      },
    );
  });
}

class FakeNearbyPlacesServiceForCache implements NearbyPlacesService {
  int calls = 0;
  bool fail = false;

  @override
  Future<List<NearbyPlace>> food(GeoPoint around) async {
    calls++;
    if (fail) throw Exception('offline');
    return const [
      NearbyPlace(
        id: 'x',
        name: 'X',
        kind: PlaceKind.restaurant,
        location: GeoPoint(-17.8, 31.0),
        distanceKm: 0.3,
      ),
    ];
  }
}
