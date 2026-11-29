import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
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

  group('Handpicked for you', () {
    final day = DateTime(2026, 9, 20);

    test('is at most ten stay packages', () {
      final picks = Catalogue.packagesFor({}, day: day);
      expect(picks, isNotEmpty);
      expect(picks.length, lessThanOrEqualTo(10));
      expect(picks.every((s) => s.category == ServiceCategory.package), isTrue);
      expect(picks.map((s) => s.id).toSet().length, picks.length);
    });

    test('stays the same all day, and is not just the catalogue order', () {
      final a = Catalogue.packagesFor({}, day: day);
      final later = Catalogue.packagesFor({}, day: DateTime(2026, 9, 20, 22));
      expect(later.map((s) => s.id), a.map((s) => s.id));

      final all = Catalogue.services(category: ServiceCategory.package);
      if (all.length > 10) {
        final other = Catalogue.packagesFor({}, day: DateTime(2026, 9, 21));
        expect(
          other.map((s) => s.id),
          isNot(a.map((s) => s.id)),
          reason: 'a new day, a new ten',
        );
      }
    });

    test('what they love comes first', () {
      final safari = Catalogue.packagesFor({'safari'}, day: day);
      final pattern = RegExp(
        Catalogue.interestWords['safari']!,
        caseSensitive: false,
      );
      bool matches(ServiceItem s) =>
          pattern.hasMatch('${s.name} ${s.type} ${s.description}');
      final hits = safari.where(matches).length;
      final firstMisses = safari.indexWhere((s) => !matches(s));
      if (hits > 0 && firstMisses >= 0) {
        expect(
          safari.sublist(firstMisses).any(matches),
          isFalse,
          reason: 'every match sits ahead of every miss',
        );
      }
    });
  });

  testWidgets('a package card shows where, how long, and what it costs', (
    tester,
  ) async {
    final item = Catalogue.services(category: ServiceCategory.package).first;
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.getThemeData,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: PackageCard(item: item),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(item.name), findsOneWidget);
    expect(find.textContaining(item.destination.name), findsWidgets);
    expect(find.text('FROM'), findsOneWidget);
    expect(
      find.textContaining(ServiceLabels.money(item.price), findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a package card holds up at large text on a small phone', (
    tester,
  ) async {
    final item = Catalogue.services(category: ServiceCategory.package).first;
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 900),
          textScaler: TextScaler.linear(2.0),
        ),
        child: GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PackageCard(item: item),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
