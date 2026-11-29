import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/config/app_config.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/add_to_slot_sheet.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/plan/plan_export.dart';
import 'package:luxsav_companion/modules/tanova/tanova_chat_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/modules/tanova/tanova_intents.dart';
import 'package:luxsav_companion/modules/tanova/tanova_results_screen.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/services/plan_validator.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

TripPlan _friends() => TripPlan.fromJson(
  SampleData.planJson.firstWhere((j) => j['id'] == 'sample-vf-friends'),
  known: SampleData.travellers,
);

PlanItem _item(TripPlan p, String serviceId) =>
    p.allItems.firstWhere((i) => i.service.id == serviceId);

double _total(TripPlan p) => PricingService.current.quote(p).total;

Traveller _child(String id, int age) =>
    Traveller(id: id, name: id, kind: TravellerKind.child, age: age);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// A button by its label, whatever the brand's casing: Tanova's are sentence
/// case ("Book now"), LuxSav's are uppercase ("BOOK NOW"). The button is the
/// last match: a chip with the same words sits above it.
Finder _btn(String label) => find.byWidgetPredicate(
  (w) => w is Text && (w.data ?? '').toLowerCase() == label.toLowerCase(),
);

Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(_btn(label).last);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // The chat screens are tested as screens; the app hides them until live.
    Features.concierge = true;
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

  group('trimming to budget', () {
    test('drops the dearest activities until it fits', () {
      final p = _friends().copyWith(budget: 3500.0); // it is 4,261
      final trimmed = PlanOps.trimToBudget(p);
      expect(_total(trimmed), lessThanOrEqualTo(3500));
      // The dearest thing went first: the elephant encounter (US$695).
      expect(
        trimmed.allItems.any((i) => i.service.id == 'activity-9'),
        isFalse,
      );
      // The stay was left alone.
      expect(trimmed.stays.single.service.id, 'stay-1');
    });

    test('never removes something locked', () {
      final base = _friends().copyWith(budget: 3500.0);
      final elephant = _item(base, 'activity-9');
      final p = PlanOps.updateItem(
        base,
        elephant.id,
        (i) => i.copyWith(locked: true),
      );
      final trimmed = PlanOps.trimToBudget(p);
      expect(trimmed.allItems.any((i) => i.id == elephant.id), isTrue);
      expect(_total(trimmed), lessThanOrEqualTo(3500));
    });

    test('does nothing with no budget, or when within it', () {
      final p = _friends();
      expect(
        identical(PlanOps.trimToBudget(p.copyWith(budget: null)), p),
        isFalse,
      );
      expect(_total(PlanOps.trimToBudget(p.copyWith(budget: null))), 4261);
      expect(_total(PlanOps.trimToBudget(p)), 4261);
    });

    test('stops when only locked things are left', () {
      var p = _friends().copyWith(budget: 100.0);
      for (final i in p.allItems.toList()) {
        p = PlanOps.updateItem(p, i.id, (x) => x.copyWith(locked: true));
      }
      final trimmed = PlanOps.trimToBudget(p);
      expect(trimmed.itemCount, p.itemCount);
    });

    test('Tanova can also move to the cheapest stay first', () {
      final p = _friends().copyWith(budget: 3000.0);
      final trimmed = PlanOps.trimToBudget(p, cheaperStay: true);
      expect(
        trimmed.stays.single.service.price,
        Catalogue.services(
          category: ServiceCategory.stay,
          destinationId: 1,
        ).map((s) => s.price).reduce((a, b) => a < b ? a : b),
      );
      expect(_total(trimmed), lessThanOrEqualTo(3000));
    });
  });

  group('re-planning around what is locked', () {
    test('keeps locked activities exactly where they are', () {
      final base = _friends();
      final zip = _item(base, 'activity-7');
      final p = PlanOps.updateItem(
        base,
        zip.id,
        (i) => i.copyWith(locked: true),
      );
      final again = TanovaPlanner.replan(p.copyWith(style: PlanStyle.balanced));

      final kept = again.allItems.singleWhere((i) => i.id == zip.id);
      expect(PlanOps.dayOf(again, zip.id), 1);
      expect(kept.slot, zip.slot);
      expect(kept.who, {'t_sam', 't_tariro'});
      // The airport transfer isn't Tanova's to change.
      expect(again.allItems.any((i) => i.service.id == 'transport-3'), isTrue);
    });

    test(
      'changes what was not locked, and asking again gives something new',
      () {
        final p = _friends().copyWith(style: PlanStyle.balanced);
        final a = TanovaPlanner.replan(p, variation: 1);
        final b = TanovaPlanner.replan(p, variation: 2);
        String ids(TripPlan x) =>
            (x.allItems.map((i) => i.service.id).toList()..sort()).join(',');
        expect(ids(a), isNot(ids(p)));
        expect(ids(a), isNot(ids(b)));
        expect(a.dayCount, p.dayCount);
        expect(a.stays.single.service.id, p.stays.single.service.id);
      },
    );

    test('never produces an error, and never repeats an activity', () {
      var p = _friends().copyWith(style: PlanStyle.adventure);
      for (var v = 1; v <= 4; v++) {
        p = TanovaPlanner.replan(p, variation: v);
        expect(
          PlanValidator.validate(p).where((i) => i.isError),
          isEmpty,
          reason: 'variation $v',
        );
        final ids = p.allItems.map((i) => i.service.id).toList();
        expect(ids.toSet(), hasLength(ids.length));
      }
    });

    test('ideas parked in the tray are not offered again', () {
      final p = _friends().copyWith(style: PlanStyle.balanced);
      final again = TanovaPlanner.replan(p);
      final onDays = again.days.expand((d) => d.items).map((i) => i.service.id);
      expect(
        onDays,
        isNot(contains('activity-5')),
        reason: 'flying fox is in the tray',
      );
    });

    test('the controller re-plans in one undoable step', () {
      final c = PlanController(
        _friends().copyWith(style: PlanStyle.balanced),
        saved: false,
      );
      final before = c.plan;
      c.replan();
      expect(identical(c.plan, before), isFalse);
      c.undo();
      expect(identical(c.plan, before), isTrue);
    });
  });

  group('a family gets a suggested split', () {
    Party family() => Party([...Party.adults(2).travellers, _child('kid', 8)]);

    test(
      'adults do the thrill while the child and one adult do something gentle',
      () {
        final options = TanovaPlanner.build(
          destination: Catalogue.destinations.first,
          days: 6,
          party: family(),
          budget: 100000,
          start: DateTime(2027, 3, 1),
        );
        final split = options.expand((o) {
          return o.plan.days.expand((d) {
            final morning = d
                .inSlot(DaySlot.morning)
                .where((i) => i.who != null)
                .toList();
            return morning.length >= 2
                ? [(o, morning)]
                : <(TanovaOption, List<PlanItem>)>[];
          });
        }).toList();
        expect(
          split,
          isNotEmpty,
          reason: 'at least one option splits the family',
        );

        final (option, items) = split.first;
        final thrill = items.firstWhere((i) => i.service.minAge != null);
        final gentle = items.firstWhere(
          (i) => i.service.minAge == null || i.service.minAge! <= 8,
        );
        expect(
          thrill.who!.intersection(gentle.who!),
          isEmpty,
          reason: 'two groups',
        );
        expect(gentle.who, contains('kid'));
        expect(thrill.who, isNot(contains('kid')));
        expect(
          gentle.who!.length,
          2,
          reason: 'the child has an adult with them',
        );
        expect(
          PlanValidator.validate(option.plan).where((i) => i.isError),
          isEmpty,
        );
      },
    );

    test('adults-only groups are not split', () {
      for (final o in TanovaPlanner.build(
        destination: Catalogue.destinations.first,
        days: 6,
        party: Party.adults(3),
        budget: 100000,
      )) {
        expect(o.plan.allItems.where((i) => i.who != null), isEmpty);
      }
    });
  });

  group('Tanova chat commands', () {
    PlanController controller([TripPlan? p]) => PlanController(
      p ?? _friends().copyWith(style: PlanStyle.balanced),
      saved: false,
    );

    test('adds a day', () {
      final c = controller();
      final r = TanovaIntents.handle(c, 'Add a day please');
      expect(r.changed, isTrue);
      expect(c.plan.dayCount, 5);
      expect(c.plan.stays.single.nights, 4);
    });

    test('adds an activity to a named day and time', () {
      final c = controller();
      final r = TanovaIntents.handle(
        c,
        'add the sundowner cruise to day 4 evening',
      );
      expect(r.text, contains('Sundowner Cruise'));
      expect(r.text, contains('Day 4'));
      final added = c.plan.days[3].items.where(
        (i) => i.service.id == 'activity-8',
      );
      expect(added, hasLength(1));
      expect(added.single.slot, DaySlot.evening);
      expect(c.canUndo, isTrue);
    });

    test('with no day given, it picks one without a clash', () {
      final c = controller();
      TanovaIntents.handle(c, 'add the flying fox');
      // The sample already has the flying fox in the tray; the new one is on a day.
      final onDay = c.plan.days
          .expand((d) => d.items)
          .where((i) => i.service.id == 'activity-5');
      expect(onDay, hasLength(1));
      expect(PlanValidator.validate(c.plan).where((i) => i.isError), isEmpty);
    });

    test('warns when adding would cause a problem', () {
      final c = controller();
      final r = TanovaIntents.handle(c, 'add the canopy tour to day 2 morning');
      expect(r.text, contains('Heads up'));
      expect(r.text, contains('Clashes with'));
    });

    test('removes an activity by name', () {
      final c = controller();
      final r = TanovaIntents.handle(c, 'remove the helicopter');
      expect(r.changed, isTrue);
      expect(c.plan.allItems.any((i) => i.service.id == 'activity-2'), isFalse);
    });

    test('removes a day', () {
      final c = controller();
      TanovaIntents.handle(c, 'remove day 4');
      expect(c.plan.dayCount, 3);
      expect(
        TanovaIntents.handle(c, 'remove day 9').text,
        contains('only have 3 days'),
      );
    });

    test('answers what it costs', () {
      final c = controller();
      final r = TanovaIntents.handle(c, 'how much is it?');
      expect(r.changed, isFalse);
      expect(r.text, contains('US\$ 4,261'));
      expect(r.text, contains('per person'));
    });

    test('says who is doing something', () {
      final c = controller();
      final r = TanovaIntents.handle(c, "who's going zipline");
      expect(r.text, contains('Sam, Tariro'));
    });

    test('trims to the budget, and says so when already within it', () {
      final c = controller();
      expect(
        TanovaIntents.handle(c, 'trim to my budget').text,
        contains('within budget'),
      );
      c.setBudget(3500);
      final r = TanovaIntents.handle(c, 'make it cheaper');
      expect(r.changed, isTrue);
      expect(c.quote.total, lessThanOrEqualTo(3500));
    });

    test('with no budget it says how to set one', () {
      final c = controller(_friends().copyWith(budget: null));
      expect(TanovaIntents.handle(c, 'trim it').text, contains('budget'));
      expect(c.canUndo, isFalse);
    });

    test('re-plans, and offers help for anything else', () {
      final c = controller();
      expect(TanovaIntents.handle(c, 're-plan it').changed, isTrue);
      expect(
        TanovaIntents.handle(c, 'what is the weather like?').text,
        contains('I can add or remove'),
      );
    });

    test('says when it cannot find something', () {
      final c = controller();
      expect(
        TanovaIntents.handle(c, 'add scuba diving').text,
        contains('couldn’t find'),
      );
      expect(
        TanovaIntents.handle(c, 'remove the giraffe').text,
        contains('couldn’t find'),
      );
    });

    test('will not change a finished trip', () {
      final finished = TripPlan.fromJson(
        SampleData.planJson.firstWhere(
          (j) => j['id'] == 'sample-capetown-finished',
        ),
        known: SampleData.travellers,
      );
      final c = controller(finished);
      expect(TanovaIntents.handle(c, 'add a day').text, contains('finished'));
      expect(c.plan.dayCount, 5);
    });
  });

  group('exporting a trip as text', () {
    test('lists the days, who is doing what, the stay and the total', () {
      final text = PlanExport.text(_friends());
      expect(text, contains('Victoria Falls with friends'));
      expect(text, contains('3 nights'));
      expect(text, contains('5 adults'));
      expect(text, contains('Day 2'));
      expect(text, contains('Regroup for lunch at the lodge at 13:00.'));
      expect(
        text,
        contains('08:30  Zipline — Victoria Falls Bridge (Sam, Tariro)'),
      );
      // Something for everyone has no group in brackets.
      expect(text, contains('14:00  Elephant Encounter\n'));
      expect(text, contains('Elephant Hills Resort · 3 nights · 3 rooms'));
      expect(text, endsWith('US\$ 852 per person)'));
      expect(text, contains('Total: US\$ 4,261'));
    });
  });

  group('packages that fit the trip', () {
    TanovaController search({required int days, required double budget}) {
      final vf = Catalogue.destinations.firstWhere(
        (d) => d.name == 'Victoria Falls',
      );
      return TanovaController()
        ..tripType = TripType.multiDay
        ..destination = vf
        ..party = Party.adults(2)
        ..budget = budget
        ..dateRange = DateTimeRange(
          start: DateTime(2027, 3, 1),
          end: DateTime(2027, 3, 1).add(Duration(days: days - 1)),
        );
    }

    test('are no longer than the trip and within the budget', () {
      final c = search(days: 4, budget: 100000);
      final found = c.fittingPackages();
      expect(found, isNotEmpty, reason: 'Victoria Falls has short packages');
      expect(found.length, lessThanOrEqualTo(5));
      for (final p in found) {
        expect(p.category, ServiceCategory.package);
        expect(p.packageNights, lessThanOrEqualTo(3));
      }
      // Longest first: they use the dates best.
      final nights = [for (final p in found) p.packageNights!];
      expect(nights, [...nights]..sort((a, b) => b.compareTo(a)));
    });

    test('a tight budget drops the ones that cost too much', () {
      final roomy = search(days: 6, budget: 100000).fittingPackages();
      final dearest = roomy.map((p) => p.price).reduce((a, b) => a > b ? a : b);
      final tight = search(days: 6, budget: dearest * 2 - 1).fittingPackages();
      expect(tight.any((p) => p.price == dearest), isFalse);
    });

    test('a one-night trip fits only packages of that length or less', () {
      final found = search(days: 2, budget: 100000).fittingPackages();
      expect(found.every((p) => p.packageNights! <= 1), isTrue);
    });

    test('a search shows ten results at most', () {
      final c = search(days: 6, budget: 100000);
      final r = c.results();
      expect(r.built.length, greaterThanOrEqualTo(5));
      expect(r.built.length + r.ready.length, lessThanOrEqualTo(10));
    });

    test('a day trip has none', () {
      final c = search(days: 1, budget: 100000)..tripType = TripType.dayTrip;
      expect(c.fittingPackages(), isEmpty);
    });
  });

  group('the UI', () {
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
    }

    TripPlan stored(String id) => Get.find<PlansController>().byId(id)!;

    testWidgets('an over-budget plan offers Trim to budget', (tester) async {
      await boot(tester, () {
        final p = Get.find<PlansController>().byId('sample-vf-friends')!;
        return PlanEditorScreen(plan: p.copyWith(budget: 3500.0));
      });
      expect(find.text('Needs attention'), findsOneWidget);
      expect(find.textContaining('Over budget by'), findsWidgets);

      await _tap(tester, find.text('Trim to budget'));
      expect(find.text('Trim to budget'), findsNothing);
      expect(find.textContaining('Over budget by'), findsNothing);
    });

    testWidgets('someone with nothing to do gets a suggestion just for them', (
      tester,
    ) async {
      await boot(tester, () {
        final p = Get.find<PlansController>().byId('sample-vf-friends')!;
        // Priya is taken off everything on Day 2.
        final day = p.days[1];
        final idle = p.copyWith(
          days: [
            p.days[0],
            day.copyWith(
              items: [
                for (final i in day.items)
                  i.copyWith(
                    who: i
                        .participants(p.party)
                        .map((t) => t.id)
                        .where((id) => id != 't_priya')
                        .toSet(),
                  ),
              ],
            ),
            ...p.days.skip(2),
          ],
        );
        return PlanEditorScreen(plan: idle);
      });
      expect(
        find
                .textContaining('#2 has nothing planned on Day 2')
                .evaluate()
                .isNotEmpty ||
            find.textContaining('Priya').evaluate().isNotEmpty,
        isTrue,
      );
      await _tap(tester, find.text('Find something'));
      expect(find.byType(AddToSlotSheet), findsOneWidget);
      // The sheet starts with just her chosen.
      expect(find.textContaining('For: 1 of 5'), findsOneWidget);
    });

    testWidgets('the menu re-plans, copies the itinerary, and opens the chat', (
      tester,
    ) async {
      await boot(
        tester,
        () => PlanEditorScreen(
          plan: Get.find<PlansController>().byId('sample-vf-friends')!,
        ),
      );
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await _tap(tester, find.byIcon(Icons.more_horiz).first);
      await _tap(tester, find.text('Copy itinerary'));
      expect(copied, contains('Victoria Falls with friends'));
      expect(find.text('Itinerary copied'), findsOneWidget);

      await _tap(tester, find.byIcon(Icons.more_horiz).first);
      await _tap(tester, find.text('Re-plan around what’s locked'));
      expect(
        find.text('Locked activities stay put. Tanova plans the rest again.'),
        findsOneWidget,
      );
      expect(stored('sample-vf-friends').itemCount, isNonZero);

      await _tap(tester, find.byIcon(Icons.more_horiz).first);
      await _tap(tester, find.text('Ask Tanova'));
      expect(find.byType(TanovaChatScreen), findsOneWidget);
    });

    testWidgets('the chat acts on the trip', (tester) async {
      late PlanController c;
      await boot(tester, () {
        c = PlanController(
          Get.find<PlansController>().byId('sample-vf-friends')!,
          saved: false,
        );
        return TanovaChatScreen(plan: c);
      });
      expect(
        find.textContaining('looking at Victoria Falls with friends'),
        findsOneWidget,
      );

      await _tap(tester, find.text('Add a day'));
      expect(find.textContaining('Added a day'), findsOneWidget);
      expect(c.plan.dayCount, 5);

      await tester.enterText(find.byType(TextField), 'remove the helicopter');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.textContaining('Removed Helicopter Flight'), findsOneWidget);
    });

    testWidgets('ready-made packages follow the built options', (tester) async {
      final vf = Catalogue.destinations.firstWhere(
        (d) => d.name == 'Victoria Falls',
      );
      final options = TanovaPlanner.build(
        destination: vf,
        days: 4,
        party: Party.adults(2),
        budget: 100000,
        start: DateTime(2027, 3, 1),
      );
      final ready =
          (TanovaController()
                ..destination = vf
                ..party = Party.adults(2)
                ..budget = 100000
                ..dateRange = DateTimeRange(
                  start: DateTime(2027, 3, 1),
                  end: DateTime(2027, 3, 4),
                ))
              .fittingPackages();
      expect(ready, isNotEmpty);
      await boot(
        tester,
        () => TanovaResultsScreen(packages: options, readyMade: ready),
      );
      expect(find.text('Built for you'), findsOneWidget);
      expect(
        find.text('${options.length + ready.length} results'),
        findsOneWidget,
      );
      expect(
        options.length + ready.length,
        inInclusiveRange(6, 10),
        reason: 'five built, plus the packages that fit',
      );
      await tester.scrollUntilVisible(
        find.text('Ready-made packages'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ready-made packages'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(ready.last.name),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(ready.last.name), findsOneWidget);
    });

    testWidgets('options show their style, and two can be compared', (
      tester,
    ) async {
      final options = TanovaPlanner.build(
        destination: Catalogue.destinations.first,
        days: 4,
        party: Party.adults(2),
        budget: 5000,
        start: DateTime(2027, 3, 1),
      );
      await boot(tester, () => TanovaResultsScreen(packages: options));
      expect(
        find.text('Ready-made packages'),
        findsNothing,
        reason: 'no packages passed in, so no second section',
      );
      // Each card is named by its style (live, by luxsav.com's package names).
      expect(find.text('BALANCED'), findsOneWidget);
      expect(find.text('ADVENTURE'), findsOneWidget);
      expect(find.text('RELAXED'), findsOneWidget);

      await _tap(tester, find.text('Compare'));
      expect(
        find.text('Pick two or three options to compare.'),
        findsOneWidget,
      );
      await _tap(tester, find.text('ADVENTURE'));
      expect(
        find.text('COMPARE 2'),
        findsNothing,
        reason: 'one picked is not enough',
      );
      await _tap(tester, find.text('RELAXED'));
      await _tapButton(tester, 'Compare 2');

      expect(find.text('Package 3\nAdventure'), findsOneWidget);
      expect(find.text('Package 4\nRelaxed'), findsOneWidget);
      expect(find.text('HIGHLIGHTS'), findsOneWidget);
    });
  });
}
