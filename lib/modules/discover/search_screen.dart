import 'dart:async';
import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/destination_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/discover/listing_card.dart';

/// One global search across destinations and every kind of service. Category
/// chips narrow the service results without needing a separate screen.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialCategory});

  final ServiceCategory? initialCategory;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';
  ServiceCategory? _category;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  @override
  void dispose() {
    // What they looked for, once, when they leave the search.
    unawaited(AnalyticsService.search(_query));
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final destinations = q.isEmpty
        ? Catalogue.destinations
        : Catalogue.destinations
              .where(
                (d) =>
                    d.name.toLowerCase().contains(q) ||
                    d.country.toLowerCase().contains(q),
              )
              .toList();
    // Empty query + a chosen category browses that whole category; a query
    // searches everything and the chip narrows the results.
    final services = q.isEmpty
        ? (_category == null
              ? const <ServiceItem>[]
              : Catalogue.services(category: _category))
        : Catalogue.search(
            _query,
          ).where((s) => _category == null || s.category == _category).toList();
    final showDestinations = _category == null || q.isNotEmpty;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 24, 8),
              child: Row(
                children: [
                  const MorphBackButton(),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundColor,
                        borderRadius: BorderRadius.circular(
                          LuxRadius.control + 6,
                        ),
                        border: Border.all(
                          color: AppTheme.primaryColor,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search,
                            color: AppTheme.secondaryTextColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              autofocus: widget.initialCategory == null,
                              onChanged: (v) => setState(() => _query = v),
                              style: TextStyles(context).regular(),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: Loc.alized.search_hint,
                                hintStyle: TextStyles(context).description(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _categoryFilters(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
                children: [
                  if (showDestinations && destinations.isNotEmpty) ...[
                    Eyebrow(Loc.alized.destinations_label),
                    const SizedBox(height: 8),
                    for (final d in destinations)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        onTap: () =>
                            Get.to(() => DestinationScreen(destination: d)),
                        leading: ServicePhoto(
                          image: d.image,
                          category: ServiceCategory.activity,
                          width: 48,
                          height: 48,
                          radius: LuxRadius.small,
                        ),
                        title: Text(
                          d.name,
                          style: TextStyles(context).cardName(fontSize: 20),
                        ),
                        subtitle: Text(
                          d.country,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 13),
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: AppTheme.secondaryTextColor,
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                  if (services.isNotEmpty) ...[
                    Eyebrow(Loc.alized.n_results(services.length)),
                    const SizedBox(height: 10),
                    for (final s in services) ...[
                      // Browsing one kind: big photo cards; a search across
                      // everything: compact rows, quicker to scan.
                      q.isEmpty
                          ? ListingCard(item: s)
                          : ServiceRowCard(item: s),
                      SizedBox(height: q.isEmpty ? 24 : 10),
                    ],
                  ],
                  if (q.isNotEmpty && destinations.isEmpty && services.isEmpty)
                    EmptyState(
                      icon: Icons.search_off,
                      title: Loc.alized.no_results_for(_query.trim()),
                      message: Loc.alized.no_results_desc,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryFilters(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
        children: [
          _chip(
            context,
            label: Loc.alized.all_text,
            selected: _category == null,
            onTap: () => setState(() => _category = null),
          ),
          for (final c in ServiceCategory.values)
            _chip(
              context,
              label: ServiceLabels.category(c),
              selected: _category == c,
              onTap: () =>
                  setState(() => _category = _category == c ? null : c),
            ),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.control),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryColor : AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(LuxRadius.control),
            border: Border.all(
              color: selected
                  ? AppTheme.primaryColor
                  : AppTheme.cardBorderColor,
            ),
          ),
          child: Text(
            label,
            style: TextStyles(context).regular().copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: selected
                  ? AppTheme.onPrimaryColor
                  : AppTheme.primaryTextColor,
            ),
          ),
        ),
      ),
    );
  }
}
