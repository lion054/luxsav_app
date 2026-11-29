import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/plan_repository.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/services/plan_validator.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _sample(String id) =>
    SampleData.planJson.firstWhere((j) => j['id'] == id);

TripPlan _plan(String id) =>
    TripPlan.fromJson(_sample(id), known: SampleData.travellers);

/// The five-friends Victoria Falls plan: on Day 2 two people zipline while
/// three take the walking tour.
TripPlan _friends() => _plan('sample-vf-friends');

PlanItem _item(TripPlan p, int day, String serviceId) =>
    p.days[day].items.firstWhere((i) => i.service.id == serviceId);

/// [plan] with [item] replaced on [day].
TripPlan _replace(TripPlan p, int day, PlanItem item) => p.copyWith(
  days: [
    for (var d = 0; d < p.days.length; d++)
      d == day
          ? p.days[d].copyWith(
              items: [
                for (final i in p.days[d].items) i.id == item.id ? item : i,
              ],
            )
          : p.days[d],
  ],
);

TripPlan _addItem(TripPlan p, int day, PlanItem item) => p.copyWith(
  days: [
    for (var d = 0; d < p.days.length; d++)
      d == day
          ? p.days[d].copyWith(items: [...p.days[d].items, item])
          : p.days[d],
  ],
);

List<PlanIssue> _errors(TripPlan p) => [
  for (final i in PlanValidator.validate(p))
    if (i.isError) i,
];

bool _has(List<PlanIssue> issues, IssueCode code) =>
    issues.any((i) => i.code == code);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Catalogue.load();
    await SampleData.load();
  });

  group('service overlay', () {
    test(
      'zipline is 12+, a thrill, starts 08:30 and has hand-written stages',
      () {
        final s = Catalogue.service('activity-7')!;
        expect(s.minAge, 12);
        expect(s.thrill, Thrill.thrill);
        expect(s.startMinutes, 8 * 60 + 30);
        expect(s.stages, hasLength(5));
        expect(s.stages.first.atMinutes, 0);
      },
    );

    test('group limits come from the overlay, not the snapshot', () {
      expect(Catalogue.service('activity-2')!.maxPax, 6);
      expect(Catalogue.service('activity-8')!.minPax, 2);
      // Untouched services keep the snapshot's 1-20.
      expect(Catalogue.service('activity-3')!.minPax, 1);
      expect(Catalogue.service('activity-3')!.maxPax, 20);
    });

    test('keyword rules cover services with no overlay entry', () {
      // Swing => 14+; 8 hours => a whole day.
      final combo = Catalogue.service('day_trip-259')!;
      expect(combo.minAge, 14);
      expect(combo.thrill, Thrill.thrill);
      expect(combo.slot, DaySlot.fullDay);
      // Sunset cruise => evening.
      expect(Catalogue.service('activity-74')!.slot, DaySlot.evening);
      // Museum => afternoon.
      expect(Catalogue.service('activity-77')!.slot, DaySlot.afternoon);
      // Stays and transport carry no experience data.
      expect(Catalogue.service('stay-1')!.minAge, isNull);
    });

    test('room types get readable names', () {
      expect(
        Catalogue.service('stay-2')!.rooms.map((r) => r.name),
        contains('Family Room'),
      );
      // stay-1 is "1" and "1" in the snapshot.
      expect(Catalogue.service('stay-1')!.rooms.map((r) => r.name), [
        'Room type 1',
        'Room type 2',
      ]);
    });
  });

  group('sample data', () {
    test('every sample plan reads with none of its items dropped', () {
      expect(SampleData.planJson, hasLength(5));
      for (final j in SampleData.planJson) {
        final plan = TripPlan.fromJson(j, known: SampleData.travellers);
        final expected = [
          for (final d in j['days']) ...(d['items'] as List),
        ].length;
        expect(plan.itemCount, expected, reason: plan.id);
        expect(plan.days, hasLength((j['days'] as List).length));
        expect(plan.party.size, greaterThan(0));
      }
    });

    test('sample dates come from today', () {
      final p = _friends();
      final today = DateTime.now();
      final expected = DateTime(today.year, today.month, today.day + 12);
      expect(p.startDate, expected);
      expect(p.dayCount, 4);
      expect(p.nights, 3);
      expect(p.endDate, DateTime(today.year, today.month, today.day + 15));
    });

    test('the friends plan splits Day 2 morning between two groups', () {
      final p = _friends();
      final morning = p.days[1].inSlot(DaySlot.morning);
      expect(morning, hasLength(2));
      final zipline = _item(p, 1, 'activity-7');
      final walking = _item(p, 1, 'activity-3');
      expect(zipline.participants(p.party).map((t) => t.firstName), [
        'Sam',
        'Tariro',
      ]);
      expect(walking.participants(p.party), hasLength(3));
      expect(_item(p, 1, 'activity-9').isEveryone(p.party), isTrue);
    });

    test('people come from the companions circle', () {
      expect(SampleData.me.name, 'Amanda Moyo');
      expect(SampleData.companions.map((t) => t.firstName), contains('Leo'));
      expect(
        SampleData.companions.any((t) => t.id == SampleData.me.id),
        isFalse,
      );
      expect(SampleData.groups, isNotEmpty);
    });

    test('a plan survives a JSON round trip', () {
      for (final j in SampleData.planJson) {
        final plan = TripPlan.fromJson(j, known: SampleData.travellers);
        final again = TripPlan.fromJson(
          jsonDecode(jsonEncode(plan.toJson())) as Map<String, dynamic>,
        );
        expect(again.id, plan.id);
        expect(again.startDate, plan.startDate);
        expect(again.status, plan.status);
        expect(again.budget, plan.budget);
        expect(again.party.ids, plan.party.ids);
        expect(again.stays.length, plan.stays.length);
        expect(again.unscheduled.length, plan.unscheduled.length);
        // Sets don't compare by value, so flatten each item to a string.
        String describe(PlanItem i) =>
            '${i.service.id}|${(i.who?.toList()?..sort())?.join(',')}|${i.slot.name}';
        for (var d = 0; d < plan.days.length; d++) {
          expect(again.days[d].note, plan.days[d].note);
          expect(
            again.days[d].items.map(describe).toList(),
            plan.days[d].items.map(describe).toList(),
          );
        }
      }
    });
  });

  group('pricing', () {
    test('a split group pays only for what each person does', () {
      final p = _friends();
      final q = PricingService.current.quote(p);
      expect(q.forItem(_item(p, 1, 'activity-7').id), 2 * 88);
      expect(q.forItem(_item(p, 1, 'activity-3').id), 3 * 26);
      expect(q.forItem(_item(p, 1, 'activity-9').id), 5 * 139);
      expect(q.forDay(1), 2 * 88 + 3 * 26 + 5 * 139);
    });

    test('the whole plan adds up, stay included', () {
      final p = _friends();
      final q = PricingService.current.quote(p);
      // Activities 2,641 + transport 150 is included in that; stay is 3 rooms x 3 nights x 180.
      expect(q.byKind(QuoteKind.stay), 180 * 3 * 3);
      expect(q.total, 4261);
      expect(q.perPerson, closeTo(4261 / 5, 0.001));
    });

    test('each traveller\'s share adds up to the total', () {
      final p = _friends();
      final q = PricingService.current.quote(p);
      final sum = p.party.ids.fold<double>(
        0,
        (s, id) => s + q.forTraveller(id),
      );
      expect(sum, closeTo(q.total, 0.001));
      // Sam zipllines (88) where Priya takes the walking tour (26).
      expect(
        q.forTraveller('t_sam') - q.forTraveller('t_priya'),
        closeTo(62, 0.001),
      );
    });

    test('children pay by age: half from 3 to 11, free under 3', () {
      final p = _plan('sample-zanzibar-family');
      final spice = _item(p, 1, 'activity-72');
      final q = PricingService.current.quote(p);
      // Two adults at 45, children aged 9 and 6 at half.
      expect(q.forItem(spice.id), 45 * (1 + 1 + 0.5 + 0.5));

      final baby = Traveller(
        id: 'b',
        name: 'Baby',
        kind: TravellerKind.child,
        age: 2,
      );
      expect(PricingRules.ageFactor(baby), 0);
      expect(PricingRules.ageFactor(SampleData.me), 1);
    });

    test('transport is shared by whoever rides, not charged per head', () {
      final p = _friends();
      final ride = _item(p, 0, 'transport-3');
      expect(PricingService.current.itemPrice(ride, p.party), 120 + 30);
      final two = ride.copyWith(who: {'t_sam', 't_tariro'});
      expect(PricingService.current.itemPrice(two, p.party), 120 + 30);
      expect(
        PricingService.current.itemPrice(
          ride.copyWith(who: <String>{}),
          p.party,
        ),
        0,
      );
    });

    test('removing someone from an activity reprices it', () {
      final p = _friends();
      final elephant = _item(p, 1, 'activity-9');
      final without = elephant.copyWith(who: {'t_amanda', 't_priya'});
      expect(PricingService.current.itemPrice(elephant, p.party), 5 * 139);
      expect(PricingService.current.itemPrice(without, p.party), 2 * 139);
    });
  });

  group('validation', () {
    test('the sample plans have no errors', () {
      for (final j in SampleData.planJson) {
        final plan = TripPlan.fromJson(j, known: SampleData.travellers);
        expect(_errors(plan), isEmpty, reason: plan.id);
      }
    });

    test('the friends plan is clean: split groups are not conflicts', () {
      expect(PlanValidator.validate(_friends()), isEmpty);
    });

    test('an empty day is only a warning', () {
      final issues = PlanValidator.validate(_plan('sample-zanzibar-family'));
      expect(_has(issues, IssueCode.emptyDay), isTrue);
      expect(PlanValidator.hasErrors(issues), isFalse);
    });

    test('a child below the minimum age cannot join', () {
      final p = _friends();
      final leo = SampleData.travellers['t_leo']!;
      final zip = _item(p, 1, 'activity-7');
      final plan = _replace(
        p.copyWith(party: p.party.add(leo)),
        1,
        zip.copyWith(who: {'t_sam', 't_leo'}),
      );
      final e = _errors(plan).where((i) => i.code == IssueCode.belowMinAge);
      expect(e, hasLength(1));
      expect(e.single.travellerId, 't_leo');
      expect(e.single.limit, 12);
      expect(e.single.actual, 9);
      expect(PlanValidator.hasErrors(PlanValidator.validate(plan)), isTrue);
    });

    test('group size is checked against who is going, not the party', () {
      final p = _friends();
      // The elephant encounter takes at most 6. Five is fine…
      expect(_has(PlanValidator.validate(p), IssueCode.aboveMaxPax), isFalse);
      // …seven is not.
      final seven = p.party
          .add(Traveller(id: 'x1', name: 'Extra One'))
          .add(Traveller(id: 'x2', name: 'Extra Two'));
      final e = _errors(
        p.copyWith(party: seven),
      ).where((i) => i.code == IssueCode.aboveMaxPax);
      expect(e.single.limit, 6);
      expect(e.single.actual, 7);
    });

    test(
      'an activity with a minimum group flags someone left on their own',
      () {
        final p = _friends();
        final cruise = _item(p, 0, 'activity-8');
        final solo = _replace(p, 0, cruise.copyWith(who: {'t_sam'}));
        final e = _errors(solo).where((i) => i.code == IssueCode.belowMinPax);
        expect(e.single.limit, 2);
        expect(e.single.actual, 1);
      },
    );

    test('a vehicle that is too small is an error', () {
      final p = _friends();
      final ride = _item(p, 0, 'transport-3');
      final sedan = ride.service.vehicles.firstWhere((v) => v.name == 'Sedan');
      final plan = _replace(p, 0, ride.copyWith(vehicle: sedan));
      final e = _errors(plan).where((i) => i.code == IssueCode.vehicleCapacity);
      expect(e.single.limit, 4);
      expect(e.single.actual, 5);
    });

    test('the same person in two things in one slot is an error', () {
      final p = _friends();
      final zip = _item(p, 1, 'activity-7');
      // Amanda is on the walking tour and now the zipline too.
      final plan = _replace(
        p,
        1,
        zip.copyWith(who: {'t_sam', 't_tariro', 't_amanda'}),
      );
      final e = _errors(plan).where((i) => i.code == IssueCode.overlap);
      expect(e.map((i) => i.travellerId), ['t_amanda']);
    });

    test('a full-day trip overlaps everything else that person does', () {
      final p = _friends();
      // Sam is rafting all day on Day 3; add a morning canopy tour for Sam.
      final canopy = PlanItem.of(
        Catalogue.service('activity-6')!,
        slot: DaySlot.morning,
        who: {'t_sam'},
      );
      final e = _errors(
        _addItem(p, 2, canopy),
      ).where((i) => i.code == IssueCode.overlap);
      expect(e.map((i) => i.travellerId), ['t_sam']);
    });

    test('transport never counts as a clash', () {
      final p = _friends();
      final car = PlanItem.of(
        Catalogue.service('transport-3')!,
        slot: DaySlot.morning,
      ).copyWith(vehicle: Catalogue.service('transport-3')!.vehicles[1]);
      expect(
        _has(PlanValidator.validate(_addItem(p, 1, car)), IssueCode.overlap),
        isFalse,
      );
    });

    test('a restaurant never counts as a clash', () {
      final p = _friends();
      // Sam is rafting all day on Day 3; lunch at a restaurant the same day.
      final rafting = p.days[2].items.first.service;
      final lunch = PlanItem.of(
        Restaurant(
          id: 9001,
          name: 'Lunch spot',
          destinationId: rafting.destinationId,
        ).asStop,
        slot: DaySlot.afternoon,
        who: {'t_sam'},
      );
      expect(
        _has(PlanValidator.validate(_addItem(p, 2, lunch)), IssueCode.overlap),
        isFalse,
      );
    });

    test('nobody going is an error', () {
      final p = _friends();
      final none = _replace(
        p,
        1,
        _item(p, 1, 'activity-9').copyWith(who: <String>{}),
      );
      expect(_has(_errors(none), IssueCode.noParticipants), isTrue);
    });

    test('going over budget is a warning, not an error', () {
      final p = _friends().copyWith(budget: 1000.0);
      final issues = PlanValidator.validate(p);
      final over = issues.singleWhere((i) => i.code == IssueCode.overBudget);
      expect(over.actual, 4261);
      expect(over.limit, 1000);
      expect(over.isError, isFalse);
    });

    test('a long day and a traveller left with nothing are warnings', () {
      final p = _friends();
      // Sam already has the 2-hour sundowner cruise on Day 1; a 10-hour Chobe
      // trip on top is too much for one person.
      final chobe = PlanItem.of(
        Catalogue.service('day_trip-1')!,
        who: {'t_sam'},
      );
      final issues = PlanValidator.validate(_addItem(p, 0, chobe));
      expect(
        issues.where(
          (i) => i.code == IssueCode.longDay && i.travellerId == 't_sam',
        ),
        isNotEmpty,
      );

      // Day 2 with Priya removed from everything: she has nothing to do.
      final day2 = p.days[1];
      final idle = p.copyWith(
        days: [
          p.days[0],
          day2.copyWith(
            items: [
              for (final i in day2.items)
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
      expect(
        PlanValidator.validate(idle).where(
          (i) =>
              i.code == IssueCode.nothingPlanned &&
              i.travellerId == 't_priya' &&
              i.dayIndex == 1,
        ),
        isNotEmpty,
      );
    });

    test('nights with nowhere to sleep are flagged', () {
      final p = _friends().copyWith(stays: const []);
      final gap = PlanValidator.validate(
        p,
      ).singleWhere((i) => i.code == IssueCode.stayGap);
      expect(gap.actual, 3);
      // A one-day trip has no nights to cover.
      final day = _friends().copyWith(
        days: [_friends().days[1]],
        stays: const [],
      );
      expect(_has(PlanValidator.validate(day), IssueCode.stayGap), isFalse);
    });
  });

  group('plan model', () {
    test('days come from dates, so removing an item keeps the day', () {
      final p = _friends();
      final emptied = p.copyWith(
        days: [
          p.days[0],
          p.days[1].copyWith(items: const []),
          p.days[2],
          p.days[3],
        ],
      );
      expect(emptied.dayCount, 4);
      expect(emptied.nights, 3);
      expect(
        emptied.dateOf(1),
        DateTime(p.startDate.year, p.startDate.month, p.startDate.day + 1),
      );
    });

    test(
      'a day sorts full-day first, then morning to evening, then by time',
      () {
        final p = _friends();
        final day = p.days[2].sorted;
        expect(day.first.service.id, 'day_trip-4');
        expect(day.map((i) => i.slot), [
          DaySlot.fullDay,
          DaySlot.morning,
          DaySlot.afternoon,
        ]);
      },
    );

    test('an item added to the party later joins "everyone" activities', () {
      final p = _friends();
      final elephant = _item(p, 1, 'activity-9');
      final bigger = p.party.add(Traveller(id: 'x1', name: 'Extra One'));
      expect(elephant.participants(bigger), hasLength(6));
      // But not the ones with a named group.
      expect(_item(p, 1, 'activity-7').participants(bigger), hasLength(2));
    });

    test('copyWith can set who back to everyone', () {
      final zip = _item(_friends(), 1, 'activity-7');
      expect(zip.who, isNotNull);
      expect(zip.copyWith(who: null).who, isNull);
      expect(zip.copyWith(note: 'x').who, zip.who);
    });

    test('the party is capped at seven', () {
      var party = Party.adults(6);
      party = party.add(Traveller(id: 'a', name: 'A'));
      expect(party.size, 7);
      expect(party.isFull, isTrue);
      expect(party.add(Traveller(id: 'b', name: 'B')).size, 7);
    });
  });

  group('plan repository', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('starts with the five samples', () async {
      final plans = await LocalPlanRepository().load();
      expect(plans, hasLength(5));
    });

    test('an edited sample is saved once and wins over the original', () async {
      final repo = LocalPlanRepository();
      final plan = (await repo.load()).firstWhere(
        (p) => p.id == 'sample-vf-friends',
      );
      await repo.save(plan.copyWith(title: 'Renamed'));
      await repo.save(plan.copyWith(title: 'Renamed again'));

      final after = await repo.load();
      expect(after, hasLength(5));
      expect(
        after.where((p) => p.id == 'sample-vf-friends').single.title,
        'Renamed again',
      );
    });

    test('edits keep who is going after a save and reload', () async {
      final repo = LocalPlanRepository();
      final plan = (await repo.load()).firstWhere(
        (p) => p.id == 'sample-vf-friends',
      );
      final elephant = _item(plan, 1, 'activity-9');
      await repo.save(_replace(plan, 1, elephant.copyWith(who: {'t_amanda'})));

      final back = (await repo.load()).firstWhere(
        (p) => p.id == 'sample-vf-friends',
      );
      expect(_item(back, 1, 'activity-9').who, {'t_amanda'});
      expect(_item(back, 1, 'activity-7').who, {'t_sam', 't_tariro'});
    });

    test('a new plan is kept, and a deleted sample stays deleted', () async {
      final repo = LocalPlanRepository();
      final plan = (await repo.load()).first;
      await repo.save(plan.copyWith(title: 'Mine'));
      await repo.delete('sample-singapore-draft');

      final after = await repo.load();
      expect(after.map((p) => p.id), isNot(contains('sample-singapore-draft')));
      expect(after, hasLength(4));

      await repo.delete(plan.id);
      expect((await repo.load()).map((p) => p.id), isNot(contains(plan.id)));
    });

    test('an unreadable saved plan is skipped, not fatal', () async {
      SharedPreferences.setMockInitialValues({
        'luxsav_plans_v1': [
          '{not json',
          jsonEncode({'id': 'bad'}),
        ],
      });
      expect(await LocalPlanRepository().load(), hasLength(5));
    });
  });

  group('planner fixes', () {
    TanovaController controller({
      required DateTimeRange range,
      double budget = 2000,
      int people = 2,
    }) {
      final c = TanovaController()
        ..destination = Catalogue.destinations.first
        ..dateRange = range
        ..party = Party.adults(people)
        ..budget = budget;
      return c;
    }

    test('12 to 15 Jan is four days and three nights', () {
      final c = controller(
        range: DateTimeRange(
          start: DateTime(2027, 1, 12),
          end: DateTime(2027, 1, 15),
        ),
      );
      final first = c.buildPackages().first.plan;
      expect(first.dayCount, 4);
      expect(first.nights, 3);
      expect(first.startDate, DateTime(2027, 1, 12));
    });

    test('packages stay within the budget when they can', () {
      final c = controller(
        range: DateTimeRange(
          start: DateTime(2027, 1, 12),
          end: DateTime(2027, 1, 15),
        ),
        budget: 1500,
      );
      for (final p in c.buildPackages()) {
        expect(p.total, lessThanOrEqualTo(1500), reason: 'package ${p.number}');
      }
    });

    test('a one-day trip has no stay to pay for', () {
      final c = controller(
        range: DateTimeRange(
          start: DateTime(2027, 1, 12),
          end: DateTime(2027, 1, 12),
        ),
      );
      final p = c.buildPackages().first.plan;
      expect(p.dayCount, 1);
      expect(p.stays, isEmpty);
      expect(p.nights, 0);
    });
  });
}
