import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_feature.dart';
import 'package:luxsav_companion/modules/luxstay/luxstays_screen.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/country_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/discover/search_screen.dart';
import 'package:luxsav_companion/modules/discover/service_list_screen.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/modules/saved/saved_screen.dart';
import 'package:luxsav_companion/modules/saved/saved_section.dart';
import 'package:luxsav_companion/widgets/bottom_top_move_animation_view.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// Discover: everything LuxSav sells, to browse. Search anchors the top, then
/// what to browse by, where LuxSav runs trips, this week's best deal, and
/// (only once there is any) what the traveller has saved. Today's own status
/// — the next trip, the weather — lives on Home instead.
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, required this.animationController});

  final AnimationController animationController;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  /// This visit's own shuffle: the countries and the rows under them come
  /// up in a new order every time Discover is opened.
  final _visit = Catalogue.freshSalt();

  @override
  void initState() {
    widget.animationController.forward();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final countries = Catalogue.shuffled(Catalogue.countries, 5 + _visit);
    final packages = Catalogue.shuffled(
      Catalogue.services(category: ServiceCategory.package),
      9 + _visit,
    ).take(10).toList();
    final events = Catalogue.shuffled(
      Catalogue.services(
        category: ServiceCategory.event,
      ).where((e) => (e.image ?? '').isNotEmpty),
      4 + _visit,
    ).take(10).toList();

    return BottomTopMoveAnimationView(
      animationController: widget.animationController,
      child: LuxPage(
        scaffold: false,
        title: Loc.alized.discover_title,
        largeSize: 29,
        actions: const [_SavedAction()],
        slivers: [
          SliverList.list(
            children: _content(context, countries, packages, events),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    List<Country> countries,
    List<ServiceItem> packages,
    List<ServiceItem> events,
  ) => [
    Padding(
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
      child: _searchBar(context),
    ),
    const SizedBox(height: 18),
    const _CategoryRail(),
    const SizedBox(height: 28),
    SectionHeader(
      title: Loc.alized.countries_title,
      subtitle: Loc.alized.countries_subtitle,
    ),
    SizedBox(
      height: 220,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: countries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) => _CountryCard(country: countries[i]),
      ),
    ),
    // LuxStays: full-board lodges, on their own deep-green band.
    LuxStaysFeature(bleed: 0, visit: _visit),
    if (events.isNotEmpty) ...[
      const SizedBox(height: 32),
      SectionHeader(
        title: Loc.alized.home_events_title,
        subtitle: Loc.alized.home_events_sub,
      ),
      SizedBox(
        height: LuxCarousel.scaled(context, 270),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          itemCount: events.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => ServiceTileCard(item: events[i]),
        ),
      ),
    ],
    if (packages.isNotEmpty) ...[
      const SizedBox(height: 32),
      SectionHeader(
        title: Loc.alized.best_deal,
        subtitle: Loc.alized.pkg_handpicked_sub,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in packages)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: PackageCard(item: p),
              ),
            const SizedBox(height: 4),
            CommonButton(
              isOutlined: true,
              buttonText: Loc.alized.pkg_view_all,
              // The same page as the Packages tile above.
              onTap: () => Get.to(
                () =>
                    const ServiceListScreen(category: ServiceCategory.package),
              ),
            ),
          ],
        ),
      ),
    ],
    const SavedSection(),
    const SizedBox(height: 40),
  ];

  Widget _searchBar(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(LuxRadius.control + 6),
    onTap: () => Get.to(() => const SearchScreen()),
    child: Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(LuxRadius.control + 6),
        border: AppTheme.hairlineBorder,
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: AppTheme.primaryTextColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              Loc.alized.search_hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles(context).description().copyWith(fontSize: 15),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The heart at the top of Discover: everything saved, on its own page. Shows
/// how many there are once there are any.
class _SavedAction extends StatelessWidget {
  const _SavedAction();

  @override
  Widget build(BuildContext context) => GetBuilder<SavedController>(
    builder: (saved) {
      final n = saved.count;
      return Padding(
        padding: const EdgeInsets.only(right: 12),
        child: IconButton(
          tooltip: Loc.alized.saved_tab,
          onPressed: SavedScreen.open,
          icon: Badge(
            isLabelVisible: n > 0,
            label: Text('$n'),
            backgroundColor: LuxColors.green,
            child: Icon(
              n > 0 ? Icons.favorite : Icons.favorite_border,
              color: n > 0 ? LuxColors.green : AppTheme.primaryTextColor,
            ),
          ),
        ),
      );
    },
  );
}

/// What to browse by, one tap away: a row of circles, the way Airbnb's
/// category bar sits right under its own search box.
class _CategoryRail extends StatelessWidget {
  const _CategoryRail();

  @override
  Widget build(BuildContext context) {
    final categories = Catalogue.shownCategories();
    // LuxStays sits with the kinds of listing, after them.
    final luxStays = LuxStaysFeature.stays.isNotEmpty;
    return SizedBox(
      height: LuxCarousel.scaled(context, 106, text: 50),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: categories.length + (luxStays ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(width: 18),
        itemBuilder: (_, i) => i < categories.length
            ? _CategoryCircle(
                icon: ServiceLabels.icon(categories[i]),
                label: ServiceLabels.category(categories[i]),
                onTap: () =>
                    Get.to(() => ServiceListScreen(category: categories[i])),
              )
            : const _CategoryCircle(
                icon: Icons.villa_outlined,
                label: 'LuxStays',
                onTap: LuxStaysScreen.open,
              ),
      ),
    );
  }
}

class _CategoryCircle extends StatelessWidget {
  const _CategoryCircle({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconBg = AppTheme.isLightMode
        ? LuxColors.tint
        : LuxColors.darkSurface;
    return InkWell(
      borderRadius: BorderRadius.circular(40),
      onTap: onTap,
      child: SizedBox(
        width: 78,
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: AppTheme.accentTextColor, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyles(context).regular().copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountryCard extends StatelessWidget {
  const _CountryCard({required this.country});

  final Country country;

  @override
  Widget build(BuildContext context) {
    final image = Catalogue.countryImage(country.name);
    final count = Catalogue.destinationsIn(country.name).length;
    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: () => Get.to(() => CountryScreen(country: country)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LuxRadius.card),
        child: SizedBox(
          width: 170,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image != null) AdaptiveImage(image, fit: BoxFit.cover),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.35, 1],
                    colors: [
                      Colors.transparent,
                      LuxColors.charcoal.withValues(alpha: 0.8),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Loc.alized.n_destinations(count).toUpperCase(),
                      style: TextStyles(context).description().copyWith(
                        color: LuxColors.gold,
                        fontSize: 10.5,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      country.name,
                      style: TextStyles(
                        context,
                      ).cardName(fontSize: 25).copyWith(color: LuxColors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
