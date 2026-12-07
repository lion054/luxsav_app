import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/plan_untangle.dart';
import 'package:luxsav_companion/services/plan_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

ServiceItem _act(String id, int hours) => ServiceItem(
  id: id,
  category: ServiceCategory.activity,
  subtype: '',
  name: id,
  destinationId: 1,
  price: 10,
  priceUnit: 'per person',
  durationHours: hours,
  type: 'Activity',
  description: '',
  slot: DaySlot.morning,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
  });
  final party = Party.adults(2);

  test('two at 08:00 become 08:00 and 10:30; the 14:00 one stays put', () {
    final day = PlanDay(
      items: [
        PlanItem.of(_act('a', 2)).copyWith(startMinutes: 8 * 60),
        PlanItem.of(_act('b', 2)).copyWith(startMinutes: 8 * 60),
        PlanItem.of(
          _act('c', 2),
          slot: DaySlot.afternoon,
        ).copyWith(startMinutes: 14 * 60),
      ],
    );
    final fixed = PlanUntangle.day(day, party);
    final at = {for (final i in fixed.items) i.service.id: i.start};
    expect(at, {'a': 8 * 60, 'b': 10 * 60 + 30, 'c': 14 * 60});
  });

  test('a day that cannot hold both keeps the clash, flagged', () {
    final day = PlanDay(
      items: [
        PlanItem.of(_act('a', 9)).copyWith(startMinutes: 8 * 60),
        PlanItem.of(_act('b', 4)).copyWith(startMinutes: 8 * 60),
      ],
    );
    final fixed = PlanUntangle.day(day, party);
    final plan = TripPlan(
      id: 'p',
      title: 'p',
      destination: Catalogue.destinations.first,
      startDate: DateTime(2027, 1, 1),
      party: party,
      days: [fixed],
    );
    expect(
      PlanValidator.validate(plan).where((i) => i.code == IssueCode.overlap),
      isNotEmpty,
    );
  });

  test('people in different groups at the same time are left alone', () {
    final p = Party.adults(2);
    final ids = p.travellers.map((t) => t.id).toList();
    final day = PlanDay(
      items: [
        PlanItem.of(_act('a', 2), who: {ids[0]}).copyWith(startMinutes: 480),
        PlanItem.of(_act('b', 2), who: {ids[1]}).copyWith(startMinutes: 480),
      ],
    );
    final fixed = PlanUntangle.day(day, p);
    expect(fixed.items.map((i) => i.start), [480, 480]);
  });
}
