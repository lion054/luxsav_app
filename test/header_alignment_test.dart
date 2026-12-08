import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/discover/country_screen.dart';
import 'package:luxsav_companion/modules/discover/destination_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<CurrencyController>(
      CurrencyController.init,
      permanent: true,
    );
    await Get.putAsync<SavedController>(SavedController.init, permanent: true);
    Get.put(
      ThemeController(themeModeType: ThemeModeType.light),
      permanent: true,
    );
  });

  tearDownAll(() => Get.reset());

  Future<void> pump(WidgetTester tester, Widget screen, ThemeData theme) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: theme, home: screen));
    await tester.pumpAndSettle();
  }

  for (final countryPage in [true, false]) {
    testWidgets(
      '${countryPage ? 'country' : 'destination'} title stays left when expanded and collapsed',
      (tester) async {
        final country = Catalogue.countries.first;
        final destination = Catalogue.destinations.first;
        final title = countryPage ? country.name : destination.name;
        for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
          await pump(
            tester,
            countryPage
                ? CountryScreen(country: country)
                : DestinationScreen(destination: destination),
            AppTheme.getThemeData.copyWith(platform: platform),
          );
          final titleFinder = find.descendant(
            of: find.byType(FlexibleSpaceBar),
            matching: find.text(title),
          );
          expect(tester.getTopLeft(titleFinder).dx, closeTo(64, 0.1));

          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -350),
          );
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(titleFinder).dx, closeTo(64, 0.1));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
    );
  }

  testWidgets(
    'compact bars keep left titles and right actions in both brands',
    (tester) async {
      for (final light in [true, false]) {
        Get.find<ThemeController>().isLightMode = light;
        for (final theme in [AppTheme.getThemeData, AppTheme.tanovaTheme]) {
          for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
            await pump(
              tester,
              Scaffold(
                body: CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      pinned: true,
                      titleSpacing: 0,
                      leading: IconButton(
                        key: const ValueKey('back'),
                        onPressed: () {},
                        icon: const Icon(Icons.arrow_back),
                      ),
                      title: const Text('Day out', key: ValueKey('title')),
                      actions: [
                        IconButton(
                          key: const ValueKey('share'),
                          onPressed: () {},
                          icon: const Icon(Icons.share),
                        ),
                      ],
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 1500)),
                  ],
                ),
              ),
              theme.copyWith(platform: platform),
            );
            final back = tester.getRect(find.byKey(const ValueKey('back')));
            final title = tester.getRect(find.byKey(const ValueKey('title')));
            final share = tester.getRect(find.byKey(const ValueKey('share')));
            expect(title.left, closeTo(56, 0.1));
            expect(back.center.dx, lessThan(title.left));
            expect(title.right, lessThan(share.left));
            expect(share.center.dx, greaterThan(342));
            expect(title.top, greaterThanOrEqualTo(59));
            expect(tester.takeException(), isNull);
          }
        }
      }
    },
  );
}
