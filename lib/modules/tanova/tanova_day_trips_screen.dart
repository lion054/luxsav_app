import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/modules/tanova/day/occasion_widgets.dart';
import 'package:luxsav_companion/modules/today/restaurant_sheet.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/widgets/dining_card.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:luxsav_companion/widgets/pill_button.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/add_to_plan_sheet.dart';

/// Day-trip search results, matching luxsav.com's `/daytrips` page: a list of
/// activities that fit the party, budget and time window. With an occasion, the
/// trips that suit it come first, and an occasion with a meal also shows where
/// to eat. When no trip fits (day trips run five hours or more, so an evening
/// has none), it becomes a page about where to eat instead.
class TanovaDayTripsScreen extends StatelessWidget {
  const TanovaDayTripsScreen({
    super.key,
    required this.items,
    required this.destination,
    this.day,
    this.party,
    this.theme,
    this.meals = const [],
    this.windowLabel,
    this.onSeeFullDay,
  });

  final List<ServiceItem> items;
  final Destination destination;

  /// The date and party from the search, so a result can start a plan.
  final DateTime? day;
  final Party? party;

  /// The occasion they picked, or null for "Anything".
  final DayTheme? theme;

  /// Where to eat for the occasion.
  final List<Restaurant> meals;

  /// The time of day they chose ("Evening 17:00 – 22:00"), for the header.
  final String? windowLabel;

  /// Offered when nothing fits: search full-day trips instead.
  final VoidCallback? onSeeFullDay;

  @override
  Widget build(BuildContext context) {
    final hasTrips = items.isNotEmpty;
    return Scaffold(
      backgroundColor: context.brand.scaffold,
      appBar: LuxAppBar(
        title: destination.name,
        // With no trips but somewhere to eat, "No results" would be wrong.
        subtitle: theme == null
            ? Loc.alized.n_results(items.length)
            : !hasTrips && meals.isNotEmpty
            ? OccasionText.name(theme)
            : '${OccasionText.name(theme)} · ${Loc.alized.n_results(items.length)}',
      ),
      body: !hasTrips && meals.isEmpty
          ? EmptyState(
              icon: Icons.search_off,
              title: Loc.alized.no_results_title,
              message: Loc.alized.no_results_desc,
            )
          : hasTrips
          ? _withTrips(context)
          : _onlyMeals(context),
    );
  }

  // Trips, with somewhere to eat above them when the occasion has a meal.
  Widget _withTrips(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
    children: [
      if (meals.isNotEmpty) ...[
        _heading(context, Loc.alized.dt_eat_heading),
        const SizedBox(height: 12),
        LuxCarousel(
          bleed: 24,
          height: LuxCarousel.scaled(context, 214, text: 120),
          itemCount: meals.length,
          itemBuilder: (_, i) => _mealCard(context, meals[i], width: 196),
        ),
        const SizedBox(height: 26),
        _heading(context, Loc.alized.dt_trips_heading),
        const SizedBox(height: 12),
      ],
      for (final (i, item) in items.indexed) ...[
        if (i > 0) const SizedBox(height: 10),
        ServiceRowCard(
          item: item,
          showDestination: false,
          action: PillButton(
            label: Loc.alized.add_to_trip,
            icon: Icons.event_available_outlined,
            onTap: () => AddToPlanSheet.show(
              context,
              item,
              newPlanDate: day,
              party: party,
            ),
          ),
        ),
      ],
    ],
  );

  // No trips: the occasion, why, and a grid of tables.
  Widget _onlyMeals(BuildContext context) {
    final b = context.brand;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
      children: [
        _OccasionBanner(
          theme: theme,
          destination: destination,
          day: day,
          party: party,
          windowLabel: windowLabel,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 18, color: b.accentText),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                Loc.alized.dt_only_note,
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 13.5, height: 1.4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        _heading(context, Loc.alized.dt_only_heading),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, box) {
            const gap = 12.0;
            final cell = (box.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final r in meals)
                  SizedBox(
                    width: cell,
                    height: LuxCarousel.scaled(context, 214, text: 120),
                    child: _mealCard(context, r),
                  ),
              ],
            );
          },
        ),
        if (onSeeFullDay != null) ...[
          const SizedBox(height: 26),
          Center(
            child: LuxTonalButton(
              icon: Icons.wb_sunny_outlined,
              label: Loc.alized.dt_try_full_day,
              onTap: onSeeFullDay!,
            ),
          ),
        ],
      ],
    );
  }

  Widget _heading(BuildContext context, String text) => Semantics(
    header: true,
    child: Text(text, style: TextStyles(context).heading(fontSize: 22)),
  );

  Widget _mealCard(BuildContext context, Restaurant r, {double? width}) =>
      DiningCard(
        width: width,
        kicker: r.isOpenData ? null : Loc.alized.rest_pick,
        name: r.name,
        icon: DiningIcons.forCuisine(r.cuisine),
        image: r.cardImage(width: 500),
        logo: r.logo,
        detail: r.subtitle,
        status: r.hours,
        onTap: () =>
            showRestaurantSheet(context, r, placeNow: day ?? DateTime.now()),
      );
}

/// The top of the page when there are only tables: the occasion in large
/// type, and what was asked for as small pills.
class _OccasionBanner extends StatelessWidget {
  const _OccasionBanner({
    required this.theme,
    required this.destination,
    this.day,
    this.party,
    this.windowLabel,
  });

  final DayTheme? theme;
  final Destination destination;
  final DateTime? day;
  final Party? party;
  final String? windowLabel;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final base = b.isTanova ? b.ink : LuxColors.green;
    final second = b.isTanova ? const Color(0xFF2E2E2E) : LuxColors.greenHover;
    final glyph = b.isTanova ? Colors.white : LuxColors.gold;

    Widget pill(IconData icon, String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: glyph),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, second],
        ),
        borderRadius: BorderRadius.circular(LuxRadius.card + 6),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -22,
            bottom: -34,
            child: Icon(
              OccasionText.icon(theme),
              size: 168,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  child: Icon(OccasionText.icon(theme), size: 24, color: glyph),
                ),
                const SizedBox(height: 14),
                Text(
                  OccasionText.name(theme),
                  style: TextStyles(
                    context,
                  ).heading(fontSize: 30).copyWith(color: Colors.white),
                ),
                const SizedBox(height: 3),
                Text(
                  OccasionText.sub(theme),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    height: 1.35,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    pill(Icons.place_outlined, destination.name),
                    if (day != null)
                      pill(
                        Icons.calendar_today_outlined,
                        DateFormat('EEE d MMM').format(day!),
                      ),
                    if (windowLabel != null) pill(Icons.schedule, windowLabel!),
                    if (party != null)
                      pill(Icons.people_outline, partySummary(party!)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
