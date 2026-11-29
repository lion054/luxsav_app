import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/modules/booking/my_bookings_screen.dart';
import 'package:luxsav_companion/config/app_config.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/booking/booking_screen.dart';
import 'package:luxsav_companion/modules/discover/destination_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/day_card.dart';
import 'package:luxsav_companion/modules/plan/day_context.dart';
import 'package:luxsav_companion/modules/tanova/day/day_map.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/modules/plan/plan_cards.dart';
import 'package:luxsav_companion/modules/plan/plan_export.dart';
import 'package:luxsav_companion/modules/plan/share_trip_sheet.dart';
import 'package:luxsav_companion/modules/tanova/tanova_chat_screen.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:luxsav_companion/widgets/pill_button.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';

/// A trip plan, day by day, and everything you can do to it: change who is
/// travelling, add several things to a day, split the group between
/// activities, move, swap, note, undo. The price and any problems update as
/// you go.
class PlanEditorScreen extends StatelessWidget {
  const PlanEditorScreen({
    super.key,
    required this.plan,
    this.day,
    this.whiteLabel = false,
  });

  final TripPlan plan;

  /// Set to show the plan as a day out: the stops first, a map further down,
  /// travel between stops and a warning where rain would spoil one.
  final DayContext? day;

  /// Opened from a LuxSav page such as Today: LuxSav's colours, not Tanova's.
  final bool whiteLabel;

  static Future<void>? open(
    TripPlan plan, {
    DayContext? day,
    bool whiteLabel = false,
  }) => Get.to(
    () => PlanEditorScreen(plan: plan, day: day, whiteLabel: whiteLabel),
  );

  /// Planning is Tanova's: black and white, including its sheets and dialogs.
  /// Booking, pushed from here, is outside the scope, so LuxSav's green returns.
  @override
  Widget build(BuildContext context) => TanovaScope(
    child: _PlanEditor(plan: plan, day: day),
  );
}

class _PlanEditor extends StatefulWidget {
  const _PlanEditor({required this.plan, this.day});

  final TripPlan plan;
  final DayContext? day;

  @override
  State<_PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends State<_PlanEditor> {
  late final PlanController _c = PlanController(widget.plan);

  Future<void> _editParty() async {
    final party = await PartySheet.show(context, _c.plan.party);
    if (party != null) _c.setParty(party);
  }

  Future<void> _onMenu(String value, PlanController c) async {
    switch (value) {
      case 'ask':
        Get.to(() => TanovaChatScreen(plan: c));
      case 'replan':
        c.replan();
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(Loc.alized.replan_hint),
              action: SnackBarAction(label: Loc.alized.undo, onPressed: c.undo),
            ),
          );
      case 'share':
        await ShareTripSheet.show(context, c.plan);
      case 'copy':
        await Clipboard.setData(ClipboardData(text: PlanExport.text(c.plan)));
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(Loc.alized.itinerary_copied)));
      case 'save':
        _saveGated();
      case 'reset':
        c.reset();
    }
  }

  /// Saving a trip needs an account, so the trip is safe on every device.
  void _saveGated() =>
      AuthGate.run(context, reason: Loc.alized.auth_reason_save, action: _save);

  Future<void> _save() async {
    await _c.save();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(Loc.alized.plan_saved)));
  }

  void _book() => AuthGate.run(
    context,
    reason: Loc.alized.auth_reason_book,
    action: _openBooking,
  );

  void _openBooking() {
    final plan = _c.plan;
    // Live, getting around is priced in the booking's own Getting around
    // section, so a car kept on the plan is not counted twice.
    bool counted(QuoteLine l) =>
        l.amount > 0 &&
        !(TsokaTripService.isLive && l.kind == QuoteKind.transport);
    final lines = _c.quote.lines.where(counted).toList();
    Get.to(
      () => BookingScreen(
        title: plan.title,
        subtitle:
            '${plan.destination.name}, ${plan.destination.country} · ${partySummary(plan.party)}',
        lines: [
          for (final l in lines)
            (
              label: l.dayIndex == null
                  ? '${l.label} · ${Loc.alized.n_nights(plan.nights)}'
                  : '${PlanTexts.day(l.dayIndex!)} · ${l.label}',
              amount: l.amount,
            ),
        ],
        total: lines.fold<double>(0, (sum, l) => sum + l.amount),
        plan: plan,
      ),
    );
  }

  /// Each booking of the trip is rated on its own, as a real review, from
  /// My bookings.
  void _rate() => Get.to(() => const MyBookingsScreen());

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PlanController>(
      init: _c,
      global: false,
      builder: (c) {
        final plan = c.plan;
        final day = widget.day;
        return Scaffold(
          backgroundColor: context.brand.scaffold,
          body: CustomScrollView(
            slivers: [
              if (day == null) _appBar(context, c) else _dayAppBar(context, c),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 120),
                sliver: SliverList.list(
                  children: [
                    if (day == null) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Eyebrow(
                                  plan.destination.country,
                                  color: context.brand.accentText,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${PlanTexts.date(plan.startDate)} – ${PlanTexts.date(plan.endDate)} · ${Loc.alized.n_nights(plan.nights)}',
                                  style: TextStyles(context).regular().copyWith(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Sharing is one tap from the top of every trip.
                          PillButton(
                            label: Loc.alized.share_text,
                            icon: Icons.ios_share,
                            onTap: () => ShareTripSheet.show(context, plan),
                          ),
                        ],
                      ),
                    ] else
                      _dayHeading(context, c),
                    // A day out leads with its stops; a trip leads with who and
                    // how much, then the days.
                    if (day != null) ...[
                      const SizedBox(height: 18),
                      ..._dayCards(c, day),
                      const SizedBox(height: 24),
                    ],
                    ..._summary(context, c),
                    if (day == null) ..._dayCards(c, null),
                    if (c.editable && day == null) ...[
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: c.addDay,
                          icon: const Icon(Icons.add),
                          label: Text(Loc.alized.add_day),
                        ),
                      ),
                    ],
                    if (plan.unscheduled.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      PlanTray(controller: c),
                    ],
                    if (plan.nights > 0) ...[
                      const SizedBox(height: 24),
                      PlanStaySection(controller: c),
                    ],
                    // Live, getting around is chosen once, when booking
                    // (the booking's Getting around), never here as well.
                    if (day == null &&
                        !TsokaTripService.isLive &&
                        (plan.nights > 0 || plan.transports.isNotEmpty)) ...[
                      const SizedBox(height: 24),
                      PlanTransportSection(controller: c),
                    ],
                    // The map: below everything else and scrolling with the
                    // page, not pinned over it — the stops are what matters,
                    // the map is just to place them.
                    if (day != null) ...[
                      const SizedBox(height: 24),
                      _mapSection(context, c, day),
                    ],
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: _bottomBar(context, c),
        );
      },
    );
  }

  /// The banners, who is going, the price and anything that needs fixing.
  List<Widget> _summary(BuildContext context, PlanController c) {
    final plan = c.plan;
    return [
      const SizedBox(height: 14),
      ..._banners(context, c),
      PartySummaryCard(
        party: plan.party,
        onTap: c.editable ? _editParty : () {},
      ),
      const SizedBox(height: 14),
      PlanViewAsBar(controller: c),
      if (plan.party.size > 1) const SizedBox(height: 14),
      PlanBudgetCard(controller: c),
      if (c.issues.isNotEmpty) ...[
        const SizedBox(height: 14),
        PlanIssuesCard(controller: c),
      ],
    ];
  }

  /// One card per day.
  List<Widget> _dayCards(PlanController c, DayContext? day) => [
    for (var d = 0; d < c.plan.days.length; d++) ...[
      if (day == null) const SizedBox(height: 28),
      PlanDayCard(key: ValueKey('day-$d'), controller: c, index: d, day: day),
    ],
  ];

  /// Compact bar for a day out: the map below is the picture.
  Widget _dayAppBar(BuildContext context, PlanController c) {
    final b = context.brand;
    return SliverAppBar(
      pinned: true,
      backgroundColor: b.scaffold,
      surfaceTintColor: Colors.transparent,
      foregroundColor: b.text,
      elevation: 0,
      titleSpacing: 0,
      title: Text(
        c.plan.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyles(context).heading(fontSize: 22),
      ),
      actions: [
        if (c.editable) ...[
          IconButton(
            tooltip: Loc.alized.undo,
            icon: const Icon(Icons.undo),
            onPressed: c.canUndo ? c.undo : null,
          ),
          IconButton(
            tooltip: Loc.alized.redo,
            icon: const Icon(Icons.redo),
            onPressed: c.canRedo ? c.redo : null,
          ),
        ],
        IconButton(
          tooltip: Loc.alized.share_trip_title,
          icon: const Icon(Icons.ios_share),
          onPressed: () => ShareTripSheet.show(context, c.plan),
        ),
        PopupMenuButton<String>(
          tooltip: '',
          icon: const Icon(Icons.more_horiz),
          color: b.surface,
          onSelected: (v) => _onMenu(v, c),
          itemBuilder: (_) => [
            if (c.editable)
              if (Features.concierge)
                PopupMenuItem(value: 'ask', child: Text(Loc.alized.ask_tanova)),
            if (c.editable)
              PopupMenuItem(
                value: 'replan',
                child: Text(Loc.alized.replan_rest),
              ),
            PopupMenuItem(
              value: 'share',
              child: Text(Loc.alized.share_trip_title),
            ),
            PopupMenuItem(
              value: 'copy',
              child: Text(Loc.alized.share_itinerary),
            ),
            if (c.editable && !c.isSaved)
              PopupMenuItem(value: 'save', child: Text(Loc.alized.save_plan)),
            if (c.editable && c.changed)
              PopupMenuItem(value: 'reset', child: Text(Loc.alized.reset_plan)),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  /// The map, below the stops and scrolling with the rest of the page rather
  /// than pinned over it, so it doesn't eat into the room the stops need.
  Widget _mapSection(BuildContext context, PlanController c, DayContext day) {
    final option = DayPlanner.describe(c.plan, day.weather);
    final located = option.stops.any((s) => s.item.service.location != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: Loc.alized.location,
          padding: const EdgeInsets.only(bottom: 10),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          child: DayMap(
            stops: option.stops,
            focus: day.focus,
            me: day.me,
            centre: c.plan.destination.location,
            height: 220,
          ),
        ),
        if (!located) ...[
          const SizedBox(height: 8),
          Text(
            Loc.alized.dp_no_positions,
            style: TextStyles(context).description().copyWith(fontSize: 12),
          ),
        ],
      ],
    );
  }

  /// "Sun 20 Sep · 3:00 PM – 7:00 PM": what day, and over what hours.
  Widget _dayHeading(BuildContext context, PlanController c) {
    final plan = c.plan;
    final option = DayPlanner.describe(plan, widget.day?.weather);
    final stops = option.stops;
    String t(int m) => PlanTexts.time(m);
    final span = stops.isEmpty
        ? ''
        : ' · ${t(stops.first.startMinutes)} – ${t(stops.last.endMinutes)}';
    return Text(
      '${PlanTexts.date(plan.startDate)}$span',
      style: TextStyles(
        context,
      ).regular().copyWith(fontSize: 14.5, fontWeight: FontWeight.w500),
    );
  }

  List<Widget> _banners(BuildContext context, PlanController c) {
    Widget note(String text, {Widget? action}) => Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.brand.fill,
        borderRadius: BorderRadius.circular(LuxRadius.card),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyles(context).regular().copyWith(fontSize: 13.5),
            ),
          ),
          if (action != null) action,
        ],
      ),
    );

    if (!c.editable) return [note(Loc.alized.finished_readonly)];
    return [
      if (!c.isSaved)
        note(
          Loc.alized.unsaved_plan_hint,
          action: TextButton(
            onPressed: _saveGated,
            child: Text(Loc.alized.save_plan),
          ),
        ),
      if (c.plan.status == PlanStatus.booked || c.plan.awaitingPayment)
        note(Loc.alized.booked_changes_note),
      for (final (traveller, date) in c.plan.birthdaysDuring)
        note(
          Loc.alized.plan_birthday_note(
            traveller.firstName,
            PlanTexts.date(date),
          ),
        ),
    ];
  }

  Widget _appBar(BuildContext context, PlanController c) => SliverAppBar(
    expandedHeight: 220,
    pinned: true,
    stretch: true,
    backgroundColor: context.brand.ink,
    surfaceTintColor: Colors.transparent,
    automaticallyImplyLeading: false,
    leading: const Padding(
      padding: EdgeInsets.all(8),
      child: PhotoBackButton(),
    ),
    actions: [
      if (c.editable) ...[
        _RoundAction(
          icon: Icons.undo,
          tooltip: Loc.alized.undo,
          onTap: c.canUndo ? c.undo : null,
        ),
        _RoundAction(
          icon: Icons.redo,
          tooltip: Loc.alized.redo,
          onTap: c.canRedo ? c.redo : null,
        ),
      ],
      PopupMenuButton<String>(
        tooltip: '',
        icon: const _RoundIcon(Icons.more_horiz),
        color: context.brand.surface,
        onSelected: (v) => _onMenu(v, c),
        itemBuilder: (_) => [
          if (c.editable)
            if (Features.concierge)
              PopupMenuItem(value: 'ask', child: Text(Loc.alized.ask_tanova)),
          if (c.editable)
            PopupMenuItem(value: 'replan', child: Text(Loc.alized.replan_rest)),
          PopupMenuItem(
            value: 'share',
            child: Text(Loc.alized.share_trip_title),
          ),
          PopupMenuItem(value: 'copy', child: Text(Loc.alized.share_itinerary)),
          if (c.editable && !c.isSaved)
            PopupMenuItem(value: 'save', child: Text(Loc.alized.save_plan)),
          if (c.editable && c.changed)
            PopupMenuItem(value: 'reset', child: Text(Loc.alized.reset_plan)),
        ],
      ),
      const SizedBox(width: 4),
    ],
    flexibleSpace: Stack(
      fit: StackFit.expand,
      children: [
        FlexibleSpaceBar(
          stretchModes: const [StretchMode.zoomBackground],
          background: Stack(
            fit: StackFit.expand,
            children: [
              if (c.plan.destination.image != null)
                AdaptiveImage(c.plan.destination.image!, fit: BoxFit.cover),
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
        // The title morphs with the bar: large over the photo at rest, small
        // between the back button and the actions once collapsed, so it never
        // runs under them.
        _CollapsingTitle(
          title: c.plan.title,
          actionsWidth: (c.editable ? 3 : 1) * 46.0 + 12,
        ),
      ],
    ),
  );

  Widget _bottomBar(BuildContext context, PlanController c) {
    final plan = c.plan;
    final q = c.quote;
    final viewAs = c.viewAs;
    final errors = c.issues.where((i) => i.isError).length;
    final total = viewAs == null ? q.total : q.forTraveller(viewAs);

    Widget actions() {
      if (!c.editable) {
        return Row(
          children: [
            Expanded(
              child: CommonButton(
                buttonText: Loc.alized.rebook_trip,
                isOutlined: true,
                onTap: () => Get.to(
                  () => DestinationScreen(destination: plan.destination),
                ),
              ),
            ),
            if (TsokaTripService.isLive) ...[
              const SizedBox(width: 10),
              Expanded(
                child: CommonButton(
                  buttonText: Loc.alized.rate_trip,
                  onTap: _rate,
                ),
              ),
            ],
          ],
        );
      }
      if (plan.awaitingPayment) {
        // Booked on Tanova, waiting for the money: pay it from My bookings;
        // the trip turns booked by itself once LuxSav has it.
        return Row(
          children: [
            Icon(Icons.schedule_rounded, color: context.brand.accentText),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Loc.alized.booking_status_awaiting,
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    Loc.alized.booked_ref(plan.bookingRef ?? ''),
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 130,
              child: CommonButton(
                buttonText: Loc.alized.booking_pay_now,
                onTap: () => Get.to(() => const MyBookingsScreen()),
              ),
            ),
          ],
        );
      }
      if (plan.status == PlanStatus.booked) {
        return Row(
          children: [
            Icon(Icons.check_circle, color: context.brand.ink),
            const SizedBox(width: 8),
            Text(
              Loc.alized.booked_ref(plan.bookingRef ?? ''),
              style: TextStyles(
                context,
              ).regular().copyWith(fontSize: 14.5, fontWeight: FontWeight.w600),
            ),
          ],
        );
      }
      return Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ServiceLabels.money(total),
                  style: TextStyles(context).price(fontSize: 26),
                ),
                Text(
                  errors > 0
                      ? Loc.alized.n_to_fix(errors)
                      : viewAs != null
                      ? Loc.alized.share_of_total(plan.party.label(viewAs))
                      : '${ServiceLabels.money(q.perPerson)} ${Loc.alized.unit_per_person}',
                  style: TextStyles(context).description().copyWith(
                    fontSize: 12.5,
                    color: errors > 0 ? context.brand.error : null,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 150,
            child: Opacity(
              opacity: errors > 0 ? 0.45 : 1,
              child: CommonButton(
                buttonText: Loc.alized.book_now,
                isClickable: errors == 0,
                onTap: errors == 0 ? _book : null,
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: context.brand.surface,
        border: Border(top: BorderSide(color: context.brand.hairline)),
      ),
      child: actions(),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon(this.icon, {this.enabled = true});

  final IconData icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: enabled ? 1 : 0.5),
      shape: BoxShape.circle,
    ),
    child: Icon(
      icon,
      size: 20,
      color: LuxColors.charcoal.withValues(alpha: enabled ? 1 : 0.4),
    ),
  );
}

/// The plan's title inside the photo header: it grows and shrinks with the bar
/// and keeps clear of the back button and the actions.
class _CollapsingTitle extends StatelessWidget {
  const _CollapsingTitle({required this.title, required this.actionsWidth});

  final String title;
  final double actionsWidth;

  @override
  Widget build(BuildContext context) {
    final settings = context
        .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    final range = settings == null
        ? 0.0
        : settings.maxExtent - settings.minExtent;
    // 1 at rest, 0 collapsed.
    final t = settings == null || range <= 0
        ? 1.0
        : ((settings.currentExtent - settings.minExtent) / range).clamp(
            0.0,
            1.0,
          );
    final e = Curves.easeOutCubic.transform(t);
    double lerp(double a, double b) => a + (b - a) * e;
    return Positioned(
      left: lerp(64, 24),
      right: lerp(actionsWidth, 24),
      bottom: lerp(16, 18),
      child: Text(
        title,
        maxLines: t > 0.5 ? 2 : 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyles(context)
            .heading(fontSize: lerp(21, 32))
            .copyWith(color: LuxColors.white, height: 1.1),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.icon, required this.tooltip, this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
    child: Tooltip(
      message: tooltip,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: _RoundIcon(icon, enabled: onTap != null),
      ),
    ),
  );
}
