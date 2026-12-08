import 'dart:async';

import 'package:luxsav_companion/modules/club/luxury_club_sheet.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:luxsav_companion/config/app_config.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:flutter/services.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/modules/tanova/day/occasion_widgets.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/modules/tanova/tanova_hub_parts.dart';
import 'package:luxsav_companion/modules/tanova/tanova_chat_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_day_trips_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_results_screen.dart';
import 'package:luxsav_companion/widgets/bottom_top_move_animation_view.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/common_card.dart';
import 'package:luxsav_companion/widgets/lux_pickers.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// Tanova's planner. Ported from the `luxsav_app` scaffold and aligned to the
/// luxsav.com planner (see [TanovaController]).
class TanovaScreen extends StatefulWidget {
  final AnimationController animationController;

  const TanovaScreen({super.key, required this.animationController});

  @override
  State<TanovaScreen> createState() => _TanovaScreenState();
}

class _TanovaScreenState extends State<TanovaScreen> {
  final _budgetController = TextEditingController();
  final _budgetFocus = FocusNode();

  /// What is typed over the destinations, to find one among many.
  final _placeSearch = TextEditingController();
  String _placeQuery = '';

  @override
  void initState() {
    final c = Get.put(TanovaController(), permanent: true);
    final currency = Get.find<CurrencyController>();
    _budgetController.text = currency.number(c.budget);
    // Once they leave the field, it shows the budget that will really be
    // used: under the minimum it is raised, and the field must say so.
    _budgetFocus.addListener(() {
      if (!_budgetFocus.hasFocus && mounted) {
        setState(() => _budgetController.text = currency.number(c.budget));
      }
    });
    widget.animationController.forward();
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) MeetTanova.showOnce(context);
    });
  }

  @override
  void dispose() {
    _budgetFocus.dispose();
    _budgetController.dispose();
    _placeSearch.dispose();
    super.dispose();
  }

  String _windowLabel(DayWindow w) => switch (w.id) {
    'morning' => Loc.alized.morning_window,
    'afternoon' => Loc.alized.afternoon_window,
    'evening' => Loc.alized.dp_when_evening,
    'any' => 'Any time',
    _ => Loc.alized.full_day_window,
  };

  @override
  Widget build(BuildContext context) {
    return BottomTopMoveAnimationView(
      animationController: widget.animationController,
      child: GetBuilder<TanovaController>(
        builder: (c) => Column(
          children: [
            Expanded(
              child: LuxPage(
                scaffold: false,
                title: Loc.alized.plan_with_tanova,
                largeSize: 30,
                // The wordmark stays; the large title is for the top of the page.
                leading: const Padding(
                  padding: EdgeInsets.only(left: 12),
                  child: TanovaWordmark(height: 20),
                ),
                leadingWidth: 100,
                titleWhenCollapsed: false,
                actions: [
                  if (Features.concierge)
                    MorphAction(
                      icon: Icons.chat_bubble_outline,
                      tooltip: Loc.alized.ask_tanova,
                      onPressed: () => Get.to(() => const TanovaChatScreen()),
                    ),
                ],
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  const PlanMyDayCard(),
                  const SizedBox(height: 30),
                  Text(
                    Loc.alized.hub_plan_trip,
                    style: TextStyles(context).heading(fontSize: 26),
                  ),
                  const SizedBox(height: 14),
                  _TripTypeToggle(value: c.tripType, onChanged: c.setTripType),
                  const SizedBox(height: 22),
                  _label(context, Loc.alized.trip_where),
                  _destinationPicker(context, c),
                  const SizedBox(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _travellers(context, c)),
                      const SizedBox(width: 12),
                      Expanded(child: _dates(context, c)),
                    ],
                  ),
                  if (c.tripType == TripType.dayTrip) ...[
                    const SizedBox(height: 18),
                    _label(context, Loc.alized.dp_occasion_label),
                    OccasionChips(selected: c.theme, onPick: c.setTheme),
                    const SizedBox(height: 18),
                    _label(context, Loc.alized.time_of_day_label),
                    _DayWindowPicker(
                      selected: c.dayWindow,
                      onSelect: c.setDayWindow,
                      label: _windowLabel,
                    ),
                  ],
                  const SizedBox(height: 22),
                  _budget(context, c),
                  const RecentPlans(),
                  const SizedBox(height: 28),
                  const Center(child: TanovaEndorsement()),
                ],
              ),
            ),
            _buildBar(context, c),
          ],
        ),
      ),
    );
  }

  /// Always in reach: the button, and one line about what is missing.
  Widget _buildBar(BuildContext context, TanovaController c) => Container(
    padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
    decoration: BoxDecoration(
      color: context.brand.scaffold,
      border: Border(top: BorderSide(color: context.brand.hairline)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!c.canBuild)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              Loc.alized.trip_hint_incomplete,
              style: TextStyles(context).description().copyWith(fontSize: 12.5),
            ),
          ),
        Opacity(
          opacity: c.canBuild ? 1 : 0.45,
          child: CommonButton(
            buttonText: Loc.alized.build_itinerary,
            buttonTextWidget: c.isBuilding
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : null,
            isClickable: c.canBuild && !c.isBuilding,
            onTap: () => _showPlan(context, c),
          ),
        ),
        ClubAllowance(kind: _kind(c)),
      ],
    ),
  );

  Widget _label(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: TextStyles(context).bold().copyWith(fontSize: 15)),
  );

  /// The places, as photos: pick one. People choose from what they see;
  /// with many to choose from, a name or a country typed above narrows them.
  /// The one chosen stays in the row whatever is typed.
  Widget _destinationPicker(BuildContext context, TanovaController c) {
    final b = context.brand;
    final q = _placeQuery.trim().toLowerCase();
    final places = [
      for (final d in Catalogue.destinations)
        if (q.isEmpty ||
            d.id == c.destination?.id ||
            d.name.toLowerCase().contains(q) ||
            d.country.toLowerCase().contains(q))
          d,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 46,
          padding: const EdgeInsets.only(left: 12, right: 2),
          decoration: BoxDecoration(
            color: b.surface,
            borderRadius: BorderRadius.circular(LuxRadius.card),
            border: b.hairlineBorder,
          ),
          child: Row(
            children: [
              Icon(Icons.search, size: 20, color: b.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _placeSearch,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) => setState(() => _placeQuery = v),
                  style: TextStyles(context).regular().copyWith(fontSize: 15),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    hintText: Loc.alized.search_destinations_hint,
                    hintStyle: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 15),
                  ),
                ),
              ),
              if (_placeQuery.isNotEmpty)
                IconButton(
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).deleteButtonTooltip,
                  icon: Icon(Icons.close_rounded, color: b.textSecondary),
                  onPressed: () => setState(() {
                    _placeSearch.clear();
                    _placeQuery = '';
                  }),
                )
              else
                const SizedBox(width: 10),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (places.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
              Loc.alized.no_destination_match(_placeQuery.trim()),
              style: TextStyles(context).description().copyWith(fontSize: 14),
            ),
          )
        else
          SizedBox(
            height: 172,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: places.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _DestinationTile(
                destination: places[i],
                selected: c.destination?.id == places[i].id,
                onTap: () => c.destination?.id == places[i].id
                    ? c.clearDestination()
                    : c.pickDestination(places[i]),
              ),
            ),
          ),
      ],
    );
  }

  Widget _travellers(BuildContext context, TanovaController c) {
    return PartySummaryCard(
      party: c.party,
      compact: true,
      onTap: () async {
        final edited = await PartySheet.show(context, c.party);
        if (edited != null) c.setParty(edited);
      },
    );
  }

  Widget _dates(BuildContext context, TanovaController c) {
    final fmt = DateFormat('d MMM');
    final String text;
    if (c.tripType == TripType.multiDay) {
      text = c.dateRange == null
          ? Loc.alized.choose_dates
          : '${fmt.format(c.dateRange!.start)} – ${fmt.format(c.dateRange!.end)}';
    } else {
      text = c.day == null
          ? Loc.alized.choose_day
          : DateFormat('EEE d MMM').format(c.day!);
    }
    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: () => _pickDates(context, c),
      child: CommonCard(
        color: context.brand.surface,
        radius: LuxRadius.card,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Loc.alized.dates_label,
                style: TextStyles(context).description().copyWith(fontSize: 13),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: context.brand.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(context).regular().copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDates(BuildContext context, TanovaController c) async {
    final now = DateTime.now();
    final last = now.add(const Duration(days: 540));
    if (c.tripType == TripType.multiDay) {
      final picked = await LuxDatePicker.pickRange(
        context,
        first: now,
        last: last,
        initial: c.dateRange,
      );
      if (picked != null) c.setDateRange(picked);
    } else {
      final picked = await LuxDatePicker.pickDay(
        context,
        first: now,
        last: last,
        initial: c.day ?? now.add(const Duration(days: 7)),
      );
      if (picked != null) c.setDay(picked);
    }
  }

  static const _quickBudgets = [500.0, 1000.0, 2000.0, 5000.0, 10000.0];

  Widget _budget(BuildContext context, TanovaController c) {
    final currency = Get.find<CurrencyController>();
    final b = context.brand;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context, Loc.alized.budget_label),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: b.surface,
            borderRadius: BorderRadius.circular(LuxRadius.card),
            border: b.hairlineBorder,
          ),
          child: Row(
            children: [
              Text(
                currency.symbol,
                style: TextStyles(context).price(fontSize: 24),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _budgetController,
                  focusNode: _budgetFocus,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (v) {
                    final local = double.tryParse(v) ?? 0;
                    c.setBudget(currency.toUsd(local));
                  },
                  style: TextStyles(context).price(fontSize: 24),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: '0',
                    hintStyle: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 24),
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  Loc.alized.budget_hint,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        if ((double.tryParse(
                  _budgetController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
                ) ??
                0) <
            currency.convert(TanovaController.minBudget).floorToDouble())
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              Loc.alized.budget_min_note(
                currency.format(TanovaController.minBudget),
              ),
              style: TextStyles(
                context,
              ).description().copyWith(fontSize: 12.5, color: b.error),
            ),
          ),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _quickBudgets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final v = _quickBudgets[i];
              return _Chip(
                label: currency.format(v),
                selected: c.budget == v,
                onTap: () {
                  _budgetController.text = currency.number(v);
                  c.setBudget(v);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  PlanKind _kind(TanovaController c) =>
      c.tripType == TripType.multiDay ? PlanKind.trip : PlanKind.day;

  Future<void> _showPlan(BuildContext context, TanovaController c) async {
    // Free travellers build seven of each a week; #LuxuryClub, any number.
    if (!await clubAllows(context, _kind(c))) return;
    if (!mounted || !context.mounted) return;
    await c.buildItineraries();
    if (!mounted || !context.mounted) return;
    if (c.searchFailed) {
      _unreachable(context);
      return;
    }
    if (c.tripType == TripType.multiDay) {
      unawaited(LuxuryClubController.maybe?.recordPlan(PlanKind.trip));
      final r = c.results();
      Get.to(
        () => TanovaScope(
          child: TanovaResultsScreen(packages: r.built, readyMade: r.ready),
        ),
      );
    } else {
      _showDayTrips(c);
    }
  }

  /// Day-trip results. With nothing that fits the time (an evening has no
  /// five-hour trips), it offers a way into full-day trips.
  Future<void> _showDayTrips(TanovaController c, {bool replace = false}) async {
    final window = c.dayWindow;
    final found = await c.loadDayTrips();
    if (!mounted) return;
    if (found == null) {
      _unreachable(context);
      return;
    }
    if (!replace) {
      unawaited(LuxuryClubController.maybe?.recordPlan(PlanKind.day));
    }
    final items = found.trips;
    (replace ? Get.off : Get.to)(
      () => TanovaScope(
        child: TanovaDayTripsScreen(
          destination: c.destination!,
          items: items,
          day: c.day,
          party: c.party,
          theme: c.theme,
          meals: found.restaurants,
          windowLabel: window == null || window.id == 'any'
              ? null
              : '${_windowLabel(window)} ${window.start} – ${window.end}',
          onSeeFullDay: items.isEmpty && window?.id != 'full_day'
              ? () {
                  c.setDayWindow(
                    TanovaController.dayWindows.firstWhere(
                      (w) => w.id == 'full_day',
                    ),
                  );
                  _showDayTrips(c, replace: true);
                }
              : null,
        ),
      ),
    );
  }

  void _unreachable(BuildContext context) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(Loc.alized.tanova_unreachable)));
}

class _TripTypeToggle extends StatelessWidget {
  const _TripTypeToggle({required this.value, required this.onChanged});

  final TripType value;
  final ValueChanged<TripType> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(TripType type, String label) {
      final selected = value == type;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => onChanged(type),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? context.brand.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(
              label.toUpperCase(),
              style: TextStyles(context).regular().copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.6,
                color: selected ? context.brand.onPrimary : context.brand.text,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.brand.fill,
        borderRadius: BorderRadius.circular(LuxRadius.control + 2),
      ),
      child: Row(
        children: [
          option(TripType.multiDay, Loc.alized.multi_day),
          option(TripType.dayTrip, Loc.alized.day_trip),
        ],
      ),
    );
  }
}

class _DestinationTile extends StatelessWidget {
  const _DestinationTile({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      selected: selected,
      label: '${destination.name}, ${destination.country}',
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card + 4),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 128,
            padding: EdgeInsets.all(selected ? 3 : 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LuxRadius.card + 4),
              border: Border.all(
                color: selected ? b.primary : Colors.transparent,
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(LuxRadius.card),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: b.ink),
                  if (destination.image != null)
                    AdaptiveImage(destination.image!, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.4, 1],
                        colors: [Color(0x00000000), Color(0xCC000000)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Text(
                      destination.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(
                        context,
                      ).heading(fontSize: 19).copyWith(color: Colors.white),
                    ),
                  ),
                  if (selected)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: b.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.check, size: 16, color: b.onPrimary),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? context.brand.primary : context.brand.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? context.brand.primary : context.brand.hairline,
          ),
        ),
        child: Text(
          label,
          style: TextStyles(context).regular().copyWith(
            fontSize: 14,
            color: selected ? context.brand.onPrimary : context.brand.text,
          ),
        ),
      ),
    );
  }
}

/// Morning, afternoon or the whole day: three tall cards side by side, each
/// with its own sun, its name and its hours, so the choice reads at a glance.
class _DayWindowPicker extends StatelessWidget {
  const _DayWindowPicker({
    required this.selected,
    required this.onSelect,
    required this.label,
  });

  final DayWindow? selected;
  final ValueChanged<DayWindow> onSelect;
  final String Function(DayWindow) label;

  static IconData _icon(DayWindow w) => switch (w.id) {
    'morning' => PhosphorIconsLight.sunHorizon,
    'afternoon' => PhosphorIconsLight.sun,
    'evening' => PhosphorIconsLight.moonStars,
    'any' => PhosphorIconsLight.clock,
    _ => PhosphorIconsLight.sunDim,
  };

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    // Equal-height cards in a list: the row is as tall as its tallest card.
    Widget card(DayWindow w) => Semantics(
      button: true,
      selected: selected?.id == w.id,
      label: '${label(w)}, ${w.start} to ${w.end}',
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          onTap: () => onSelect(w),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
            decoration: BoxDecoration(
              color: selected?.id == w.id ? b.primary : b.surface,
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: Border.all(
                color: selected?.id == w.id ? b.primary : b.hairline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _icon(w),
                  size: 26,
                  color: selected?.id == w.id ? b.onPrimary : b.text,
                ),
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label(w),
                    maxLines: 1,
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: selected?.id == w.id ? b.onPrimary : b.text,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    w.id == 'any'
                        ? 'Every trip that day, at its own time'
                        : '${w.start} – ${w.end}',
                    maxLines: 1,
                    style: TextStyles(context).description().copyWith(
                      fontSize: 12.5,
                      color: selected?.id == w.id
                          ? b.onPrimary.withValues(alpha: 0.8)
                          : b.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // "Any time" across the top, then two to a row, so the windows still
    // read well on a phone.
    final windows = [
      for (final w in TanovaController.searchWindows)
        if (w.id != 'any') w,
    ];
    return Column(
      children: [
        card(TanovaController.anyTime),
        const SizedBox(height: 10),
        for (var i = 0; i < windows.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: card(windows[i])),
                const SizedBox(width: 10),
                Expanded(
                  child: i + 1 < windows.length
                      ? card(windows[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
