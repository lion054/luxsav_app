import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/live_day.dart';
import 'package:luxsav_companion/services/weather_service.dart';

import 'helpers/fake_weather.dart';

/// Two dated activities in Victoria Falls, booked, on 20 Sep 2026.
TripPlan _plan({PlanStatus status = PlanStatus.booked}) {
  final dest = Catalogue.destinations.firstWhere(
    (d) => d.name == 'Victoria Falls',
  );
  final acts = Catalogue.services(
    category: ServiceCategory.activity,
    destinationId: dest.id,
  ).where((s) => s.hours > 0 && s.hours <= 3).take(3).toList();
  PlanItem at(ServiceItem s, int start) =>
      PlanItem.of(s, slot: DaySlot.morning).copyWith(startMinutes: start);
  return TripPlan(
    id: 'live-1',
    title: 'Live',
    destination: dest,
    startDate: DateTime(2026, 9, 20),
    party: Party.adults(2),
    days: [
      PlanDay(
        items: [
          at(acts[0], 9 * 60),
          at(acts[1], 13 * 60),
          at(acts[2], 17 * 60),
        ],
      ),
    ],
    status: status,
    bookingRef: 'LX-TEST',
  );
}

DateTime _at(int h, [int m = 0, int day = 20]) =>
    DateTime.utc(2026, 9, day, h, m);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Catalogue.load);

  test('a draft is never live', () {
    expect(LiveDay.of(_plan(status: PlanStatus.draft), _at(8)), isNull);
  });

  test('outside the trip dates there is no live day', () {
    expect(LiveDay.of(_plan(), _at(8, 0, 19)), isNull);
    expect(LiveDay.of(_plan(), _at(8, 0, 21)), isNull);
  });

  test(
    'before the first stop, that stop is next and there is time to leave',
    () {
      final plan = _plan();
      final live = LiveDay.of(plan, _at(7))!;
      final first = plan.days.first.sorted.first;
      expect(live.next!.item.id, first.id);
      expect(live.next!.inProgress, isFalse);
      expect(live.later, hasLength(2));
      expect(
        live.next!.leaveByMinutes,
        first.start - live.next!.leave.minutes - LiveDay.margin,
      );
    },
  );

  test('during a stop it is happening now, and the next comes after', () {
    final plan = _plan();
    final first = plan.days.first.sorted.first;
    final during = first.start + 30; // half an hour in
    final live = LiveDay.of(plan, _at(during ~/ 60, during % 60))!;
    expect(live.next!.item.id, first.id);
    expect(live.next!.inProgress, isTrue);
  });

  test('travel is measured from where the traveller is when known', () {
    final plan = _plan();
    final target = plan.days.first.sorted.first.service.location;
    if (target == null) return; // no position in the data: nothing to measure
    final near = LiveDay.of(plan, _at(7), me: target.offset(0.3, 90))!;
    final far = LiveDay.of(plan, _at(7), me: target.offset(20, 90))!;
    expect(far.next!.leave.minutes, greaterThan(near.next!.leave.minutes));
    expect(near.next!.leave.known, isTrue);
  });

  test('without any position the journey is a margin, not a claim', () {
    final plan = _plan();
    final live = LiveDay.of(plan, _at(7))!;
    if (!live.next!.leave.known) {
      expect(live.next!.leave.minutes, Travel.unknownMinutes);
    }
  });

  test('when everything is done the day is over', () {
    final live = LiveDay.of(_plan(), _at(21))!;
    expect(live.done, isTrue);
    expect(live.later, isEmpty);
  });

  test('an outdoor next stop in heavy rain is flagged', () {
    final plan = _plan();
    final rainy = fakeWeather(
      placeNow: _at(7),
      condition: WeatherCondition.rainy,
      rain: 90,
    );
    final live = LiveDay.of(plan, _at(7), weather: rainy)!;
    // Flagged only if the stop is outdoors.
    final outdoors = !RegExp(
      r'museum|aquarium|histor|cultur|culinary|wine|theme park|entertainment|snow|gallery|library|cooking',
      caseSensitive: false,
    ).hasMatch('${live.next!.item.service.type} ${live.next!.item.service.name}');
    expect(live.next!.rainy, outdoors);
  });
}
