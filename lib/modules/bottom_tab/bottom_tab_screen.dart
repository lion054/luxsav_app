import 'dart:async';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/catalogue_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/widgets/home_return.dart';
import 'package:luxsav_companion/services/deep_links.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/account/account_screen.dart';
import 'package:luxsav_companion/modules/bottom_tab/components/tab_button_ui.dart';
import 'package:luxsav_companion/modules/discover/discover_screen.dart';
import 'package:luxsav_companion/modules/home/home_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_screen.dart';
import 'package:luxsav_companion/modules/trips/trips_screen.dart';
import 'package:luxsav_companion/widgets/common_card.dart';

/// The LuxSav shell: Home · Discover · Tanova · Trips · My Account.
///
/// Home is today's status; Discover holds browsing (search, countries,
/// services, what's saved); Tanova is the raised centre button. The selected
/// tab lives in [ShellController] so pushed screens can switch tabs too.
class BottomTabScreen extends StatefulWidget {
  const BottomTabScreen({super.key});

  @override
  State<BottomTabScreen> createState() => _BottomTabScreenState();
}

class _BottomTabScreenState extends State<BottomTabScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  /// When the catalogue was last asked for: back in the app after a while,
  /// it is asked again, so what is on sale is always what the portal has.
  DateTime _refreshed = DateTime.now();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (DateTime.now().difference(_refreshed) < const Duration(minutes: 5)) {
      return;
    }
    _refreshed = DateTime.now();
    unawaited(CatalogueBootstrap.refresh());
  }

  late final AnimationController _animationController;
  late ShellTab _shown;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _shown = Get.find<ShellController>().tab;
    _animationController.forward();
    WidgetsBinding.instance.addObserver(this);
    // A shared trip or listing that opened the app shows now.
    WidgetsBinding.instance.addPostFrameCallback((_) => DeepLinks.ready());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Pages opened over the tabs get a Home button that comes back here.
    HomeReturn.shellIs(ModalRoute.of(context));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animationController.dispose();
    super.dispose();
  }

  Widget _viewFor(ShellTab tab) => switch (tab) {
    ShellTab.home => HomeScreen(animationController: _animationController),
    ShellTab.discover => DiscoverScreen(
      animationController: _animationController,
    ),
    ShellTab.tanova => TanovaScope(
      child: TanovaScreen(animationController: _animationController),
    ),
    ShellTab.trips => TripsScreen(animationController: _animationController),
    ShellTab.account => AccountScreen(
      animationController: _animationController,
    ),
  };

  /// Animate the old tab out, then the new one in.
  void _sync(ShellTab tab) {
    if (tab == _shown) return;
    _animationController.reverse().then((_) {
      if (!mounted) return;
      setState(() => _shown = tab);
      _animationController.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ShellController>(
      builder: (shell) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _sync(shell.tab));
        return Scaffold(
          bottomNavigationBar: SizedBox(
            height: 64 + MediaQuery.of(context).padding.bottom,
            child: _bar(context, shell),
          ),
          // Every tab is drawn again when a fresh catalogue arrives.
          body: ValueListenableBuilder<int>(
            valueListenable: Catalogue.revision,
            builder: (_, _, _) =>
                KeyedSubtree(key: ValueKey(_shown), child: _viewFor(_shown)),
          ),
        );
      },
    );
  }

  Widget _bar(BuildContext context, ShellController shell) {
    return GetBuilder<ThemeController>(
      builder: (_) => Stack(
        clipBehavior: Clip.none,
        children: [
          CommonCard(
            color: AppTheme.backgroundColor,
            radius: 0,
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    TabButtonUI(
                      icon: shell.tab == ShellTab.home
                          ? Icons.home
                          : Icons.home_outlined,
                      isSelected: shell.tab == ShellTab.home,
                      text: Loc.alized.home_tab,
                      onTap: () => shell.select(ShellTab.home),
                    ),
                    TabButtonUI(
                      icon: shell.tab == ShellTab.discover
                          ? Icons.explore
                          : Icons.explore_outlined,
                      isSelected: shell.tab == ShellTab.discover,
                      text: Loc.alized.discover_tab,
                      onTap: () => shell.select(ShellTab.discover),
                    ),
                    // Slot under the raised Tanova button; only the label shows,
                    // aligned to the other tabs by mirroring their column.
                    Expanded(
                      child: InkWell(
                        onTap: () => shell.select(ShellTab.tanova),
                        child: Column(
                          children: [
                            const SizedBox(height: 4),
                            const SizedBox(width: 40, height: 32),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                Loc.alized.tanova,
                                textAlign: TextAlign.center,
                                style: TextStyles(context)
                                    .description()
                                    .copyWith(
                                      fontSize: 11.5,
                                      color: shell.tab == ShellTab.tanova
                                          ? AppTheme.primaryColor
                                          : AppTheme.secondaryTextColor,
                                      fontWeight: shell.tab == ShellTab.tanova
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    TabButtonUI(
                      icon: Icons.luggage_outlined,
                      isSelected: shell.tab == ShellTab.trips,
                      text: Loc.alized.trips_tab,
                      onTap: () => shell.select(ShellTab.trips),
                    ),
                    TabButtonUI(
                      icon: Icons.person_outline,
                      isSelected: shell.tab == ShellTab.account,
                      text: Loc.alized.my_account,
                      onTap: () => shell.select(ShellTab.account),
                    ),
                  ],
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom),
              ],
            ),
          ),
          Positioned(
            top: -20,
            left: 0,
            right: 0,
            child: Center(
              child: _TanovaButton(
                active: shell.tab == ShellTab.tanova,
                onTap: () => shell.select(ShellTab.tanova),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tanova's raised centre button: the black brush-stroke mark on a black circle
/// (white in dark mode), ringed in the bar colour so it reads as breaking the
/// bar. Tanova is black and white, so the gold sparkle is gone.
class _TanovaButton extends StatelessWidget {
  const _TanovaButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tanova = BrandTokens.tanova(
      AppTheme.isLightMode ? Brightness.light : Brightness.dark,
    );
    return Semantics(
      button: true,
      label: 'Tanova',
      selected: active,
      child: Material(
        color: tanova.primary,
        shape: CircleBorder(
          side: BorderSide(color: AppTheme.backgroundColor, width: 4),
        ),
        elevation: active ? 0 : 3,
        shadowColor: Colors.black.withValues(alpha: 0.3),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 58,
            height: 58,
            child: Center(
              child: TanovaMark(
                size: 30,
                // White mark on the black circle; black mark on the white one.
                onDark: tanova.primary.computeLuminance() < 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
