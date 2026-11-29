import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:luxsav_companion/language/app_localizations.dart';

class SettingsListData {
  String titleTxt;
  String subTxt;
  IconData iconData;
  bool isSelected;

  SettingsListData({
    this.titleTxt = '',
    this.isSelected = false,
    this.subTxt = '',
    this.iconData = Icons.supervised_user_circle,
  });

  List<SettingsListData> getCountryListFromJson(Map<String, dynamic> json) {
    List<SettingsListData> countryList = [];
    if (json['countryList'] != null) {
      json['countryList'].forEach((v) {
        SettingsListData data = SettingsListData();
        data.titleTxt = v["name"];
        data.subTxt = v["code"];
        countryList.add(data);
      });
    }
    return countryList;
  }

  static List<SettingsListData> get settingsList => [
    SettingsListData(
      titleTxt: Loc.alized.notifications,
      isSelected: false,
      iconData: FontAwesomeIcons.solidBell,
    ),
    SettingsListData(
      titleTxt: Loc.alized.theme_mode,
      isSelected: false,
      iconData: FontAwesomeIcons.skyatlas,
    ),
    SettingsListData(
      titleTxt: Loc.alized.language,
      isSelected: false,
      iconData: Icons.translate_outlined,
    ),
    SettingsListData(
      titleTxt: Loc.alized.country,
      isSelected: false,
      iconData: FontAwesomeIcons.userGroup,
    ),
    SettingsListData(
      titleTxt: Loc.alized.currency,
      isSelected: false,
      iconData: FontAwesomeIcons.gift,
    ),
    SettingsListData(
      titleTxt: Loc.alized.terms_of_services,
      isSelected: false,
      iconData: Icons.keyboard_arrow_right,
    ),
    SettingsListData(
      titleTxt: Loc.alized.privacy_policy,
      isSelected: false,
      iconData: Icons.keyboard_arrow_right,
    ),
    SettingsListData(
      titleTxt: Loc.alized.give_us_feedbacks,
      isSelected: false,
      iconData: Icons.keyboard_arrow_right,
    ),
    SettingsListData(
      titleTxt: Loc.alized.log_out,
      isSelected: false,
      iconData: Icons.keyboard_arrow_right,
    ),
  ];
}
