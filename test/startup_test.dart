import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/common/common.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/luxsav_app.dart';
import 'package:luxsav_companion/routes/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runs the same start-up as main() and renders the first screens, so a
/// crash that would leave a device on the launch screen fails here instead.
void main() {
  testWidgets('app starts', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      await Catalogue.load();
      await SampleData.load();
      await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
      await Get.putAsync<ThemeController>(
        ThemeController.init,
        permanent: true,
      );
      await Get.putAsync<SavedController>(
        SavedController.init,
        permanent: true,
      );
      await Get.putAsync<CurrencyController>(
        CurrencyController.init,
        permanent: true,
      );
      await Get.putAsync<PlansController>(
        PlansController.init,
        permanent: true,
      );
      await Get.putAsync<TravellersController>(
        TravellersController.init,
        permanent: true,
      );
    });
    Get.put(ShellController(), permanent: true);
    Get.put(AccountController(), permanent: true);

    expect(Catalogue.destinations, isNotEmpty);
    expect(Get.find<PlansController>().plans, isNotEmpty);

    await tester.pumpWidget(const LuxSavApp());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    navigatorKey.currentState!.pushNamed(RoutesName.home);
    await tester.pump(const Duration(seconds: 1));
    for (final tab in ShellTab.values) {
      Get.find<ShellController>().select(tab);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull, reason: '$tab');
    }
  });
}
