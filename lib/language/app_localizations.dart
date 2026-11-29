import 'dart:async';
import 'dart:developer';

import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/shared_preferences_keys.dart';
import 'package:luxsav_companion/data/catalogue_bootstrap.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';

import '../l10n/app_localization.dart';

class Loc extends GetxController {
  late Locale _locale;
  late AppLocalizations _appLocalizations;

  Future<Loc> init() async {
    _locale = await SharedPreferencesKeys().getLanguageType();
    _appLocalizations = await AppLocalizations.delegate.load(_locale);
    PortalCatalogueService.language = _locale.languageCode;
    return this;
  }

  Future localeLanguage(Locale loca) async {
    log(loca.languageCode);
    await SharedPreferencesKeys().setLanguageType(loca);
    _appLocalizations = await AppLocalizations.delegate.load(loca);
    _locale = loca;
    PortalCatalogueService.language = loca.languageCode;
    update();
    // LuxSav's listings come back in the new language; open screens rebuild
    // when the catalogue is swapped.
    unawaited(CatalogueBootstrap.refresh());
  }

  bool get isRTL => locale.languageCode == 'ar';
  Locale get locale => _locale;

  AppLocalizations get appLocalizations => _appLocalizations;

  static AppLocalizations get alized => Get.find<Loc>().appLocalizations;
}
