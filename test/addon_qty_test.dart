import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/widgets/addon_sheet.dart';
import 'package:luxsav_companion/widgets/addon_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await Get.putAsync<CurrencyController>(CurrencyController.init);
  });

  const horse = ServiceAddon(1, 'Horse safari', 35, perPerson: true);
  const boat = ServiceAddon(2, 'Boat', 50);

  test('a per-person option for some of the party costs only theirs', () {
    expect(AddonChoice.cost([horse, boat], {1, 2}, 4), 35 * 4 + 50);
    expect(AddonChoice.cost([horse, boat], {1, 2}, 4, qty: {1: 2}), 70 + 50);
    // More than the party, or none, is everyone.
    expect(AddonChoice.takers(horse, 4, {1: 9}), 4);
    expect(AddonChoice.takers(horse, 4, {1: 0}), 4);
  });

  test('only real headcounts are sent', () {
    expect(AddonChoice.qtyToSend([horse, boat], {1, 2}, 4, {1: 2, 2: 1}), {
      1: 2,
    });
    expect(AddonChoice.qtyToSend([horse], {1}, 4, {1: 4}), isEmpty);
    expect(AddonChoice.qtyToSend([horse], {}, 4, {1: 2}), isEmpty);
  });

  test('a plan keeps how many take an option', () async {
    final s = ServiceItem(
      id: 'activity-90001',
      category: ServiceCategory.activity,
      subtype: '',
      name: 'Park entry',
      destinationId: Catalogue.destinations.first.id,
      price: 5,
      priceUnit: 'per person',
      type: 'Activity',
      description: '',
      addons: const [horse],
    );
    await Catalogue.registerLiveServices([s]);
    final k = horse.key;
    final item = PlanItem.of(s).copyWith(extras: {k}, extraQty: {k: 2});
    final back = PlanItem.fromJson(item.toJson(), 'x')!;
    expect(back.extraQty, {k: 2});
  });

  testWidgets('the sheet reads in full and says for how many', (t) async {
    AddonPick? got;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async => got = await AddonSheet.show(
              c,
              addon: const ServiceAddon(
                1,
                'Horse safari',
                35,
                perPerson: true,
                desc: 'Ride out among the plains game.',
              ),
              partySize: 4,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Ride out among the plains game.'), findsOneWidget);
    expect(find.text('Everyone in your party'), findsOneWidget);
    await t.ensureVisible(find.byIcon(Icons.remove_rounded));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.remove_rounded));
    await t.pump();
    await t.tap(find.byIcon(Icons.remove_rounded));
    await t.pump();
    expect(find.text('2 of 4'), findsOneWidget);
    await t.tap(find.textContaining('Add · '));
    await t.pumpAndSettle();
    expect(got?.take, isTrue);
    expect(got?.people, 2);
  });
}
