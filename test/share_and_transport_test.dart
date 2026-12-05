import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/plan_repository.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/package_itinerary.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/services/trip_pdf.dart';
import 'package:luxsav_companion/services/trip_share.dart';
import 'package:luxsav_companion/widgets/lux_pickers.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// An in-memory plan store, so the controller can be tested with no phone.
class _MemoryRepository implements PlanRepository {
  _MemoryRepository(this.plans);

  final List<TripPlan> plans;

  @override
  Future<List<TripPlan>> load() async => [...plans];

  @override
  Future<void> save(TripPlan plan) async {}

  @override
  Future<void> delete(String id) async {}

  @override
  Future<void> clear() async {}
}

Destination get _victoriaFalls =>
    Catalogue.destinations.firstWhere((d) => d.name == 'Victoria Falls');

/// A three-day Victoria Falls plan for two adults and a child, with a stay.
TripPlan _trip({int days = 3}) {
  final party = Party([
    const Traveller(id: 't1', name: 'Sam', isLead: true),
    const Traveller(id: 't2', name: 'Tariro'),
    const Traveller(id: 't3', name: 'Leo', kind: TravellerKind.child, age: 9),
  ]);
  return TanovaPlanner.build(
    destination: _victoriaFalls,
    days: days,
    party: party,
    budget: 20000,
    start: DateTime(2026, 11, 5),
  ).first.plan;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await SampleData.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    await Get.putAsync<CurrencyController>(
      CurrencyController.init,
      permanent: true,
    );
  });

  group('transport on a trip', () {
    test(
      'has three kinds: simple transfers, with a driver, and self-drive',
      () {
        final modes = {
          for (final s in Catalogue.services(
            category: ServiceCategory.transport,
            destinationId: _victoriaFalls.id,
          ))
            s.subtype: s.transportMode,
        };
        expect(modes['some_transfers'], TransportMode.transfer);
        expect(modes['chauffeured_car'], TransportMode.withDriver);
        expect(modes['car_hire'], TransportMode.selfDrive);
      },
    );

    test(
      'Tanova builds every multi-day option with a way of getting about',
      () {
        final options = TanovaPlanner.build(
          destination: _victoriaFalls,
          days: 4,
          party: Party.adults(2),
          budget: 50000,
        );
        for (final o in options) {
          expect(o.plan.transports, isNotEmpty, reason: 'package ${o.number}');
        }
        final modes = {for (final o in options) o.plan.transports.first.mode};
        expect(
          modes.length,
          greaterThan(1),
          reason: 'the styles suggest different ways of getting about',
        );
      },
    );

    test('a day trip has no transport section', () {
      final options = TanovaPlanner.build(
        destination: _victoriaFalls,
        days: 1,
        party: Party.adults(2),
        budget: 5000,
      );
      expect(options.every((o) => o.plan.transports.isEmpty), isTrue);
    });

    test('a car is priced per day with its vehicle, transfers per trip', () {
      final plan = _trip(days: 4);
      final driver = Catalogue.services(
        category: ServiceCategory.transport,
        destinationId: _victoriaFalls.id,
      ).firstWhere((s) => s.subtype == 'chauffeured_car');
      final suv = driver.vehicles.firstWhere((v) => v.name == 'SUV');
      final withCar = PlanOps.setTransport(
        plan.copyWith(transports: const []),
        driver,
        vehicle: suv,
        days: 3,
      );
      expect(withCar.transports.single.cost, (driver.price + suv.extra) * 3);

      final transfers = Catalogue.services(
        category: ServiceCategory.transport,
        destinationId: _victoriaFalls.id,
      ).firstWhere((s) => s.subtype == 'some_transfers');
      final withTransfers = PlanOps.setTransport(
        plan.copyWith(transports: const []),
        transfers,
        trips: 4,
      );
      expect(
        withTransfers.transports.single.cost,
        (transfers.pricePerTrip ?? transfers.price) * 4,
      );
      final quote = PricingService.current.quote(withTransfers);
      expect(
        quote.byKind(QuoteKind.transport),
        withTransfers.transports.single.cost,
      );
    });

    test('the smallest vehicle that seats the party is the default', () {
      final plan = _trip(); // three travellers
      final driver = Catalogue.services(
        category: ServiceCategory.transport,
        destinationId: _victoriaFalls.id,
      ).firstWhere((s) => s.subtype == 'chauffeured_car');
      final next = PlanOps.setTransport(plan, driver);
      expect(next.transports.single.vehicle!.name, 'Sedan');
      final bigger = PlanOps.setParty(next, Party.adults(5));
      expect(
        bigger.transports.single.vehicle!.capacity,
        greaterThanOrEqualTo(5),
        reason: 'a bigger party gets a vehicle that seats them',
      );
    });

    test(
      'a car that covers the whole trip keeps covering it as days change',
      () {
        final plan = PlanOps.setTransport(
          _trip(days: 3),
          Catalogue.services(
            category: ServiceCategory.transport,
            destinationId: _victoriaFalls.id,
          ).firstWhere((s) => s.subtype == 'car_hire'),
        );
        expect(plan.transports.single.days, 3);
        expect(PlanOps.addDay(plan).transports.single.days, 4);
        expect(PlanOps.removeDay(plan, 2).transports.single.days, 2);
      },
    );

    test('when over budget, Tanova drops to a lighter way of getting about', () {
      final plan = PlanOps.setTransport(
        _trip(days: 4).copyWith(budget: 1.0),
        Catalogue.services(
          category: ServiceCategory.transport,
          destinationId: _victoriaFalls.id,
        ).firstWhere((s) => s.subtype == 'chauffeured_car'),
      );
      final trimmed = PlanOps.trimToBudget(plan, cheaperStay: true);
      expect(
        trimmed.transports.isEmpty ||
            trimmed.transports.first.mode == TransportMode.transfer,
        isTrue,
      );
      // The editor's own trim leaves the traveller's choice of transport alone.
      expect(PlanOps.trimToBudget(plan).transports, hasLength(1));
    });

    test('transport survives saving and reading a plan', () {
      final plan = PlanOps.setTransport(
        _trip(),
        Catalogue.services(
          category: ServiceCategory.transport,
          destinationId: _victoriaFalls.id,
        ).firstWhere((s) => s.subtype == 'chauffeured_car'),
        days: 2,
      );
      final back = TripPlan.fromJson(
        jsonDecode(jsonEncode(plan.toJson())) as Map<String, dynamic>,
      );
      expect(
        back.transports.single.service.id,
        plan.transports.single.service.id,
      );
      expect(back.transports.single.days, 2);
      expect(back.transports.single.vehicle, plan.transports.single.vehicle);
    });
  });

  group('sharing a trip', () {
    test('a trip link carries the trip after the "#" and comes back', () {
      final plan = _trip();
      final link = TripShare.link(plan);
      expect(link, startsWith('https://luxsav.com/t#'));
      expect(Uri.parse(link).path, '/t', reason: 'the server sees no trip');
      final back = TripShare.decode('Our trip · 5 Nov\n$link')!;
      expect(back.title, plan.title);
      expect(
        [for (final i in back.allItems) i.service.id],
        [for (final i in plan.allItems) i.service.id],
      );
      // An older code still reads.
      expect(TripShare.decode(TripShare.encode(plan))?.title, plan.title);
    });

    test('a trip comes back from its code as a new draft', () {
      final plan = PlanOps.setTransport(
        _trip(),
        Catalogue.services(
          category: ServiceCategory.transport,
          destinationId: _victoriaFalls.id,
        ).firstWhere((s) => s.subtype == 'chauffeured_car'),
      ).copyWith(status: PlanStatus.booked, bookingRef: 'LX-SECRET');
      final code = TripShare.encode(plan);
      expect(code, startsWith(TripShare.prefix));

      final back = TripShare.decode(code)!;
      expect(back.id, isNot(plan.id), reason: 'the friend gets their own copy');
      expect(back.status, PlanStatus.draft);
      expect(
        back.bookingRef,
        isNull,
        reason: 'a booking reference stays private',
      );
      expect(back.title, plan.title);
      expect(back.destination.id, plan.destination.id);
      expect(back.startDate, plan.startDate);
      expect(back.dayCount, plan.dayCount);
      expect(
        [for (final i in back.allItems) i.service.id],
        [for (final i in plan.allItems) i.service.id],
      );
      expect(
        back.stays.map((s) => s.service.id),
        plan.stays.map((s) => s.service.id),
      );
      expect(back.transports.single.mode, TransportMode.withDriver);
      expect(back.party.size, plan.party.size);
      expect(back.party.children, 1);
      expect(back.party.travellers[2].age, 9);
    });

    test('who is going on each activity is kept', () {
      final base = _trip();
      final item = base.days[1].items.first;
      final plan = PlanOps.updateItem(
        base,
        item.id,
        (i) => i.copyWith(who: {'t1', 'Not-there'}, note: 'Meet at the bridge'),
      );
      final back = TripShare.decode(TripShare.encode(plan))!;
      final same = back.days[1].items.first;
      expect(same.who, {'t1'});
      expect(same.note, 'Meet at the bridge');
    });

    test('the code holds first names only, never a booking reference', () {
      final plan = _trip().copyWith(bookingRef: 'LX-SECRET-123');
      final party = Party([
        const Traveller(id: 't1', name: 'Sam Moyo', isLead: true),
        const Traveller(id: 't2', name: 'Tariro Ncube', relation: 'Partner'),
      ]);
      final code = TripShare.encode(PlanOps.setParty(plan, party));
      final json = utf8.decode(
        gzip.decode(
          base64Url.decode(
            code
                .substring(TripShare.prefix.length)
                .padRight(
                  ((code.length - TripShare.prefix.length) + 3) ~/ 4 * 4,
                  '=',
                ),
          ),
        ),
      );
      expect(json, contains('Sam'));
      expect(json, isNot(contains('Moyo')));
      expect(json, isNot(contains('Partner')));
      expect(json, isNot(contains('LX-SECRET')));
    });

    test('text that is not a trip code is not imported', () {
      expect(TripShare.decode('hello'), isNull);
      expect(TripShare.decode('luxsav://trip/not-a-real-code'), isNull);
      expect(TripShare.decode(''), isNull);
    });

    test('a pasted code with words around it still imports', () {
      final code = TripShare.encode(_trip());
      expect(
        TripShare.decode('Join my trip!\n$code  see you there'),
        isNotNull,
      );
    });

    test('a week-long trip fits in a QR code', () {
      final plan = TanovaPlanner.build(
        destination: _victoriaFalls,
        days: 7,
        party: Party.adults(4),
        budget: 90000,
      ).first.plan;
      expect(TripShare.encode(plan).length, lessThan(TripShare.maxQrLength));
    });

    test('the sample trips all fit in a QR code', () {
      for (final j in SampleData.planJson) {
        final plan = TripPlan.fromJson(j, known: SampleData.travellers);
        expect(
          TripShare.encode(plan).length,
          lessThan(TripShare.maxQrLength),
          reason: plan.title,
        );
      }
    });

    test('the PDF is built, offline, with the QR and every day', () async {
      final plan = PlanOps.setTransport(
        _trip(),
        Catalogue.services(
          category: ServiceCategory.transport,
          destinationId: _victoriaFalls.id,
        ).firstWhere((s) => s.subtype == 'car_hire'),
      );
      final bytes = await TripPdf.build(plan);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(20000));
    });
  });

  group('drafts and trips', () {
    test('drafts are kept apart from booked and finished trips', () async {
      // Upcoming dates, so neither counts as finished whatever day this runs.
      final soon = DateTime.now().add(const Duration(days: 60));
      final draft = _trip().copyWith(startDate: soon);
      final booked = _trip().copyWith(
        status: PlanStatus.booked,
        startDate: soon,
      );
      final done = _trip().copyWith(
        status: PlanStatus.finished,
        startDate: DateTime(2020, 1, 1),
      );
      final store = await PlansController.init(
        _MemoryRepository([draft, booked, done]),
      );
      expect(store.drafts.map((p) => p.id), [draft.id]);
      expect(store.trips.map((p) => p.id), containsAll([booked.id, done.id]));
      expect(store.trips.any((p) => p.id == draft.id), isFalse);
      expect(store.upcomingTrips.map((p) => p.id), [booked.id]);
    });

    test('the sample draft is not among the trips', () async {
      final store = await PlansController.init(
        _MemoryRepository([
          for (final j in SampleData.planJson)
            TripPlan.fromJson(j, known: SampleData.travellers),
        ]),
      );
      expect(store.drafts.map((p) => p.id), contains('sample-singapore-draft'));
      expect(
        store.trips.map((p) => p.id),
        isNot(contains('sample-singapore-draft')),
      );
    });
  });

  group('notifications', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test(
      'the same event is added once, and reading clears the count',
      () async {
        final c = NotificationsController();
        await c.welcome();
        await c.welcome();
        expect(c.items, hasLength(1));
        expect(c.unread, 1);
        await c.markAllRead();
        expect(c.unread, 0);
        await c.remove(c.items.single.id);
        expect(c.items, isEmpty);
      },
    );

    test(
      'a booked trip that is close gets a reminder, a draft does not',
      () async {
        final c = NotificationsController();
        final today = DateTime(2026, 11, 3);
        final soon = _trip().copyWith(
          status: PlanStatus.booked,
          startDate: DateTime(2026, 11, 5),
        );
        final draft = _trip().copyWith(startDate: DateTime(2026, 11, 5));
        final far = _trip().copyWith(
          status: PlanStatus.booked,
          startDate: DateTime(2027, 3, 1),
        );
        await c.syncTrips([soon, draft, far], now: today);
        expect(c.items.map((n) => n.planId), [soon.id]);
        await c.syncTrips([soon], now: today);
        expect(c.items, hasLength(1), reason: 'not added twice');
      },
    );

    test('notifications survive a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final first = await NotificationsController.init();
      await first.welcome();
      final second = await NotificationsController.init();
      expect(second.items.single.id, 'welcome');
    });
  });

  group('packages', () {
    test('every package is full board, with a timed itinerary', () {
      final packages = Catalogue.services(category: ServiceCategory.package);
      expect(packages, isNotEmpty);
      for (final p in packages) {
        expect(p.board, BoardBasis.fullBoard, reason: p.name);
        expect(p.packageNights, isNotNull, reason: p.name);
        expect(p.itinerary, isNotEmpty, reason: p.name);
        expect(
          p.itinerary.length,
          greaterThanOrEqualTo(p.packageNights!),
          reason: '${p.name}: a day for each night',
        );
        for (final day in p.itinerary) {
          final times = [for (final s in day.stops) s.atMinutes];
          expect(times, [...times]..sort(), reason: '${p.name} day ${day.day}');
        }
      }
    });

    test('a step that names an activity points at one that exists', () {
      for (final p in Catalogue.services(category: ServiceCategory.package)) {
        for (final d in p.itinerary) {
          for (final s in d.stops) {
            if (s.serviceId != null) {
              expect(
                Catalogue.service(s.serviceId!),
                isNotNull,
                reason: s.title,
              );
            }
          }
        }
      }
    });

    testWidgets('the package page shows each step with its time', (
      tester,
    ) async {
      final pkg = Catalogue.services(
        category: ServiceCategory.package,
      ).firstWhere((s) => s.id == 'package-463');
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData,
          home: Scaffold(
            body: SingleChildScrollView(child: PackageItinerary(item: pkg)),
          ),
        ),
      );
      expect(find.text('Itinerary'), findsOneWidget);
      expect(find.text('11:00'), findsOneWidget);
      expect(find.text('Airport pickup'), findsOneWidget);
      expect(find.text('DAY 1'), findsOneWidget);
      expect(find.text('DAY 2'), findsOneWidget);
      expect(find.textContaining('Full board'), findsWidgets);
    });
  });

  group('the date picker', () {
    Future<void> open(
      WidgetTester tester,
      Future<void> Function(BuildContext) show,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => show(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('a range: first day, last day, then confirm', (tester) async {
      DateTimeRange? result;
      final first = DateTime.now().add(const Duration(days: 1));
      await open(tester, (context) async {
        result = await LuxDatePicker.pickRange(
          context,
          first: first,
          last: first.add(const Duration(days: 200)),
        );
      });
      expect(find.text('Choose dates'), findsOneWidget);
      // Confirm is not available until both ends are chosen.
      await _tapButton(tester, 'CONFIRM DATES');
      expect(result, isNull);

      final d = first.add(const Duration(days: 2));
      await tester.tap(
        find.bySemanticsLabel(RegExp('^${_weekday(d)} ${d.day} ')).first,
      );
      await tester.pump();
      final e = first.add(const Duration(days: 5));
      await tester.tap(
        find.bySemanticsLabel(RegExp('^${_weekday(e)} ${e.day} ')).first,
      );
      await tester.pump();
      expect(find.text('4 days · 3 nights'), findsOneWidget);
      await _tapButton(tester, 'CONFIRM DATES');
      expect(result, isNotNull);
      expect(result!.end.difference(result!.start).inDays, 3);
    });

    testWidgets('a night count shortcut fills in the last day', (tester) async {
      DateTimeRange? result;
      final first = DateTime.now().add(const Duration(days: 1));
      await open(tester, (context) async {
        result = await LuxDatePicker.pickRange(
          context,
          first: first,
          last: first.add(const Duration(days: 200)),
        );
      });
      final d = first.add(const Duration(days: 1));
      await tester.tap(
        find.bySemanticsLabel(RegExp('^${_weekday(d)} ${d.day} ')).first,
      );
      await tester.pump();
      await tester.tap(find.text('5 nights'));
      await tester.pump();
      await _tapButton(tester, 'CONFIRM DATES');
      expect(result!.end.difference(result!.start).inDays, 5);
    });

    testWidgets('days before the first allowed day cannot be chosen', (
      tester,
    ) async {
      DateTime? result;
      final first = DateTime.now().add(const Duration(days: 3));
      await open(tester, (context) async {
        result = await LuxDatePicker.pickDay(
          context,
          first: first,
          last: first.add(const Duration(days: 100)),
        );
      });
      final past = first.subtract(const Duration(days: 1));
      await tester.tap(
        find.bySemanticsLabel(RegExp('^${_weekday(past)} ${past.day} ')).first,
      );
      await tester.pump();
      await _tapButton(tester, 'CONFIRM DAY');
      expect(result, isNull, reason: 'nothing was chosen');
    });

    testWidgets('the time picker returns minutes after midnight', (
      tester,
    ) async {
      int? result;
      await open(tester, (context) async {
        result = await LuxTimePicker.show(context, initialMinutes: 9 * 60 + 30);
      });
      expect(find.text('Choose a time'), findsOneWidget);
      await tester.tap(find.textContaining('Midday'));
      await tester.pumpAndSettle();
      await _tapButton(tester, 'CONFIRM TIME');
      expect(result, 12 * 60);
    });
  });
}

/// CommonButton clicks 280 ms after the tap, so wait it out.
Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

String _weekday(DateTime d) => const [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
][d.weekday - 1];
