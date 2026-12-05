import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/discover/listing_card.dart';
import 'package:luxsav_companion/modules/discover/search_screen.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// How a browse page orders its listings.
enum ListingSort { recommended, priceLow, priceHigh }

/// One category (activities, stays, packages or transport) across every
/// LuxSav destination: a large title, the destinations as photo chips to
/// narrow it, a sort, and every listing as a big photo card (two across on a
/// tablet). Transport is grouped by how it gets you around.
class ServiceListScreen extends StatefulWidget {
  const ServiceListScreen({
    super.key,
    required this.category,
    this.destinationId,
  });

  final ServiceCategory category;

  /// Opened already narrowed to one destination.
  final int? destinationId;

  @override
  State<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends State<ServiceListScreen> {
  int? _destinationId;
  ListingSort _sort = ListingSort.recommended;

  @override
  void initState() {
    super.initState();
    _destinationId = widget.destinationId;
  }

  List<ServiceItem> get _items {
    final items = Catalogue.services(
      category: widget.category,
      destinationId: _destinationId,
    );
    switch (_sort) {
      case ListingSort.recommended:
        // Photographed and rated first: the best-looking page is also the most useful one.
        int score(ServiceItem s) =>
            ((s.image ?? '').isNotEmpty ? 2 : 0) + (s.rating != null ? 1 : 0);
        items.sort((a, b) => score(b).compareTo(score(a)));
      case ListingSort.priceLow:
        items.sort((a, b) => a.price.compareTo(b.price));
      case ListingSort.priceHigh:
        items.sort((a, b) => b.price.compareTo(a.price));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final destinations = Catalogue.destinations
        .where((d) => Catalogue.count(d.id, widget.category) > 0)
        .toList();
    final items = _items;
    final wide = MediaQuery.sizeOf(context).width >= 640;
    final pad = wide ? 32.0 : 20.0;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(12, 6, pad - 8, 0),
                child: Row(
                  children: [
                    const MorphBackButton(),
                    const Spacer(),
                    IconButton(
                      tooltip: Loc.alized.search_hint,
                      icon: Icon(
                        Icons.search,
                        color: AppTheme.primaryTextColor,
                      ),
                      onPressed: () => Get.to(
                        () => SearchScreen(initialCategory: widget.category),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 4, pad, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ServiceLabels.category(widget.category),
                      style: TextStyles(
                        context,
                      ).heading(fontSize: 38).copyWith(height: 1.05),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${ServiceLabels.categorySubtitle(widget.category)} · ${Loc.alized.n_results(items.length)}',
                      style: TextStyles(
                        context,
                      ).description().copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            if (destinations.length > 1)
              SliverToBoxAdapter(
                // As tall as a photo and its name at the reader's text size.
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.fromLTRB(pad, 18, pad, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PlaceChip(
                        label: Loc.alized.all_destinations,
                        icon: ServiceLabels.icon(widget.category),
                        selected: _destinationId == null,
                        onTap: () => setState(() => _destinationId = null),
                      ),
                      for (final d in destinations)
                        _PlaceChip(
                          label: d.name,
                          photo: d.image,
                          selected: _destinationId == d.id,
                          onTap: () => setState(
                            () => _destinationId = _destinationId == d.id
                                ? null
                                : d.id,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 4, pad, 14),
                child: _SortBar(
                  value: _sort,
                  onChanged: (s) => setState(() => _sort = s),
                ),
              ),
            ),
            if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: ServiceLabels.icon(widget.category),
                  title: Loc.alized.no_results_title,
                ),
              )
            else if (widget.category == ServiceCategory.transport)
              ..._transport(items, pad, wide)
            else
              _grid(items, pad, wide),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 40 + MediaQuery.paddingOf(context).bottom,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(
    List<ServiceItem> items,
    double pad,
    bool wide, {
    bool showDestination = true,
  }) {
    if (!wide) {
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: pad),
        sliver: SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 26),
          itemBuilder: (_, i) =>
              ListingCard(item: items[i], showDestination: showDestination),
        ),
      );
    }
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: pad),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 420,
          mainAxisSpacing: 26,
          crossAxisSpacing: 18,
          // The photo (4:3) and three lines under it.
          childAspectRatio: 0.92,
        ),
        delegate: SliverChildBuilderDelegate(
          (_, i) =>
              ListingCard(item: items[i], showDestination: showDestination),
          childCount: items.length,
        ),
      ),
    );
  }

  /// Transport grouped by how it gets the traveller around.
  List<Widget> _transport(List<ServiceItem> items, double pad, bool wide) {
    final out = <Widget>[];
    for (final mode in TransportMode.values) {
      final group = [
        for (final s in items)
          if (s.transportMode == mode) s,
      ];
      if (group.isEmpty) continue;
      out
        ..add(
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad, out.isEmpty ? 0 : 18, pad, 12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: LuxColors.tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _modeIcon(mode),
                      size: 19,
                      color: LuxColors.green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _modeLabel(mode),
                      style: TextStyles(context).heading(fontSize: 22),
                    ),
                  ),
                  Text(
                    '${group.length}',
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        )
        ..add(_grid(group, pad, wide, showDestination: _destinationId == null));
    }
    return out;
  }

  static String _modeLabel(TransportMode m) => switch (m) {
    TransportMode.transfer => Loc.alized.transport_group_transfers,
    TransportMode.withDriver => Loc.alized.transport_group_driver,
    TransportMode.selfDrive => Loc.alized.transport_group_self,
    TransportMode.pass => Loc.alized.transport_group_other,
  };

  static IconData _modeIcon(TransportMode m) => switch (m) {
    TransportMode.transfer => Icons.airport_shuttle_outlined,
    TransportMode.withDriver => Icons.badge_outlined,
    TransportMode.selfDrive => Icons.directions_car_outlined,
    TransportMode.pass => Icons.confirmation_number_outlined,
  };
}

/// A destination as a round photo with its name under it; the chosen one is
/// ringed in the brand's green.
class _PlaceChip extends StatelessWidget {
  const _PlaceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.photo,
    this.icon,
  });

  final String label;
  final String? photo;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 74,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 54,
              height: 54,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? LuxColors.green : Colors.transparent,
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: (photo ?? '').isNotEmpty
                    ? AdaptiveImage(photo!, width: 48, height: 48)
                    : ColoredBox(
                        color: selected ? LuxColors.green : LuxColors.tint,
                        child: Icon(
                          icon ?? Icons.public,
                          size: 22,
                          color: selected ? Colors.white : LuxColors.green,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyles(context).regular().copyWith(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? AppTheme.primaryTextColor
                    : AppTheme.secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Recommended · Lowest price · Highest price, as a quiet segmented row.
class _SortBar extends StatelessWidget {
  const _SortBar({required this.value, required this.onChanged});

  final ListingSort value;
  final ValueChanged<ListingSort> onChanged;

  @override
  Widget build(BuildContext context) {
    String label(ListingSort s) => switch (s) {
      ListingSort.recommended => Loc.alized.sort_recommended,
      ListingSort.priceLow => Loc.alized.sort_price_low,
      ListingSort.priceHigh => Loc.alized.sort_price_high,
    };
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in ListingSort.values)
          Semantics(
            button: true,
            selected: s == value,
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(s);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: s == value
                      ? LuxColors.charcoal
                      : AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: s == value
                        ? LuxColors.charcoal
                        : AppTheme.cardBorderColor,
                  ),
                ),
                child: Text(
                  label(s),
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: s == value
                        ? Colors.white
                        : AppTheme.primaryTextColor,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
