import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/modules/tanova/tanova_day_trips_screen.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    await Get.putAsync<SavedController>(SavedController.init, permanent: true);
    await Get.putAsync<CurrencyController>(
      CurrencyController.init,
      permanent: true,
    );
  });

  Destination vf() =>
      Catalogue.destinations.firstWhere((d) => d.name == 'Victoria Falls');

  Future<void> show(
    WidgetTester tester, {
    List<ServiceItem> items = const [],
    VoidCallback? onSeeFullDay,
    bool meals = true,
  }) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.getThemeData,
        home: TanovaDayTripsScreen(
          destination: vf(),
          items: items,
          day: DateTime(2026, 10, 12),
          party: Party.adults(2),
          theme: DayTheme.dinnerDate,
          windowLabel: 'Evening 17:00 – 22:00',
          meals: meals
              ? Catalogue.restaurantsFor(vf().id).take(6).toList()
              : [],
          onSeeFullDay: onSeeFullDay,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('with only tables it says what was asked for and why', (
    tester,
  ) async {
    await show(tester);
    // The occasion, in the header and the bar.
    expect(find.text('Dinner date'), findsWidgets);
    expect(find.text('Victoria Falls'), findsWidgets);
    expect(find.text('Mon 12 Oct'), findsOneWidget);
    expect(find.text('Evening 17:00 – 22:00'), findsOneWidget);
    expect(find.textContaining('2 adults'), findsOneWidget);
    expect(find.textContaining('five hours or more'), findsOneWidget);
    expect(find.text('Try one of these tables instead'), findsOneWidget);
    expect(find.text('LUXSAV PICK'), findsWidgets);
    expect(find.text('No results'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the tables sit two to a row', (tester) async {
    await show(tester);
    final cards = find.text('LUXSAV PICK');
    expect(cards, findsAtLeastNWidgets(2));
    final a = tester.getTopLeft(cards.at(0));
    final b = tester.getTopLeft(cards.at(1));
    expect(b.dy, a.dy, reason: 'the second card is beside the first');
    expect(b.dx, greaterThan(a.dx));
  });

  testWidgets('it offers full-day trips, and taking the offer calls back', (
    tester,
  ) async {
    var taken = 0;
    await show(tester, onSeeFullDay: () => taken++);
    await tester.ensureVisible(find.text('See full-day trips'));
    await tester.tap(find.text('See full-day trips'));
    expect(taken, 1);
  });

  testWidgets('with no way to widen the search, it offers none', (
    tester,
  ) async {
    await show(tester);
    expect(find.text('See full-day trips'), findsNothing);
  });

  testWidgets('with trips it stays a list, tables above them', (tester) async {
    final trips = Catalogue.services(
      category: ServiceCategory.activity,
      destinationId: vf().id,
    ).take(3).toList();
    await show(tester, items: trips);
    expect(find.text('Where to eat'), findsOneWidget);
    expect(find.text('Day trips'), findsOneWidget);
    expect(find.text('Try one of these tables instead'), findsNothing);
    expect(find.text(trips.first.name), findsOneWidget);
  });

  testWidgets('with nothing at all it says so', (tester) async {
    await show(tester, meals: false);
    expect(find.text('No results'), findsNothing); // title wording is separate
    expect(find.text('Try one of these tables instead'), findsNothing);
    expect(find.byIcon(Icons.search_off), findsOneWidget);
  });
}
