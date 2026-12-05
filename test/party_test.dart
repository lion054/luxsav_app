import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:luxsav_companion/widgets/step_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

Traveller _child(String id, int age) =>
    Traveller(id: id, name: id, kind: TravellerKind.child, age: age);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await SampleData.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
  });

  group('party model', () {
    test('rooms: one per two adults, children share, at least one', () {
      expect(Party.adults(1).suggestedRooms, 1);
      expect(Party.adults(2).suggestedRooms, 1);
      expect(Party.adults(3).suggestedRooms, 2);
      expect(Party.adults(5).suggestedRooms, 3);
      final family = Party([
        ...Party.adults(2).travellers,
        _child('a', 9),
        _child('b', 6),
      ]);
      expect(family.suggestedRooms, 1);
      expect(Party([_child('a', 9)]).suggestedRooms, 1);
    });

    test('a party pays in adult-price units by age', () {
      final family = Party([
        ...Party.adults(2).travellers,
        _child('a', 9),
        _child('b', 2),
      ]);
      // Two adults, one half-price child, one free infant.
      expect(PricingRules.partyFactor(family), 2.5);
    });

    test('an adult who was a child loses the child age', () {
      final kid = _child('k', 9);
      final adult = kid.copyWith(kind: TravellerKind.adult, age: null);
      expect(adult.age, isNull);
      expect(adult.effectiveAge, 30);
      expect(PricingRules.ageFactor(adult), 1);
      // Leaving age out keeps it.
      expect(kid.copyWith(name: 'x').age, 9);
    });

    test('unnamed travellers have no initial', () {
      expect(Party.adults(2).travellers.first.initial, '');
      expect(SampleData.me.initial, 'A');
    });
  });

  group('the planner respects who is travelling', () {
    Destination dest() => Catalogue.destinations.first; // Victoria Falls

    test('nobody is put on something they are too young for', () {
      final family = Party([...Party.adults(2).travellers, _child('kid', 9)]);
      final packages = TanovaPlanner.build(
        destination: dest(),
        days: 5,
        party: family,
        budget: 5000,
      );
      for (final p in packages) {
        for (final i in p.plan.allItems) {
          final a = i.service;
          for (final t in i.participants(p.plan.party)) {
            expect(
              a.minAge == null || t.effectiveAge >= a.minAge!,
              isTrue,
              reason: '${t.id} is ${t.effectiveAge}, ${a.name} is ${a.minAge}+',
            );
          }
        }
      }
    });

    test('a group too big for an activity is not offered it', () {
      final seven = Party.adults(7);
      // The helicopter takes at most 6.
      expect(
        TanovaPlanner.fits(Catalogue.service('activity-2')!, seven),
        isFalse,
      );
      expect(
        TanovaPlanner.fits(Catalogue.service('activity-2')!, Party.adults(6)),
        isTrue,
      );
      // A minimum group of two rules out one person.
      expect(
        TanovaPlanner.fits(Catalogue.service('activity-8')!, Party.adults(1)),
        isFalse,
      );
    });

    test('children lower the price of the same plan', () {
      final adults = TanovaPlanner.build(
        destination: dest(),
        days: 3,
        party: Party.adults(4),
        budget: 100000,
      ).first.plan;
      final family = PlanOps.setParty(
        adults,
        Party([...Party.adults(2).travellers, _child('a', 8), _child('b', 5)]),
      );
      final before = PricingService.current.quote(adults);
      final after = PricingService.current.quote(family);
      expect(
        after.byKind(QuoteKind.activity),
        lessThan(before.byKind(QuoteKind.activity)),
      );
      // Family of four fits one room; four adults need two.
      expect(family.stays.single.rooms, 1);
      expect(adults.stays.single.rooms, 2);
      expect(
        after.byKind(QuoteKind.stay),
        lessThan(before.byKind(QuoteKind.stay)),
      );
    });
  });

  group('companions', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('start from the sample circle, without the account holder', () async {
      final c = await TravellersController.init();
      expect(c.companions.map((t) => t.firstName), contains('Leo'));
      expect(c.companions.any((t) => t.id == c.me.id), isFalse);
    });

    test('edits are kept after a restart', () async {
      final c = await TravellersController.init();
      await c.save(
        c.companions.firstWhere((t) => t.id == 't_leo').copyWith(age: 10),
      );
      await c.save(_child('t_new', 4));
      await c.remove('t_priya');

      final again = await TravellersController.init();
      expect(again.companions.firstWhere((t) => t.id == 't_leo').age, 10);
      expect(again.companions.any((t) => t.id == 't_new'), isTrue);
      expect(again.companions.any((t) => t.id == 't_priya'), isFalse);
    });

    test('saved groups follow the current companions', () async {
      final c = await TravellersController.init();
      await c.remove('t_priya');
      await c.save(
        c.companions.firstWhere((t) => t.id == 't_leo').copyWith(age: 11),
      );
      final family = c.groups.firstWhere((g) => g.name == 'Family of four');
      expect(family.people.firstWhere((t) => t.id == 't_leo').age, 11);
      final friends = c.groups.firstWhere((g) => g.name == 'Friends');
      expect(friends.people.any((t) => t.id == 't_priya'), isFalse);
    });
  });

  group('party sheet', () {
    Party? result;

    Future<void> open(WidgetTester tester, Party start) async {
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      result = null;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async =>
                      result = await PartySheet.show(context, start),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    /// CommonButton clicks 280 ms after the tap (a press effect), so wait it out.
    Future<void> tapDone(WidgetTester tester) async {
      await tester.tap(find.text('DONE'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      Get.put(AccountController());
    });
    tearDown(() {
      Get.delete<AccountController>();
      Get.delete<TravellersController>();
    });

    testWidgets('shows who is travelling and how many', (tester) async {
      await open(tester, Party.adults(2));
      expect(find.text('Who’s travelling?'), findsOneWidget);
      expect(find.text('2 adults'), findsOneWidget);
      expect(
        find.text('Up to 7 travellers. Children’s ages set their rates.'),
        findsOneWidget,
      );
    });

    testWidgets('adds a child, sets their age, and hands the party back', (
      tester,
    ) async {
      await open(tester, Party.adults(2));
      await tester.tap(find.text('Add child'));
      await tester.pumpAndSettle();
      expect(find.text('2 adults · 1 child'), findsOneWidget);
      expect(find.text('Age 8'), findsOneWidget);

      // The child's stepper is the last pair: − then +.
      await tester.tap(find.byType(StepButton).last);
      await tester.pumpAndSettle();
      expect(find.text('Age 9'), findsOneWidget);

      await tapDone(tester);
      expect(result!.size, 3);
      expect(result!.children, 1);
      expect(result!.travellers.last.age, 9);
      expect(PricingRules.partyFactor(result!), 2.5);
    });

    testWidgets('caps the party at seven', (tester) async {
      await open(tester, Party.adults(6));
      await tester.tap(find.text('Add adult'));
      await tester.pumpAndSettle();
      expect(find.text('7 adults'), findsOneWidget);
      expect(find.text('Up to 7 travellers per trip.'), findsOneWidget);

      await tester.tap(find.text('Add child'));
      await tester.pumpAndSettle();
      expect(find.text('7 adults'), findsOneWidget);
    });

    testWidgets('removes a traveller, but never the last one', (tester) async {
      await open(tester, Party.adults(2));
      await tester.tap(find.byTooltip('Remove').first);
      await tester.pumpAndSettle();
      expect(find.text('1 adult'), findsOneWidget);
      expect(find.byTooltip('Remove'), findsNothing);
    });

    testWidgets('a trip needs an adult', (tester) async {
      await open(tester, Party.adults(1));
      await tester.tap(find.text('Child'));
      await tester.pumpAndSettle();
      expect(find.text('At least one adult needs to travel.'), findsOneWidget);

      await tapDone(tester);
      // Done is disabled: the sheet stays open and returns nothing.
      expect(find.text('Who’s travelling?'), findsOneWidget);
      expect(result, isNull);
    });

    testWidgets('switching a child to adult drops the child rate', (
      tester,
    ) async {
      await open(
        tester,
        Party([...Party.adults(1).travellers, _child('kid', 9)]),
      );
      // Rows: adult (Adult, Child chips), child (Adult, Child chips).
      await tester.tap(find.text('Adult').last);
      await tester.pumpAndSettle();
      await tapDone(tester);
      expect(result!.adults, 2);
      expect(PricingRules.partyFactor(result!), 2);
    });

    testWidgets('with no people of their own, only the party is shown', (
      tester,
    ) async {
      await open(tester, Party.adults(2));
      expect(find.text('Your people'), findsNothing);
      expect(find.text('2 adults'), findsOneWidget);
    });

    testWidgets('a companion joins in one tap, with their age, and leaves', (
      tester,
    ) async {
      Get.put(await TravellersController.init());
      Get.find<AccountController>().completeSignIn(
        via: SignInMethod.google,
        contact: 'Google',
      );

      await open(tester, Party.adults(1));
      expect(find.text('Your people'), findsOneWidget);
      await tester.tap(find.text('Leo'));
      await tester.pumpAndSettle();
      expect(find.text('1 adult · 1 child'), findsOneWidget);
      expect(find.text('Age 9'), findsWidgets);
      // Tapped again, they leave.
      await tester.tap(find.text('Leo'));
      await tester.pumpAndSettle();
      expect(find.text('1 adult'), findsOneWidget);
    });

    testWidgets('a saved group fills the party', (tester) async {
      Get.put(await TravellersController.init());
      Get.find<AccountController>().completeSignIn(
        via: SignInMethod.google,
        contact: 'Google',
      );

      await open(tester, Party.adults(2));
      await tester.tap(find.text('Family of four'));
      await tester.pumpAndSettle();
      expect(find.text('2 adults · 2 children'), findsOneWidget);
    });
  });
}
