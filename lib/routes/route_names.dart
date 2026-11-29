import 'package:flutter/material.dart';
import 'package:luxsav_companion/modules/profile/country_screen.dart';
import 'package:luxsav_companion/modules/profile/currency_screen.dart';
import 'package:luxsav_companion/routes/routes.dart';

class NavigationServices {
  NavigationServices(this.context);

  final BuildContext context;

  Future<dynamic> _pushMaterialPageRoute(
    Widget widget, {
    bool fullscreenDialog = false,
  }) async {
    return await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => widget,
        fullscreenDialog: fullscreenDialog,
      ),
    );
  }

  Future gotoSplashScreen() async {
    await Navigator.pushNamedAndRemoveUntil(
      context,
      RoutesName.splash,
      (Route<dynamic> route) => false,
    );
  }

  Future<dynamic> gotoCurrencyScreen() async {
    return await _pushMaterialPageRoute(
      const CurrencyScreen(),
      fullscreenDialog: true,
    );
  }

  Future<dynamic> gotoCountryScreen() async {
    return await _pushMaterialPageRoute(
      const CountryScreen(),
      fullscreenDialog: true,
    );
  }
}
