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
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/add_to_plan_sheet.dart';
import 'package:luxsav_companion/modules/plan/add_to_slot_sheet.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/plan/plan_sheets.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _zipline = 'Zipline — Victoria Falls Bridge';
const _elephant = 'Elephant Encounter';

PlansController get _store => Get.find<PlansController>();

TripPlan get _friends => _store.byId('sample-vf-friends')!;

PlanItem _item(TripPlan p, String serviceId) =>
    p.allItems.firstWhere((i) => i.service.id == serviceId);

/// A button by its label, whatever the brand's casing: Tanova's are sentence
/// case ("Book now"), LuxSav's are uppercase ("BOOK NOW"). The button is the
/// last match: a chip with the same words sits above it.
Finder _btn(String label) => find.byWidgetPredicate(
  (w) => w is Text && (w.data ?? '').toLowerCase() == label.toLowerCase(),
);

/// CommonButton clicks 280 ms after the tap, so wait it out.
Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(_btn(label).last);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

/// Days start closed (all but the first), so open the rest to see their stops.
Future<void> _openDays(WidgetTester tester, int count) async {
  for (var d = 2; d <= count; d++) {
    await tester.tap(find.text('Day $d'));
    await tester.pumpAndSettle();
  }
}

/// The Add button of a day asks which part of the day, then opens the sheet.
Future<void> _addTo(WidgetTester tester, int dayIndex, String slot) async {
  await tester.tap(find.text('Add').at(dayIndex));
  await tester.pumpAndSettle();
  await tester.tap(find.text(slot).last);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await SampleData.load();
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
    Get.put(ShellController(), permanent: true);
    Get.put(AccountController(), permanent: true);
  });

  Future<void> boot(WidgetTester tester, Widget Function() home) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      Get.delete<PlansController>(force: true);
      Get.put(await PlansController.init(), permanent: true);
    });
    tester.view.physicalSize = const Size(1000, 7000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.getThemeData, home: home()),
    );
    await tester.pumpAndSettle();
    final days = find.textContaining(RegExp(r'^Day \d$'));
    final n = days.evaluate().length;
    if (n > 1) await _openDays(tester, n);
  }

  group('the plan editor', () {
    testWidgets('shows every day with several things on it, split by group', (
      tester,
    ) async {
      await boot(tester, () => PlanEditorScreen(plan: _friends));

      for (var d = 1; d <= 4; d++) {
        expect(find.text('Day $d'), findsOneWidget);
      }
      // Day 2 morning: two activities side by side, each with its own group.
      expect(find.text(_zipline), findsOneWidget);
      expect(
        find.text('Tour of Victoria Falls — Walking Tour'),
        findsOneWidget,
      );
      expect(find.textContaining('Sam, Tariro'), findsOneWidget);
      expect(find.textContaining('3 going'), findsWidgets);
      // The plan is within budget, so no problems are raised.
      expect(find.text('Needs attention'), findsNothing);
      expect(find.text('US\$ 4,261'), findsWidgets);
    });

    testWidgets('adds a second thing to a chosen day', (tester) async {
      await boot(tester, () => PlanEditorScreen(plan: _friends));
      expect(_friends.days[3].items, hasLength(1));

      // Day 4 has only the morning canopy tour. Add to its afternoon.
      await _addTo(tester, 3, 'Afternoon');
      expect(find.text('Add to Day 4 · Afternoon'), findsOneWidget);

      await tester.enterText(find.byType(TextField), _elephant);
      await tester.pumpAndSettle();
      // (The search box also contains this text, so look inside the rows.)
      final row = find.descendant(
        of: find.byType(PlanServiceTile),
        matching: find.text(_elephant),
      );
      expect(row, findsOneWidget);
      // It tells us up front that it fits.
      expect(find.text('Fits afternoon'), findsOneWidget);
      await _tap(tester, row);

      await _tapButton(tester, 'Add 1');
      // Now on Day 2 and Day 4, and Day 4 has two things: the trip is still 4 days.
      expect(find.text(_elephant), findsNWidgets(2));
      expect(_friends.days[3].items, hasLength(2));
      expect(_friends.dayCount, 4);
      expect(_friends.days[3].items.last.slot, DaySlot.afternoon);
      expect(_friends.days[3].items.last.who, isNull);
    });

    testWidgets('warns about a clash before it is added', (tester) async {
      await boot(tester, () => PlanEditorScreen(plan: _friends));
      // Day 2 morning already has the zipline and the walking tour.
      await _addTo(tester, 1, 'Morning');
      await tester.enterText(find.byType(TextField), 'Canopy');
      await tester.pumpAndSettle();
      expect(find.textContaining('Clashes with'), findsWidgets);
      expect(find.text('Fits morning'), findsNothing);
    });

    testWidgets('changes who is going on an activity', (tester) async {
      await boot(tester, () => PlanEditorScreen(plan: _friends));
      expect(_item(_friends, 'activity-7').who, {'t_sam', 't_tariro'});

      await _tap(tester, find.text(_zipline));
      await _tap(tester, find.text('Who’s going?'));
      // Tariro sits this one out.
      await _tap(
        tester,
        find.descendant(
          of: find.byType(WhoIsGoingSheet),
          matching: find.text('Tariro'),
        ),
      );
      await _tapButton(tester, 'Apply');

      expect(_item(_friends, 'activity-7').who, {'t_sam'});
      // And it reprices: one zipline ticket less.
      expect(find.text('US\$ 4,173'), findsWidgets);
    });

    testWidgets('a child on a 12+ activity blocks booking, with the reason', (
      tester,
    ) async {
      await boot(tester, () => PlanEditorScreen(plan: _friends));
      expect(_btn('Book now'), findsOneWidget);

      // Add a child to the party.
      await _tap(tester, find.text('5 adults'));
      await _tap(tester, find.text('Add child'));
      await _tapButton(tester, 'Done');
      expect(find.text('5 adults · 1 child'), findsWidgets);

      // Put them on the zipline (12+).
      await _tap(tester, find.text(_zipline));
      await _tap(tester, find.text('Who’s going?'));
      await _tap(
        tester,
        find.descendant(
          of: find.byType(WhoIsGoingSheet),
          matching: find.text('#6'),
        ),
      );
      expect(find.textContaining('(12+)'), findsWidgets);
      await _tapButton(tester, 'Apply');

      expect(find.textContaining('under the minimum age (12+)'), findsWidgets);
      expect(find.text('1 thing to fix'), findsWidgets);
      expect(find.text('Needs attention'), findsOneWidget);
    });

    testWidgets('undo puts back what was removed', (tester) async {
      await boot(tester, () => PlanEditorScreen(plan: _friends));
      await _tap(tester, find.text('Canopy Tour — Zambezi Rainforest'));
      await _tap(tester, find.text('Remove'));
      expect(_friends.days[3].items, isEmpty);
      expect(
        find.text('Removed Canopy Tour — Zambezi Rainforest'),
        findsOneWidget,
      );

      await _tap(tester, find.text('Undo'));
      expect(_friends.days[3].items, hasLength(1));
    });

    testWidgets('a finished trip is read-only', (tester) async {
      await boot(
        tester,
        () => PlanEditorScreen(plan: _store.byId('sample-capetown-finished')!),
      );
      expect(
        find.text('This trip has finished, so it can’t be edited.'),
        findsOneWidget,
      );
      expect(find.text('Add'), findsNothing);
      // Rating returns once it is saved on the portal (Features.reviews).
      expect(_btn('Rate this trip'), findsNothing);
    });
  });

  group('Add to trip', () {
    Widget opener(ServiceItem s, {DateTime? date}) => Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => AddToPlanSheet.show(context, s, newPlanDate: date),
            child: const Text('open'),
          ),
        ),
      ),
    );

    testWidgets('puts an activity on a chosen day and time', (tester) async {
      await boot(tester, () => opener(Catalogue.service('activity-3')!));
      await _tap(tester, find.text('open'));

      expect(find.text('Add to trip'), findsOneWidget);
      // One trip to Victoria Falls, so it is pre-selected and named.
      expect(
        find.textContaining('Victoria Falls with friends'),
        findsOneWidget,
      );
      await _tap(tester, find.textContaining('Day 4 ·'));
      await _tap(tester, find.text('Afternoon'));
      await _tapButton(tester, 'Add to Day 4');

      final added = _friends.days[3].items.where(
        (i) => i.service.id == 'activity-3',
      );
      expect(added, hasLength(1));
      expect(added.single.slot, DaySlot.afternoon);
      expect(find.text('Added to Day 4'), findsOneWidget);
    });

    testWidgets('can leave it for later', (tester) async {
      await boot(tester, () => opener(Catalogue.service('activity-8')!));
      await _tap(tester, find.text('open'));
      await _tap(tester, find.text('Decide later'));
      await _tapButton(tester, 'Decide later');

      expect(
        _friends.unscheduled.map((i) => i.service.id),
        contains('activity-8'),
      );
      // Nothing was added to a day.
      expect(
        _friends.days
            .expand((d) => d.items)
            .where((i) => i.service.id == 'activity-8'),
        hasLength(1),
        reason: 'only the sample sundowner on Day 1',
      );
    });

    testWidgets('a stay becomes the stay for every night', (tester) async {
      await boot(tester, () => opener(Catalogue.service('stay-3')!));
      await _tap(tester, find.text('open'));
      await _tapButton(tester, 'Use as your stay');

      expect(_friends.stays.single.service.id, 'stay-3');
      expect(_friends.stays.single.nights, 3);
    });

    testWidgets('keeps a child off what is too much for them', (tester) async {
      await boot(tester, () => opener(Catalogue.service('activity-7')!));
      // Add a 9-year-old to the trip first.
      final kid = Traveller(
        id: 't_kid',
        name: 'Kid',
        kind: TravellerKind.child,
        age: 9,
      );
      await tester.runAsync(
        () => _store.save(PlanOps.setParty(_friends, _friends.party.add(kid))),
      );
      await _tap(tester, find.text('open'));
      await _tapButton(tester, 'Add to Day 1');
      // The new one is on Day 1; the sample's own zipline is on Day 2.
      final zip = _friends.days[0].items.singleWhere(
        (i) => i.service.id == 'activity-7',
      );
      expect(zip.who, isNot(contains('t_kid')), reason: 'under 12');
      expect(zip.who, hasLength(5));
    });

    testWidgets('says so when there is no trip there', (tester) async {
      // Cape Town only has a finished trip.
      await boot(tester, () => opener(Catalogue.service('activity-54')!));
      await _tap(tester, find.text('open'));
      expect(
        find.text('You don’t have a trip to Capetown yet.'),
        findsOneWidget,
      );
      expect(_btn('Plan with Tanova'), findsOneWidget);
    });

    testWidgets('a day trip can start a one-day plan when there is no trip', (
      tester,
    ) async {
      final date = DateTime.now().add(const Duration(days: 20));
      await boot(
        tester,
        () => opener(Catalogue.service('day_trip-52')!, date: date),
      );
      await _tap(tester, find.text('open'));
      await _tapButton(tester, 'Start a plan for this day');

      final made = _store.plans.where(
        (p) => p.destination.name == 'Capetown' && !p.id.startsWith('sample-'),
      );
      expect(made, hasLength(1));
      expect(made.single.dayCount, 1);
      expect(made.single.days.single.items.single.service.id, 'day_trip-52');
      expect(made.single.startDate, DateTime(date.year, date.month, date.day));
      // And the editor opens on it.
      expect(find.byType(PlanEditorScreen), findsOneWidget);
    });
  });

  group('a plan open in the editor picks up changes made elsewhere', () {
    testWidgets('and the next edit does not undo them', (tester) async {
      await boot(tester, () => PlanEditorScreen(plan: _friends));
      // Something is added from an activity page while the editor is open.
      await tester.runAsync(
        () => _store.save(
          _friends.copyWith(
            unscheduled: [
              ..._friends.unscheduled,
              PlanItem.of(Catalogue.service('activity-8')!),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unscheduled ideas'), findsOneWidget);

      // Now an edit in the editor: the tray item must still be there.
      await _addTo(tester, 3, 'Evening');
      await tester.enterText(find.byType(TextField), 'Sundowner');
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.descendant(
          of: find.byType(AddToSlotSheet),
          matching: find.text('Sundowner Cruise — Upper Zambezi'),
        ),
      );
      await _tapButton(tester, 'Add 1');
      expect(
        _friends.unscheduled.map((i) => i.service.id),
        contains('activity-8'),
      );
      expect(_friends.days[3].items, hasLength(2));
    });
  });

  group('booking and Wallet', () {
    testWidgets('booking a plan makes it a booked trip with a reference', (
      tester,
    ) async {
      await boot(tester, () => PlanEditorScreen(plan: _friends));
      expect(_friends.status, PlanStatus.draft);
      expect(_friends.bookingRef, isNull);
      // Booking needs an account; this traveller is signed in.
      await tester.runAsync(
        () => Get.find<AccountController>().completeSignIn(
          via: SignInMethod.google,
          contact: 'amanda@luxsav.com',
          name: 'Amanda Moyo',
        ),
      );

      await _tapButton(tester, 'Book now');
      // The breakdown is itemised by day, and each traveller sees their share.
      expect(find.textContaining('Day 2 · $_zipline'), findsOneWidget);
      expect(find.text('Who pays what'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'Amanda Moyo');
      await tester.enterText(find.byType(TextField).at(1), 'amanda@luxsav.com');
      await tester.pump();
      await _tapButton(tester, 'Confirm booking');

      expect(find.text('Booking confirmed'), findsOneWidget);
      expect(_friends.status, PlanStatus.booked);
      expect(_friends.bookingRef, startsWith('TSK-'));
    });

    testWidgets('a booked trip gets a voucher per activity and stay', (
      tester,
    ) async {
      await boot(tester, () => const WalletScreen());
      final zanzibar = _store.byId('sample-zanzibar-family')!;
      final vouchers = Voucher.of(zanzibar);
      // 10 activities over the week, plus the villa.
      expect(vouchers, hasLength(zanzibar.itemCount + 1));
      expect(vouchers.first.reference, 'TSK-2026-074887/D1-1');
      expect(
        vouchers.map((v) => v.reference).toSet(),
        hasLength(vouchers.length),
      );
      // The one David does alone says so.
      final fishing = vouchers.firstWhere((v) => v.service.id == 'day_trip-88');
      expect(fishing.who, 'David');
      expect(vouchers.last.reference, endsWith('/STAY-1'));

      // Only booked, upcoming trips are in Wallet: each has a pill, and the
      // one showing has its banner too.
      expect(find.text('Zanzibar family holiday'), findsWidgets);
      expect(find.text('Dubai for two'), findsOneWidget);
      expect(
        find.text('Victoria Falls with friends'),
        findsNothing,
        reason: 'a draft',
      );
      expect(
        find.text('Cape Town long weekend'),
        findsNothing,
        reason: 'finished',
      );
    });

    testWidgets('booking puts the new trip in Wallet', (tester) async {
      await boot(tester, () => const WalletScreen());
      expect(find.text('Victoria Falls with friends'), findsNothing);
      await tester.runAsync(
        () => _store.save(
          _friends.copyWith(
            status: PlanStatus.booked,
            bookingRef: 'TSK-2026-000001',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Victoria Falls with friends'), findsWidgets);
      expect(find.textContaining('TSK-2026-000001/D2-1'), findsOneWidget);
    });
  });
}
