import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/club/luxury_club_sheet.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A store that sells the club for US$1.99 and does what the test says.
class FakeStore implements ClubStore {
  final _purchases = StreamController<List<ClubPurchase>>.broadcast();
  bool sells = true;
  int bought = 0, restored = 0, completed = 0;

  void report(ClubPurchase p) => _purchases.add([p]);

  @override
  Future<ClubProduct?> product(String id) async =>
      sells ? ClubProduct(id: id, price: 'US\$1.99') : null;
  @override
  Stream<List<ClubPurchase>> get purchases => _purchases.stream;
  @override
  Future<bool> buy(ClubProduct product) async {
    bought++;
    return true;
  }

  @override
  Future<void> restore() async => restored++;
  @override
  Future<void> complete(ClubPurchase purchase) async => completed++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final monday = DateTime(2026, 12, 14, 9);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
  });

  group('the free week', () {
    test('seven of each kind, counted apart', () async {
      final q = await PlanQuota.load();
      for (var i = 0; i < 7; i++) {
        await q.record(PlanKind.trip, monday.add(Duration(hours: i)));
      }
      expect(q.left(PlanKind.trip, monday.add(const Duration(hours: 8))), 0);
      expect(q.left(PlanKind.day, monday), 7, reason: 'day plans are apart');
    });

    test('a plan comes back seven days after it was built', () async {
      final q = await PlanQuota.load();
      for (var i = 0; i < 7; i++) {
        await q.record(PlanKind.day, monday.add(Duration(days: i % 2)));
      }
      final later = monday.add(const Duration(days: 2));
      expect(q.nextFree(PlanKind.day, later), monday.add(PlanQuota.window));
      expect(
        q.left(PlanKind.day, monday.add(const Duration(days: 7, minutes: 1))),
        4,
      );
      expect(q.left(PlanKind.day, monday.add(const Duration(days: 9))), 7);
    });
  });

  group('the club', () {
    Future<(LuxuryClubController, FakeStore)> start() async {
      final store = FakeStore();
      final c = await LuxuryClubController.start(store, clock: () => monday);
      Get.put(c);
      await Future<void>.delayed(Duration.zero);
      return (c, store);
    }

    test('free travellers stop at seven; members never do', () async {
      final (c, store) = await start();
      for (var i = 0; i < 7; i++) {
        await c.recordPlan(PlanKind.trip);
      }
      expect(c.canPlan(PlanKind.trip), isFalse);
      expect(c.canPlan(PlanKind.day), isTrue);

      store.report(
        ClubPurchase(
          status: ClubPurchaseStatus.purchased,
          productId: LuxuryClubController.productId,
          platform: 'google_play',
          verification: 'token',
          date: monday,
          needsCompleting: true,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.isMember, isTrue);
      expect(c.memberUntil, DateTime(2027, 12, 14, 9));
      expect(c.canPlan(PlanKind.trip), isTrue);
      expect(store.completed, 1, reason: 'the store is told it was delivered');

      await c.recordPlan(PlanKind.trip);
      expect(c.left(PlanKind.trip), 0, reason: "members' plans aren't counted");
    });

    test('membership is remembered on the phone', () async {
      final (_, store) = await start();
      store.report(
        ClubPurchase(
          status: ClubPurchaseStatus.purchased,
          productId: LuxuryClubController.productId,
          date: monday,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      Get.reset();
      final again = await LuxuryClubController.start(
        FakeStore(),
        clock: () => monday,
      );
      expect(again.isMember, isTrue);
    });

    test(
      'a purchase for another product, or a cancelled one, grants nothing',
      () async {
        final (c, store) = await start();
        store.report(
          const ClubPurchase(
            status: ClubPurchaseStatus.purchased,
            productId: 'something_else',
          ),
        );
        store.report(
          const ClubPurchase(
            status: ClubPurchaseStatus.canceled,
            productId: LuxuryClubController.productId,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(c.isMember, isFalse);
        expect(c.busy, isFalse);
      },
    );

    test(
      'an old App Store year has run out; a Play restore holds a week',
      () async {
        final (c, store) = await start();
        final twoYearsAgo = monday.subtract(const Duration(days: 730));
        store.report(
          ClubPurchase(
            status: ClubPurchaseStatus.restored,
            productId: LuxuryClubController.productId,
            platform: 'app_store',
            date: twoYearsAgo,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(c.isMember, isFalse);
        store.report(
          ClubPurchase(
            status: ClubPurchaseStatus.restored,
            productId: LuxuryClubController.productId,
            platform: 'google_play',
            date: twoYearsAgo,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(c.isMember, isTrue);
      },
    );

    test('nothing to buy says so, and charges nothing', () async {
      final (c, store) = await start();
      store.sells = false;
      c.product = null;
      await c.join();
      expect(c.error, 'unavailable');
      expect(store.bought, 0);
    });
  });

  group('the sheet', () {
    Future<(LuxuryClubController, FakeStore)> boot(WidgetTester tester) async {
      await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
      await Get.putAsync<ThemeController>(
        ThemeController.init,
        permanent: true,
      );
      final store = FakeStore();
      late LuxuryClubController c;
      await tester.runAsync(() async {
        c = await LuxuryClubController.start(store, clock: () => monday);
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      Get.put(c);
      return (c, store);
    }

    testWidgets('when the week is used: why, what it gives, the store price', (
      tester,
    ) async {
      final (c, store) = await boot(tester);
      await tester.runAsync(() async {
        for (var i = 0; i < 7; i++) {
          await c.recordPlan(PlanKind.trip);
        }
      });
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: const Scaffold(body: LuxuryClubPanel(kind: PlanKind.trip)),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('7 free trip plans this week'),
        findsOneWidget,
      );
      expect(find.textContaining('next free plan is ready'), findsOneWidget);
      expect(find.text('Unlimited trip plans'), findsOneWidget);
      expect(find.text('US\$1.99 a year'), findsOneWidget);
      expect(find.text('JOIN #LUXURYCLUB'), findsOneWidget);
      expect(find.text('Restore purchase'), findsOneWidget);
      expect(find.textContaining('Renews every year'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('JOIN #LUXURYCLUB'));
      await tester.pump();
      expect(store.bought, 1);
    });

    testWidgets('the allowance line counts down and hides for members', (
      tester,
    ) async {
      final (c, store) = await boot(tester);
      await tester.runAsync(() => c.recordPlan(PlanKind.day));
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: const Scaffold(body: ClubAllowance(kind: PlanKind.day)),
        ),
      );
      await tester.pump();
      expect(find.text('6 of 7 free plans left this week'), findsOneWidget);
      await tester.runAsync(() async {
        store.report(
          ClubPurchase(
            status: ClubPurchaseStatus.purchased,
            productId: LuxuryClubController.productId,
            date: monday,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      await tester.pump();
      expect(find.textContaining('free plans left'), findsNothing);
    });
  });
}
