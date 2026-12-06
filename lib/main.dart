import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/modules/booking/my_bookings_screen.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/services/push_service.dart';
import 'package:luxsav_companion/services/deep_links.dart';
import 'package:luxsav_companion/services/review_prompt.dart';
import 'package:luxsav_companion/config/app_config.dart';
import 'package:luxsav_companion/data/app_ready.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/luxsav_app.dart';
import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:luxsav_companion/services/crash_reports.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/services/wallet_pass_service.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() async {
  if (!AppConfig.crashReporting) return _start();
  // Crash reports are opt-in per build (a DSN is passed at build time). No
  // personal data is attached; traces and screenshots stay off.
  await SentryFlutter.init((o) {
    o.dsn = AppConfig.sentryDsn;
    o.environment = AppConfig.environment;
    o.sendDefaultPii = false;
    o.tracesSampleRate = 0;
    o.attachScreenshot = false;
  }, appRunner: _start);
}

Future<void> _start() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AnalyticsService.init();
  // Crashes in store builds reach LuxSav's Firebase (Crashlytics).
  await CrashReports.start();
  _registerFontLicenses();
  // Live: real tsokaportal data via luxsav.com. Empty would use the bundled
  // sample data everywhere (design builds), see TsokaTripService.isLive.
  TsokaTripService.baseUrl = AppConfig.apiBase;
  unawaited(WalletPassService.refresh());
  // Links into the app: the payment page handing the traveller back
  // (luxsav://booking), shared trips and shared listings.
  unawaited(DeepLinks.start());
  unawaited(ReviewPrompt.noteLaunch());
  // Booking news from LuxSav (needs Firebase, started with analytics above).
  // Tapping one opens what it is about: tickets for the trip, bookings
  // for payments and reviews.
  PushService.onOpen = (data) => Get.to(
    () => data['kind'] == 'trip'
        ? const WalletScreen()
        : const MyBookingsScreen(),
  );
  unawaited(PushService.start());

  // Language and theme first: they don't need the catalogue, and the screen
  // shown when there is no connection does.
  await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
  await Get.putAsync<ThemeController>(
    () => ThemeController.init(),
    permanent: true,
  );
  // The account is read from the phone, so the welcome and sign-in screens
  // open at once. Everything that reads the catalogue starts in AppReady.
  Get.put(ShellController(), permanent: true);
  await Get.putAsync<AccountController>(
    AccountController.init,
    permanent: true,
  );
  unawaited(AppReady.begin());

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]).then((_) => runApp(const LuxSavApp()));
}

/// The bundled brand fonts are under the SIL Open Font License, which asks that
/// the licence ships with them. This makes them appear on the licences page.
void _registerFontLicenses() {
  const fonts = {'Cormorant Garamond': 'CormorantGaramond', 'Inter': 'Inter'};
  LicenseRegistry.addLicense(() async* {
    for (final entry in fonts.entries) {
      final text = await rootBundle.loadString(
        'assets/fonts/licenses/${entry.value}-OFL.txt',
      );
      yield LicenseEntryWithLineBreaks([entry.key], text);
    }
  });
}
