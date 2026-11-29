import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/modules/tanova/tanova_intents.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_weather.dart';

/// A day out in Dubai (plenty of indoor things), built for a sunny full day.
PlanController _day() {
  final dest = Catalogue.destinations.firstWhere((d) => d.name == 'Dubai');
  // A month ahead, so the plan is still editable whenever this runs.
  final today = DateTime.now().add(const Duration(days: 30));
  final now = DateTime.utc(today.year, today.month, today.day, 7);
  final options = DayPlanner.build(
    DayRequest(
      destination: dest,
      party: Party.adults(2),
      when: DayWhen.fullDay,
      title: 'Dubai',
    ),
    fakeWeather(placeNow: now),
    now,
  );
  // The option with the most stops gives the commands something to work on.
  options.sort((a, b) => b.stops.length.compareTo(a.stops.length));
  return PlanController(options.first.plan);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
  });
  setUp(() async {
    Get.reset();
    await Get.putAsync<CurrencyController>(CurrencyController.init);
  });

  test('"something indoors" swaps outdoor stops for indoor ones', () {
    final c = _day();
    final before = c.plan.days.first.items
        .where((i) => !NearYouService.isIndoor(i.service))
        .length;
    expect(before, greaterThan(0));
    final reply = TanovaIntents.handle(c, 'something indoors please');
    expect(reply.changed, isTrue, reason: reply.text);
    final after = c.plan.days.first.items
        .where((i) => !NearYouService.isIndoor(i.service))
        .length;
    expect(after, lessThan(before));
  });

  test('a locked stop is left where it is', () {
    final c = _day();
    for (final i in c.plan.days.first.items) {
      c.toggleLock(i.id);
    }
    final reply = TanovaIntents.handle(c, "it's raining");
    expect(reply.changed, isFalse);
  });

  test('"I only have 2 hours" keeps what fits and drops the rest', () {
    final c = _day();
    final reply = TanovaIntents.handle(c, 'I only have 2 hours');
    final hours = c.plan.days.first.items.fold<int>(
      0,
      (n, i) => n + i.service.hours,
    );
    if (reply.changed) {
      expect(hours, lessThanOrEqualTo(2));
    } else {
      expect(reply.text, contains('already fits'));
    }
  });

  test('a price question with hours in it is not taken as a time limit', () {
    final c = _day();
    final n = c.plan.itemCount;
    TanovaIntents.handle(c, 'how much is the 3 hour cruise');
    expect(c.plan.itemCount, n);
  });

  test('"make it cheaper" drops the dearest stop when there is no budget', () {
    final c = _day();
    final n = c.plan.itemCount;
    expect(c.plan.budget, isNull);
    final reply = TanovaIntents.handle(c, 'make it cheaper');
    if (n > 1) {
      expect(reply.changed, isTrue, reason: reply.text);
      expect(c.plan.itemCount, n - 1);
    }
  });
}
