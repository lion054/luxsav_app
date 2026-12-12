import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/helper.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/routes/route_names.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:luxsav_companion/widgets/common_card.dart';
import 'package:luxsav_companion/widgets/remove_focuse.dart';
import 'package:luxsav_companion/modules/profile/notification_settings_screen.dart';
import 'package:luxsav_companion/modules/profile/policy_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/setting_list_data.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// What LuxSav reads app feedback at.
  static final _feedback = Uri(
    scheme: 'mailto',
    path: PolicyTexts.contact,
    query: 'subject=${Uri.encodeComponent('LuxSav app feedback')}',
  );

  @override
  Widget build(BuildContext context) {
    final signedIn = Get.find<AccountController>().signedIn;
    // Country was never used by anything; signing out only when signed in.
    final settingsList = [
      for (final s in SettingsListData.settingsList)
        if (s.titleTxt != Loc.alized.country &&
            (signedIn || s.titleTxt != Loc.alized.log_out))
          s,
    ];

    return RemoveFocuse(
      onClick: () {
        FocusScope.of(context).requestFocus(FocusNode());
      },
      child: LuxPage(
        title: Loc.alized.setting_text,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.only(top: 8),
            sliver: SliverList.separated(
              itemCount: settingsList.length,
              separatorBuilder: (context, index) => const Padding(
                padding: EdgeInsets.only(left: 24, right: 24),
                child: Divider(height: 1),
              ),
              itemBuilder: (context, index) {
                final title = settingsList[index].titleTxt;
                if (title == Loc.alized.theme_mode) {
                  return _themeUI(settingsList[index]);
                }
                return InkWell(
                  onTap: () {
                    if (title == Loc.alized.currency) {
                      NavigationServices(context).gotoCurrencyScreen();
                    } else if (title == Loc.alized.notifications) {
                      Get.to(() => const NotificationSettingsScreen());
                    } else if (title == Loc.alized.terms_of_services) {
                      Get.to(() => const PolicyScreen(kind: PolicyKind.terms));
                    } else if (title == Loc.alized.privacy_policy) {
                      Get.to(
                        () => const PolicyScreen(kind: PolicyKind.privacy),
                      );
                    } else if (title == Loc.alized.give_us_feedbacks) {
                      _sendFeedback();
                    } else if (title == Loc.alized.language) {
                      _getLanguageUI();
                    } else if (title == Loc.alized.log_out) {
                      _gotoSplashScreen();
                    }
                  },
                  child: Column(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(left: 8, right: 16),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  settingsList[index].titleTxt,
                                  style: TextStyles(context).regular(),
                                ),
                              ),
                            ),
                            title == Loc.alized.currency
                                ? Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: GetBuilder<CurrencyController>(
                                      builder: (c) =>
                                          getTextUi(c.currency.code),
                                    ),
                                  )
                                : Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Icon(
                                      settingsList[index].iconData,
                                      color: AppTheme.secondaryTextColor,
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _themeUI(SettingsListData data) {
    final themeProvider = Get.find<ThemeController>();
    return PopupMenuButton<ThemeModeType>(
      padding: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: ContinuousRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onSelected: (type) {
        type == ThemeModeType.system
            ? themeProvider.updateThemeMode(ThemeModeType.system)
            : type == ThemeModeType.light
            ? themeProvider.updateThemeMode(ThemeModeType.light)
            : themeProvider.updateThemeMode(ThemeModeType.dark);
        setState(() {});
      },
      offset: const Offset(10, 18),
      itemBuilder: (context) => ThemeModeType.values
          .toList()
          .map(
            (e) => PopupMenuItem(
              value: e,
              child: _getSelectedUI(
                e == ThemeModeType.system
                    ? FontAwesomeIcons.circleHalfStroke
                    : e == ThemeModeType.light
                    ? FontAwesomeIcons.cloudSun
                    : FontAwesomeIcons.cloudMoon,
                e == ThemeModeType.system
                    ? Loc.alized.system
                    : e == ThemeModeType.light
                    ? Loc.alized.light
                    : Loc.alized.dark,
                e == themeProvider.themeModeType,
              ),
            ),
          )
          .toList(),
      child: Padding(
        padding: const EdgeInsets.only(
          left: 24,
          right: 24,
          top: 16,
          bottom: 16,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(data.titleTxt, style: TextStyles(context).regular()),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(
                themeProvider.themeModeType == ThemeModeType.system
                    ? FontAwesomeIcons.circleHalfStroke
                    : themeProvider.themeModeType == ThemeModeType.light
                    ? FontAwesomeIcons.cloudSun
                    : FontAwesomeIcons.cloudMoon,
                color: AppTheme.secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget getTextUi(String text) {
    return Text(
      text,
      style: TextStyles(context).description().copyWith(fontSize: 16),
    );
  }

  Widget _getSelectedUI(IconData icon, String text, bool isCurrent) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Icon(
            icon,
            color: isCurrent
                ? AppTheme.primaryColor
                : AppTheme.primaryTextColor,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0),
            child: Text(
              text,
              style: TextStyles(context).regular().copyWith(
                color: isCurrent
                    ? AppTheme.primaryColor
                    : AppTheme.primaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<dynamic> _getLanguageUI() {
    final List<Widget> languageArray = [];
    final list = [const Locale('en'), const Locale('fr'), const Locale('ar')];
    final languageTexts = ['English', 'Français', 'العربية'];

    for (var i = 0; i < list.length; i++) {
      final element = list[i];
      languageArray.add(
        InkWell(
          splashColor: Colors.transparent,
          onTap: () {
            Get.find<Loc>().localeLanguage(element);
            Navigator.pop(context);
          },
          child: Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              bottom: 16,
              top: 16,
              right: 16.0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Get.find<Loc>().locale == element
                    ? const Icon(Icons.radio_button_checked)
                    : const Icon(Icons.radio_button_off),
                Padding(
                  padding: const EdgeInsets.only(left: 16.0, right: 16),
                  child: Text(languageTexts[i]),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 240,
            child: CommonCard(
              color: AppTheme.backgroundColor,
              radius: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0, bottom: 8),
                    child: Text(
                      Loc.alized.selected_language,
                      style: TextStyles(context).bold().copyWith(fontSize: 22),
                    ),
                  ),
                  const Divider(height: 16),
                  for (var item in languageArray) item,
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _gotoSplashScreen() async {
    bool isOk = await Helper.showCommonPopup(
      'Sign out?',
      'Your bookings stay with your account; sign in again to see them.',
      context,
      barrierDismissible: true,
      isYesOrNoPopup: true,
    );
    if (isOk) {
      // signOut() awaits a SharedPreferences write — popping before it lands
      // risks the app relaunching still signed in if killed right after.
      await Get.find<AccountController>().signOut();
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('You are signed out.')));
    }
  }

  Future<void> _sendFeedback() async {
    final opened = await launchUrl(_feedback);
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Write to us at ${PolicyTexts.contact}')),
    );
  }
}
