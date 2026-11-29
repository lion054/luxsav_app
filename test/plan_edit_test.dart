import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/plan_repository.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/plan_fit.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/services/plan_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

TripPlan _plan(String id) => TripPlan.fromJson(
  SampleData.planJson.firstWhere((j) => j['id'] == id),
  known: SampleData.travellers,
);

/// Five friends, Victoria Falls, Day 2 split between zipline and walking tour.
TripPlan _friends() => _plan('sample-vf-friends');

ServiceItem _s(String id) => Catalogue.service(id)!;

PlanItem _item(TripPlan p, String serviceId) =>
    p.allItems.firstWhere((i) => i.service.id == serviceId);

Traveller _child(String id, int age) =>
    Traveller(id: id, name: id, kind: TravellerKind.child, age: age);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Catalogue.load();
    await SampleData.load();
  });

  group('plan operations', () {
    test('a day can hold several activities', () {
      final p = PlanOps.addItem(_friends(), 3, PlanItem.of(_s('activity-3')));
      expect(p.days[3].items, hasLength(2));
      expect(p.dayCount, 4);
    });

    test('removing an activity keeps the day and the trip length', () {
      final p = _friends();
      final gone = PlanOps.removeItem(p, _item(p, 'activity-6').id);
      expect(gone.days[3].items, isEmpty);
      expect(gone.dayCount, 4);
      expect(gone.nights, 3);
      expect(gone.stays.single.nights, 3);
    });

    test('moving an item changes its day and slot, or parks it', () {
      final p = _friends();
      final zip = _item(p, 'activity-7');
      final moved = PlanOps.moveItem(
        p,
        zip.id,
        toDay: 3,
        slot: DaySlot.afternoon,
      );
      expect(PlanOps.dayOf(moved, zip.id), 3);
      expect(_item(moved, 'activity-7').slot, DaySlot.afternoon);
      expect(_item(moved, 'activity-7').who, zip.who);
      expect(moved.days[1].items.any((i) => i.id == zip.id), isFalse);

      final parked = PlanOps.moveItem(p, zip.id);
      expect(PlanOps.dayOf(parked, zip.id), isNull);
      expect(parked.unscheduled.map((i) => i.id), contains(zip.id));
      // And back onto a day.
      final back = PlanOps.moveItem(
        parked,
        zip.id,
        toDay: 0,
        slot: DaySlot.morning,
      );
      expect(back.unscheduled.any((i) => i.id == zip.id), isFalse);
      expect(PlanOps.dayOf(back, zip.id), 0);
    });

    test(
      'someone leaving comes off their activities; "everyone" stays everyone',
      () {
        final p = _friends();
        final smaller = PlanOps.setParty(p, p.party.remove('t_sam'));
        expect(_item(smaller, 'activity-7').who, {'t_tariro'});
        expect(_item(smaller, 'activity-9').who, isNull);
        expect(smaller.party.size, 4);
      },
    );

    test(
      'someone joining is on every "everyone" activity, not the named ones',
      () {
        final p = _friends();
        final bigger = PlanOps.setParty(p, p.party.add(_child('t_x', 9)));
        expect(
          _item(bigger, 'activity-9').participants(bigger.party),
          hasLength(6),
        );
        expect(
          _item(bigger, 'activity-7').participants(bigger.party),
          hasLength(2),
        );
      },
    );

    test(
      'ticking every traveller turns a named group back into "everyone"',
      () {
        final p = _friends();
        final all = PlanOps.normalizeWho(p.party.ids.toSet(), p.party);
        expect(all, isNull);
        expect(PlanOps.normalizeWho({'t_sam'}, p.party), {'t_sam'});
      },
    );

    test(
      'the number of rooms follows the party until it is changed by hand',
      () {
        final p = _friends(); // 5 adults, 3 rooms
        final three = PlanOps.setParty(p, p.party.remove('t_sam')); // 4 adults
        expect(three.stays.single.rooms, 2);
        final custom = PlanOps.updateStay(p, 0, (s) => s.copyWith(rooms: 5));
        expect(
          PlanOps.setParty(
            custom,
            custom.party.remove('t_sam'),
          ).stays.single.rooms,
          5,
        );
      },
    );

    test('adding a day adds a night and extends the stay', () {
      final p = PlanOps.addDay(_friends(), after: 1);
      expect(p.dayCount, 5);
      expect(p.nights, 4);
      expect(p.stays.single.nights, 4);
      expect(p.days[2].items, isEmpty);
      // The old Day 3 is now Day 4.
      expect(p.days[3].items.any((i) => i.service.id == 'day_trip-4'), isTrue);
    });

    test(
      'removing a day sends its activities to the tray and shortens the stay',
      () {
        final p = _friends();
        final gone = PlanOps.removeDay(p, 1);
        expect(gone.dayCount, 3);
        expect(gone.stays.single.nights, 2);
        expect(
          gone.unscheduled.map((i) => i.service.id),
          containsAll(['activity-7', 'activity-3', 'activity-9']),
        );
        // The last day can't be removed.
        final one = p.copyWith(days: [p.days.first], stays: const []);
        expect(PlanOps.removeDay(one, 0).dayCount, 1);
      },
    );

    test('clearing a day keeps it but parks its activities', () {
      final p = PlanOps.clearDay(_friends(), 1);
      expect(p.dayCount, 4);
      expect(p.days[1].items, isEmpty);
      expect(p.unscheduled, hasLength(1 + 3));
    });

    test('copying a day duplicates it with new ids', () {
      final p = _friends();
      final copy = PlanOps.copyDay(p, 1);
      expect(copy.dayCount, 5);
      expect(
        copy.days[2].items.map((i) => i.service.id),
        p.days[1].items.map((i) => i.service.id),
      );
      final ids = copy.allItems.map((i) => i.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      expect(
        copy.days[2].items.firstWhere((i) => i.service.id == 'activity-7').who,
        {'t_sam', 't_tariro'},
      );
    });

    test('one stay covers every night', () {
      final p = PlanOps.setStay(_friends(), _s('stay-3'));
      expect(p.stays.single.service.id, 'stay-3');
      expect(p.stays.single.nights, 3);
      expect(p.stays.single.rooms, 3);
    });
  });

  group('fit checks', () {
    test('a child is left off what they are too young for', () {
      final p = PlanOps.setParty(
        _friends(),
        _friends().party.add(_child('t_kid', 9)),
      );
      final who = PlanFit.defaultWho(p, _s('activity-7'))!; // zipline 12+
      expect(who, isNot(contains('t_kid')));
      expect(who, hasLength(5));
      // Something with no age limit is for everyone.
      expect(PlanFit.defaultWho(p, _s('activity-3')), isNull);
      // Adults only: everyone is eligible.
      expect(PlanFit.defaultWho(_friends(), _s('activity-7')), isNull);
    });

    test('a vehicle is chosen to seat the group', () {
      final s = _s('transport-3');
      for (final n in [1, 3, 5, 7]) {
        expect(PlanFit.defaultVehicle(s, n)!.capacity, greaterThanOrEqualTo(n));
      }
      expect(PlanFit.defaultVehicle(s, 30)!.capacity, 8);
    });

    test('a free slot fits; a busy one clashes with what is in it', () {
      final p = _friends();
      final free = PlanFit.tags(
        p,
        _s('activity-8'),
        day: 3,
        slot: DaySlot.evening,
      );
      expect(free.any((t) => t.kind == FitKind.fitsSlot), isTrue);
      expect(free.any((t) => t.isProblem), isFalse);

      // Canopy tour for everyone on Day 2 morning: zipline and walking tour are there.
      final busy = PlanFit.tags(
        p,
        _s('activity-6'),
        day: 1,
        slot: DaySlot.morning,
      );
      final clashes = busy
          .where((t) => t.kind == FitKind.clash)
          .map((t) => t.name);
      expect(
        clashes,
        containsAll([_s('activity-7').name, _s('activity-3').name]),
      );
      expect(busy.any((t) => t.isGood), isFalse);
    });

    test('a busy slot is free for the people who are not in it', () {
      final full = _friends();
      // Day 2 morning with only the zipline (Sam and Tariro).
      final p = PlanOps.removeItem(full, _item(full, 'activity-3').id);
      final walking = _s('activity-3');

      // Amanda, Priya and David are free: no clash.
      final others = PlanFit.tags(
        p,
        walking,
        day: 1,
        slot: DaySlot.morning,
        who: {'t_amanda', 't_priya', 't_david'},
        auto: false,
      );
      expect(others.any((t) => t.isProblem), isFalse);
      expect(others.any((t) => t.kind == FitKind.fitsSlot), isTrue);

      // Everyone includes Sam and Tariro, who are already zip-lining.
      final everyone = PlanFit.tags(p, walking, day: 1, slot: DaySlot.morning);
      expect(everyone.where((t) => t.kind == FitKind.clash), isNotEmpty);
    });

    test('a full-day trip says it fills the day', () {
      final p = _friends();
      final tags = PlanFit.tags(
        p,
        _s('day_trip-16'),
        day: 0,
        slot: DaySlot.fullDay,
      );
      expect(
        tags.any((t) => t.kind == FitKind.fillsDay || t.isProblem),
        isTrue,
      );
      // Day 4 has only a morning canopy tour, so the full-day trip clashes.
      final day4 = PlanFit.tags(
        p,
        _s('day_trip-16'),
        day: 3,
        slot: DaySlot.fullDay,
      );
      expect(day4.any((t) => t.kind == FitKind.clash), isTrue);
      final empty = PlanFit.tags(
        PlanOps.clearDay(p, 3),
        _s('day_trip-16'),
        day: 3,
        slot: DaySlot.fullDay,
      );
      expect(empty.first.kind, FitKind.fillsDay);
    });

    test('going over budget is flagged with the amount', () {
      final p = _friends().copyWith(budget: 4300.0); // plan is 4,261
      final tags = PlanFit.tags(
        p,
        _s('activity-2'),
        day: 3,
        slot: DaySlot.afternoon,
      );
      final over = tags.singleWhere((t) => t.kind == FitKind.overBudget);
      expect(over.a, closeTo(4261 + 5 * 150 - 4300, 0.001));
    });

    test('a group the activity cannot take is flagged', () {
      final p = PlanOps.setParty(
        _friends(),
        Party([
          ..._friends().party.travellers,
          _child('a', 30),
          _child('b', 30),
        ]),
      );
      final tags = PlanFit.tags(
        p,
        _s('activity-2'),
        day: 3,
        slot: DaySlot.afternoon,
      );
      final g = tags.singleWhere((t) => t.kind == FitKind.groupSize);
      expect(g.b, 6);
    });

    test('an under-age traveller is named when they are included anyway', () {
      final base = _friends();
      final p = PlanOps.setParty(base, base.party.add(_child('t_kid', 9)));
      final tags = PlanFit.tags(
        p,
        _s('activity-7'),
        day: 3,
        slot: DaySlot.afternoon,
        who: null,
        auto: false,
      );
      final t = tags.singleWhere((t) => t.kind == FitKind.underAge);
      expect(t.name, 't_kid');
      expect(t.a, 12);
    });

    test('something already in the trip is noted', () {
      final tags = PlanFit.tags(
        _friends(),
        _s('activity-7'),
        day: 3,
        slot: DaySlot.evening,
      );
      expect(tags.any((t) => t.kind == FitKind.alreadyInPlan), isTrue);
    });
  });

  group('plan controller', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      Get.reset();
    });

    Future<PlansController> store() async {
      final c = await PlansController.init(LocalPlanRepository());
      Get.put(c);
      return c;
    }

    test('adds several things to one day, and one undo takes them back', () {
      final c = PlanController(_friends(), saved: false);
      final before = c.plan;
      c.addItems(3, DaySlot.afternoon, [_s('activity-3'), _s('activity-9')]);
      expect(c.plan.days[3].items, hasLength(3));
      expect(c.canUndo, isTrue);

      c.undo();
      expect(identical(c.plan, before), isTrue);
      expect(c.canUndo, isFalse);
      expect(c.canRedo, isTrue);

      c.redo();
      expect(c.plan.days[3].items, hasLength(3));
    });

    test('a new edit ends redo', () {
      final c = PlanController(_friends(), saved: false);
      c.removeItem(_item(c.plan, 'activity-6').id);
      c.undo();
      expect(c.canRedo, isTrue);
      c.setDayNote(0, 'x');
      expect(c.canRedo, isFalse);
    });

    test('price and problems follow every edit', () {
      final c = PlanController(_friends(), saved: false);
      expect(c.quote.total, 4261);
      expect(c.issues, isEmpty);

      c.setWho(_item(c.plan, 'activity-9').id, {'t_amanda'});
      expect(c.quote.total, 4261 - 4 * 139);

      c.setWho(_item(c.plan, 'activity-9').id, <String>{});
      expect(c.hasErrors, isTrue);
      c.undo();
      expect(c.hasErrors, isFalse);
    });

    test(
      'changing the party reprices and drops people from their activities',
      () {
        final c = PlanController(_friends(), saved: false);
        c.setViewAs('t_sam');
        c.setParty(c.plan.party.remove('t_sam'));
        expect(c.plan.party.size, 4);
        expect(c.viewAs, isNull, reason: 'they left, so the view resets');
        expect(_item(c.plan, 'activity-7').who, {'t_tariro'});
        expect(c.quote.total, lessThan(4261));
      },
    );

    test('adding a child to a plan with a 12+ activity blocks booking', () {
      final c = PlanController(_friends(), saved: false);
      final kid = Traveller(
        id: 't_kid',
        name: 'Kid',
        kind: TravellerKind.child,
        age: 9,
      );
      c.setParty(c.plan.party.add(kid));
      // Zipline is named (Sam, Tariro), so the child is not on it: fine.
      expect(c.hasErrors, isFalse);
      // Put them on it, and it is an error with the reason.
      c.setWho(_item(c.plan, 'activity-7').id, {'t_sam', 't_kid'});
      final e = c.issues.singleWhere((i) => i.code == IssueCode.belowMinAge);
      expect(e.travellerId, 't_kid');
      expect(c.hasErrors, isTrue);
    });

    test('swapping keeps the day, the slot and who is going', () {
      final c = PlanController(_friends(), saved: false);
      final zip = _item(c.plan, 'activity-7');
      c.swapItem(zip.id, _s('activity-5')); // flying fox
      final swapped = c.plan.allItems.firstWhere((i) => i.id == zip.id);
      expect(swapped.service.id, 'activity-5');
      expect(swapped.who, zip.who);
      expect(swapped.slot, zip.slot);
      expect(PlanOps.dayOf(c.plan, zip.id), 1);
    });

    test('reset goes back to the first plan', () {
      final c = PlanController(_friends(), saved: false);
      c.addDay();
      c.removeItem(_item(c.plan, 'activity-6').id);
      expect(c.changed, isTrue);
      c.reset();
      expect(c.plan.dayCount, 4);
      expect(_item(c.plan, 'activity-6'), isNotNull);
    });

    test('a finished trip cannot be edited', () {
      final c = PlanController(_plan('sample-capetown-finished'), saved: false);
      expect(c.editable, isFalse);
      c.addDay();
      c.removeItem(c.plan.days.first.items.first.id);
      expect(c.plan.dayCount, 5);
      expect(c.canUndo, isFalse);
    });

    test(
      'edits to a saved plan are kept, edits to an unsaved plan are not',
      () async {
        final plans = await store();
        final saved = PlanController(
          _friends(),
        ); // a sample: already in the store
        expect(saved.isSaved, isTrue);
        saved.addItems(3, DaySlot.afternoon, [_s('activity-3')]);
        await Future<void>.delayed(Duration.zero);
        expect(plans.byId('sample-vf-friends')!.days[3].items, hasLength(2));
        final reloaded = await LocalPlanRepository().load();
        expect(
          reloaded.firstWhere((p) => p.id == 'sample-vf-friends').days[3].items,
          hasLength(2),
        );

        final draft = TanovaPlanner.build(
          destination: Catalogue.destinations.first,
          days: 3,
          party: Party.adults(2),
          budget: 5000,
        ).first.plan;
        final c = PlanController(draft);
        expect(c.isSaved, isFalse);
        c.addDay();
        expect(plans.byId(draft.id), isNull);

        await c.save();
        expect(plans.byId(draft.id)!.dayCount, 4);
        c.addDay();
        await Future<void>.delayed(Duration.zero);
        expect(plans.byId(draft.id)!.dayCount, 5);
      },
    );
  });

  group('Tanova options', () {
    Destination dest() => Catalogue.destinations.first;

    List<TanovaOption> build(
      Party party, {
      int days = 5,
      double budget = 100000,
    }) => TanovaPlanner.build(
      destination: dest(),
      days: days,
      party: party,
      budget: budget,
      start: DateTime(2027, 3, 1),
    );

    test(
      'five options, each a real editable plan starting on the chosen day',
      () {
        final options = build(Party.adults(2));
        expect(options, hasLength(5));
        for (final o in options) {
          expect(o.plan.dayCount, 5);
          expect(o.plan.nights, 4);
          expect(o.plan.startDate, DateTime(2027, 3, 1));
          expect(o.plan.stays.single.nights, 4);
          expect(o.plan.status, PlanStatus.draft);
        }
        expect(options.map((o) => o.plan.id).toSet(), hasLength(5));
      },
    );

    test('days hold more than one activity, and the options differ', () {
      final options = build(Party.adults(2), days: 6);
      final busiest = options.first.plan.days
          .map((d) => d.items.length)
          .reduce((a, b) => a > b ? a : b);
      expect(busiest, greaterThanOrEqualTo(2));
      final sets = {
        for (final o in options)
          (o.plan.allItems.map((i) => i.service.id).toList()..sort()).join(','),
      };
      expect(sets.length, greaterThan(2));
    });

    test('a relaxed option does less than an adventure one', () {
      final options = build(Party.adults(2), days: 6);
      final relaxed = options[3].plan.itemCount;
      final adventure = options[2].plan.itemCount;
      expect(relaxed, lessThan(adventure));
      final thrills = options[2].plan.allItems
          .where((i) => i.service.thrill != Thrill.easy)
          .length;
      final relaxedThrills = options[3].plan.allItems
          .where((i) => i.service.thrill != Thrill.easy)
          .length;
      expect(thrills, greaterThan(relaxedThrills));
    });

    test('generated plans never have errors, for adults or a family', () {
      final family = Party([
        ...Party.adults(2).travellers,
        _child('a', 9),
        _child('b', 5),
      ]);
      for (final party in [
        Party.adults(1),
        Party.adults(2),
        Party.adults(5),
        family,
      ]) {
        for (final days in [1, 2, 4, 7]) {
          for (final o in build(party, days: days)) {
            final errors = PlanValidator.validate(
              o.plan,
            ).where((i) => i.isError);
            expect(
              errors,
              isEmpty,
              reason: '${party.size} people, $days days, option ${o.number}',
            );
            final ids = o.plan.allItems.map((i) => i.service.id).toList();
            expect(ids.toSet(), hasLength(ids.length), reason: 'no repeats');
          }
        }
      }
    });

    test('options stay within the budget when they can', () {
      for (final o in build(Party.adults(2), days: 4, budget: 1500)) {
        expect(o.total, lessThanOrEqualTo(1500), reason: 'option ${o.number}');
      }
    });

    test('the arrival day is light and a one-day trip has no stay', () {
      final o = build(Party.adults(2), days: 4).first.plan;
      expect(o.days.first.items.length, lessThanOrEqualTo(1));
      final day = build(Party.adults(2), days: 1).first.plan;
      expect(day.stays, isEmpty);
      expect(day.nights, 0);
    });
  });
}
