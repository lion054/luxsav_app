import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/modules/today/restaurant_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A place OpenStreetMap knows, as the portal sends it.
Map<String, dynamic> _osm({Map<String, dynamic> extra = const {}}) => {
  'id': -17794934917,
  'name': "Lola's Tapas",
  'cuisine': 'African, Spanish',
  'opens': '08:00',
  'closes': '22:00',
  'hours': '08:00–22:00',
  'hours_by_day': {
    'mon': '08:00-22:00',
    'tue': '08:00-22:00',
    'wed': '08:00-22:00',
    'thu': '08:00-22:00',
    'fri': '08:00-22:00',
    'sat': '08:00-22:00',
    'sun': null,
  },
  'phone': '+263 213 284 2994',
  'whatsapp': '+263 77 123 4567',
  'email': 'eat@lolas.example',
  'url': 'lolas.example',
  'menu_url': 'https://lolas.example/menu',
  'lat': -17.93,
  'lng': 25.83,
  'delivery': true,
  'outdoor': true,
  'dietary': ['Vegetarian'],
  'gallery': <String>[],
  'menu_images': <String>[],
  'menu': <Map<String, dynamic>>[],
  'source': 'openstreetmap',
  ...extra,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
  });

  Future<void> boot() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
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
    await Get.putAsync<PlansController>(PlansController.init, permanent: true);
    Get.put(ShellController(), permanent: true);
    Get.put(AccountController(), permanent: true);
  }

  Destination vfOf() => Catalogue.destinations.firstWhere(
    (d) => d.name.contains('Victoria'),
    orElse: () => Catalogue.destinations.first,
  );

  group('the model', () {
    test('reads what OpenStreetMap gives, and says where it came from', () {
      final r = Restaurant.fromJson(_osm(), 6);
      expect(r.isOpenData, isTrue);
      expect(r.phone, '+263 213 284 2994');
      expect(r.menuUrl, 'https://lolas.example/menu');
      expect(r.hoursByDay!['sun'], isNull);
      expect(r.opensOn(DateTime(2026, 12, 13)), isFalse, reason: 'a Sunday');
      expect(r.hoursOn(DateTime(2026, 12, 14)), '08:00-22:00');
      expect(r.asStop.locationApprox, isFalse, reason: 'its own position');
      expect(r.asStop.id, 'restaurant:-17794934917');
    });

    test('survives being kept on the phone and read back', () {
      final r = Restaurant.fromJson(_osm(), 6);
      final back = Restaurant.fromJson(r.toJson(), 6);
      expect(back.hoursByDay, r.hoursByDay);
      expect(back.source, 'openstreetmap');
      expect(back.whatsapp, r.whatsapp);
    });

    test('a company restaurant without a source is its own', () {
      final r = Restaurant.fromJson({'id': 4, 'name': 'Lorries'}, 6);
      expect(r.isOpenData, isFalse);
      expect(r.photos, isEmpty);
    });

    test('open and closed follow that day\'s hours', () {
      final r = Restaurant.fromJson(_osm(), 6);
      expect(RestaurantText.isOpen(r, DateTime(2026, 12, 14, 9)), isTrue);
      expect(RestaurantText.isOpen(r, DateTime(2026, 12, 14, 23)), isFalse);
      expect(RestaurantText.isOpen(r, DateTime(2026, 12, 13, 12)), isFalse);
    });
  });

  group('delivery apps', () {
    setUp(boot);

    test('only where they deliver', () {
      final za = Catalogue.destinations
          .where((d) => d.country == 'South Africa')
          .firstOrNull;
      final zw = Catalogue.destinations
          .where((d) => d.country == 'Zimbabwe')
          .firstOrNull;
      if (zw != null) {
        expect(OrderIn.links(Restaurant.fromJson(_osm(), zw.id)), isEmpty);
      }
      if (za != null) {
        final links = OrderIn.links(Restaurant.fromJson(_osm(), za.id));
        expect(links.map((l) => l.$2.host), ['www.ubereats.com']);
      }
    });
  });

  group('the page', () {
    setUp(boot);

    Future<void> open(WidgetTester tester, Restaurant r) async {
      tester.view.physicalSize = const Size(1000, 4200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: RestaurantScreen(
            restaurant: r,
            placeNow: DateTime(2026, 12, 14, 9),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows every way to reach it, the menu note and the week', (
      tester,
    ) async {
      final r = Restaurant.fromJson(_osm(), vfOf().id);
      await open(tester, r);
      for (final word in ['Call', 'WhatsApp', 'Email', 'Website']) {
        expect(find.text(word), findsOneWidget, reason: word);
      }
      expect(find.text('See the menu online'), findsOneWidget);
      expect(
        find.textContaining('Menus and prices may have changed'),
        findsOneWidget,
      );
      expect(find.text('Closed'), findsOneWidget, reason: 'Sunday');
      expect(find.textContaining('OpenStreetMap contributors'), findsOneWidget);
      expect(find.text('ADD TO TRIP'), findsOneWidget);
      expect(find.text('LUXSAV PICK'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a restaurant with nothing but a name still reads well', (
      tester,
    ) async {
      final r = Restaurant.fromJson({'id': 9, 'name': 'Quiet Place'}, vfOf().id);
      await open(tester, r);
      expect(find.text('Quiet Place'), findsOneWidget);
      expect(find.textContaining('No menu to show yet'), findsOneWidget);
      expect(find.textContaining('Hours not known'), findsOneWidget);
      expect(find.text('Call'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a company menu is listed by course with prices', (
      tester,
    ) async {
      final r = Restaurant.fromJson({
        'id': 5,
        'name': 'Partner Table',
        'is_partner': true,
        'menu': [
          {'name': 'Bream', 'course': 'main', 'price': 24},
          {'name': 'Malva pudding', 'course': 'dessert', 'price': 8},
        ],
      }, vfOf().id);
      await open(tester, r);
      expect(find.text('LUXSAV PICK'), findsOneWidget);
      expect(find.text('MAINS'), findsOneWidget);
      expect(find.text('Bream'), findsOneWidget);
      expect(find.text('\$24.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
