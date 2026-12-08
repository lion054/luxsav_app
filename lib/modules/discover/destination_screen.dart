import 'package:luxsav_companion/config/app_config.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/modules/discover/destination_chat_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/modules/today/restaurant_sheet.dart';
import 'package:luxsav_companion/widgets/dining_card.dart';

/// Everything LuxSav offers in one destination: activities, stays, packages
/// and transport.
class DestinationScreen extends StatefulWidget {
  const DestinationScreen({
    super.key,
    required this.destination,
    this.initialCategory,
  });

  final Destination destination;
  final ServiceCategory? initialCategory;

  @override
  State<DestinationScreen> createState() => _DestinationScreenState();
}

class _DestinationScreenState extends State<DestinationScreen> {
  late ServiceCategory _category;
  bool _aboutExpanded = false;

  @override
  void initState() {
    super.initState();
    // Open on the requested category, or the first one with something in it.
    _category =
        widget.initialCategory ??
        ServiceCategory.values.firstWhere(
          (c) => Catalogue.count(widget.destination.id, c) > 0,
          orElse: () => ServiceCategory.activity,
        );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.destination;
    final items = Catalogue.services(category: _category, destinationId: d.id);
    // Shown before anything is on sale here: a person arranges it.
    final nothingListed = ServiceCategory.values.every(
      (c) => Catalogue.count(d.id, c) == 0,
    );
    // The platform's teaser is sometimes just the place name; prefer the full text then.
    final about = d.teaser.length > d.name.length + 10 && !_aboutExpanded
        ? d.teaser
        : d.description;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      floatingActionButton: !Features.concierge
          ? null
          : FloatingActionButton(
              onPressed: () =>
                  Get.to(() => DestinationChatScreen(destination: d)),
              backgroundColor: LuxColors.green,
              foregroundColor: LuxColors.white,
              tooltip: Loc.alized.chat_with_concierge,
              child: const Icon(Icons.chat_bubble_outline),
            ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            stretch: true,
            backgroundColor: LuxColors.green,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            leading: const Padding(
              padding: EdgeInsets.all(8),
              child: PhotoBackButton(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: false,
              stretchModes: const [StretchMode.zoomBackground],
              titlePadding: const EdgeInsetsDirectional.only(
                start: 64,
                bottom: 14,
                end: 24,
              ),
              title: Text(
                d.name,
                style: TextStyles(
                  context,
                ).heading(fontSize: 26).copyWith(color: LuxColors.white),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (d.image != null)
                    Hero(
                      tag: 'destination-photo-${d.id}',
                      child: AdaptiveImage(d.image!, fit: BoxFit.cover),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.4, 1],
                        colors: [
                          Colors.transparent,
                          LuxColors.charcoal.withValues(alpha: 0.75),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Eyebrow(d.country, color: AppTheme.accentTextColor),
                  if (about.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      about,
                      maxLines: _aboutExpanded ? null : 3,
                      overflow: _aboutExpanded ? null : TextOverflow.ellipsis,
                      style: TextStyles(
                        context,
                      ).regular().copyWith(fontSize: 15, height: 1.55),
                    ),
                    if (d.description.length > 120)
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          foregroundColor: AppTheme.primaryColor,
                        ),
                        onPressed: () =>
                            setState(() => _aboutExpanded = !_aboutExpanded),
                        child: Text(
                          _aboutExpanded
                              ? Loc.alized.less
                              : Loc.alized.read_more,
                        ),
                      ),
                  ],
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          if (Catalogue.restaurantsFor(d.id) case final eat when eat.isNotEmpty)
            SliverToBoxAdapter(child: _WhereToEat(restaurants: eat)),
          SliverPersistentHeader(
            pinned: true,
            delegate: _CategoryTabs(
              destination: d,
              selected: _category,
              onSelect: (c) => setState(() => _category = c),
            ),
          ),
          if (items.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: ServiceLabels.icon(_category),
                title: Loc.alized.none_here_yet(
                  ServiceLabels.category(_category).toLowerCase(),
                  d.name,
                ),
                message: nothingListed
                    ? Loc.alized.concierge_arranges_desc
                    : Loc.alized.none_here_yet_desc,
                action: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                  ),
                  onPressed: nothingListed
                      ? () => launchUrl(
                          Uri.parse(
                            'https://wa.me/27646917115?text=${Uri.encodeComponent('Hello LuxSav, I would like to plan a visit to ${d.name}.')}',
                          ),
                          mode: LaunchMode.externalApplication,
                        )
                      : () => Get.find<ShellController>().goTo(ShellTab.tanova),
                  child: Text(
                    nothingListed
                        ? Loc.alized.home_concierge_title
                        : Loc.alized.plan_with_tanova,
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              // Room at the end for the chat button to clear the last row.
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 100),
              sliver: _category == ServiceCategory.transport
                  ? SliverList.list(
                      children: transportSections(
                        context,
                        items,
                        showDestination: false,
                      ),
                    )
                  : _category == ServiceCategory.activity &&
                        RateCard.of(items).isNotEmpty
                  // As the operator's rate card reads: Adrenaline, Air,
                  // River… in no fixed order.
                  ? SliverList.list(
                      children: [
                        for (final sec in RateCard.of(items)) ...[
                          SectionHeader(
                            title: sec.title,
                            padding: const EdgeInsets.only(top: 14, bottom: 8),
                          ),
                          for (final it in sec.items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: ServiceRowCard(
                                item: it,
                                showDestination: false,
                              ),
                            ),
                        ],
                      ],
                    )
                  : SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => SizedBox(
                        height: _category == ServiceCategory.package ? 16 : 10,
                      ),
                      itemBuilder: (_, i) =>
                          _category == ServiceCategory.package
                          ? PackageCard(item: items[i])
                          : ServiceRowCard(
                              item: items[i],
                              showDestination: false,
                            ),
                    ),
            ),
        ],
      ),
    );
  }
}

/// The place's restaurants and cafés, sliding sideways, in a new order each
/// visit: LuxSav's own and those OpenStreetMap knows, with photos where there
/// are any. Each opens its page (menu, hours, the way there).
class _WhereToEat extends StatelessWidget {
  const _WhereToEat({required this.restaurants});

  final List<Restaurant> restaurants;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final list = restaurants.take(16).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 2),
            child: Text(
              Loc.alized.rest_where_to_eat,
              style: TextStyles(context).heading(fontSize: 22),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              Loc.alized.rest_where_to_eat_sub,
              style: TextStyles(context).description().copyWith(fontSize: 13.5),
            ),
          ),
          SizedBox(
            height:
                214 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.4),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final r = list[i];
                final open = RestaurantText.openLine(
                  r,
                  now,
                  use24: MediaQuery.alwaysUse24HourFormatOf(context),
                );
                return DiningCard(
                  kicker: r.isOpenData ? null : Loc.alized.rest_pick,
                  name: r.name,
                  icon: DiningIcons.forCuisine(r.cuisine),
                  image: r.cardImage(width: 500),
                  logo: r.logo,
                  detail: r.subtitle.isEmpty ? null : r.subtitle,
                  status: open,
                  open: RestaurantText.isOpen(r, now),
                  onTap: () => showRestaurantSheet(context, r, placeNow: now),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTabs extends SliverPersistentHeaderDelegate {
  _CategoryTabs({
    required this.destination,
    required this.selected,
    required this.onSelect,
  });

  final Destination destination;
  final ServiceCategory selected;
  final ValueChanged<ServiceCategory> onSelect;

  @override
  double get minExtent => 60;
  @override
  double get maxExtent => 60;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: AppTheme.scaffoldBackgroundColor,
      alignment: Alignment.center,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        children: [
          for (final c in Catalogue.shownCategories(
            destinationId: destination.id,
          ))
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _Tab(
                label: ServiceLabels.category(c),
                count: Catalogue.count(destination.id, c),
                selected: c == selected,
                onTap: () => onSelect(c),
              ),
            ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_CategoryTabs old) =>
      old.selected != selected || old.destination != destination;
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppTheme.onPrimaryColor : AppTheme.primaryTextColor;
    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.control),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(LuxRadius.control),
          border: Border.all(
            color: selected ? AppTheme.primaryColor : AppTheme.cardBorderColor,
          ),
        ),
        child: Text(
          '$label  $count',
          style: TextStyles(context).regular().copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// A destination's activities grouped as a rate card groups them, in the
/// card's order; empty when none has a section, so the plain list stays.
class RateCard {
  RateCard._();

  static const _order = {
    'Adrenaline & Adventure': 'Adrenaline',
    'Air Experiences': 'Air',
    'River Experiences': 'River',
    'Safari & Wildlife': 'Safari & wildlife',
    'Cultural & Community': 'Culture',
    'Sightseeing & Tours': 'Tours',
    'Day trips': 'Day trips',
    'Combo trips': 'Combos',
  };

  static List<({String title, List<ServiceItem> items})> of(
    List<ServiceItem> items,
  ) {
    if (!items.any((i) => i.section != null)) return const [];
    final groups = <String, List<ServiceItem>>{};
    for (final i in items) {
      (groups[i.section ?? ''] ??= []).add(i);
    }
    final keys = groups.keys.toList()
      ..sort((a, b) {
        int rank(String k) => k.isEmpty
            ? 1000
            : _order.containsKey(k)
            ? _order.keys.toList().indexOf(k)
            : 500;
        final r = rank(a).compareTo(rank(b));
        return r != 0 ? r : a.compareTo(b);
      });
    return [
      for (final k in keys)
        (
          title: _order[k] ?? (k.isEmpty ? 'More to do' : k),
          // In the catalogue's own order, new each time the app opens.
          items: [...groups[k]!],
        ),
    ];
  }
}
