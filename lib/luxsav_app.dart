import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/app_status.dart';
import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/common/common.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/startup/catalogue_gate.dart';
import 'package:luxsav_companion/modules/onboarding/launch_gate.dart';
import 'package:luxsav_companion/routes/routes.dart';
// Fleet rental is not wired in yet: its screens don't compile.
// import 'package:luxsav_companion/routes/fleet_routes.dart';
import 'package:luxsav_companion/widgets/home_return.dart';

import 'l10n/app_localization.dart';

class LuxSavApp extends StatefulWidget {
  const LuxSavApp({super.key});

  @override
  State<LuxSavApp> createState() => _LuxSavAppState();
}

class _LuxSavAppState extends State<LuxSavApp> {
  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeController>(
      builder: (_) {
        final ThemeData theme = AppTheme.getThemeData;
        return GetBuilder<Loc>(
          builder: (locController) {
            return GetMaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: const [
                Locale('en'), // English
                Locale('fr'), // French
                Locale('ar'), // Arabic
              ],
              navigatorKey: navigatorKey,
              navigatorObservers: [
                ...AnalyticsService.observers,
                HomeReturn.observer,
              ],
              locale: locController.locale,
              title: 'LuxSav',
              debugShowCheckedModeBanner: false,
              // Pages slide in from the side and follow the finger back, on
              // both platforms: the motion people know from the best apps.
              defaultTransition: Transition.cupertino,
              transitionDuration: const Duration(milliseconds: 340),
              theme: theme,
              routes: _buildRoutes(),
              builder: (BuildContext context, Widget? child) {
                _setFirstTimeSomeData(context, theme);
                return Directionality(
                  textDirection: locController.locale.languageCode == 'ar'
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  child: MediaQuery(
                    key: ValueKey(
                      'languageCode ${locController.locale.languageCode}',
                    ),
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(
                        MediaQuery.of(context).size.width > 360
                            ? 1.0
                            : MediaQuery.of(context).size.width >= 340
                            ? 0.9
                            : 0.8,
                      ),
                    ),
                    child: AppStatus(
                      child: HomeReturnLayer(child: child ?? const SizedBox()),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // when this application open every time on that time we check and update some theme data
  void _setFirstTimeSomeData(BuildContext context, ThemeData theme) {
    _setStatusBarNavigationBarTheme(theme);
    //we call some theme basic data set in app like color, font, theme mode, language
    Get.find<ThemeController>().checkAndSetThemeMode(
      MediaQuery.of(context).platformBrightness,
    );
  }

  void _setStatusBarNavigationBarTheme(ThemeData themeData) {
    final brightness = !kIsWeb && Platform.isAndroid
        ? themeData.brightness == Brightness.light
              ? Brightness.dark
              : Brightness.light
        : themeData.brightness;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: brightness,
        statusBarBrightness: brightness,
        systemNavigationBarColor: themeData.colorScheme.surface,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: brightness,
      ),
    );
  }

  Map<String, WidgetBuilder> _buildRoutes() {
    return {
      // ...fleetRentalRoutes,
      RoutesName.splash: (BuildContext context) => const LaunchGate(),
      RoutesName.home: (BuildContext context) => const CatalogueGate(),
    };
  }
}
