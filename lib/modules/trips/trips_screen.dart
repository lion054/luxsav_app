import 'dart:async';

import 'package:luxsav_companion/services/payment_sync.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/trip_card.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/trips/trip_import_screen.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/modules/booking/my_bookings_screen.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/widgets/bottom_top_move_animation_view.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// Trips and single bookings (an activity, stay, package or anything else
/// booked on its own), split into Upcoming and Finished and grouped by month.
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key, required this.animationController});

  final AnimationController animationController;

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  TripStatus _status = TripStatus.upcoming;

  /// The traveller's bookings on the portal; empty when signed out.
  List<PortalBooking> _bookings = const [];

  @override
  void initState() {
    widget.animationController.forward();
    super.initState();
    unawaited(PaymentSync.now());
    unawaited(_loadBookings());
  }

  Future<void> _loadBookings() async {
    final token = Get.find<AccountController>().token;
    if (token == null) return;
    try {
      final list = await CustomerApi.bookings(token);
      if (mounted) setState(() => _bookings = list);
    } on CustomerApiException catch (_) {
      // The trips still show; My bookings explains a failure.
    }
  }

  /// Bookings made on their own, not as part of a trip, and not cancelled.
  List<PortalBooking> _singles(List<TripPlan> trips) {
    final inTrips = {for (final t in trips) ...t.bookingCodes};
    return [
      for (final b in _bookings)
        if (!inTrips.contains(b.code) &&
            b.status != BookingStatus.cancelled &&
            b.startDate != null)
          b,
    ];
  }

  /// Still to come: it ends (or starts) today or later and isn't completed.
  static bool _bookingFinished(PortalBooking b) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = b.endDate ?? b.startDate!;
    return b.status == BookingStatus.completed || last.isBefore(today);
  }

  /// Upcoming: soonest first. Finished: most recent first.
  Map<DateTime, List<_Entry>> _byMonth(List<_Entry> entries) {
    entries.sort(
      (a, b) => _status == TripStatus.upcoming
          ? a.date.compareTo(b.date)
          : b.date.compareTo(a.date),
    );
    final groups = <DateTime, List<_Entry>>{};
    for (final e in entries) {
      (groups[DateTime(e.date.year, e.date.month)] ??= []).add(e);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PlansController>(builder: _build);
  }

  Widget _build(PlansController plans) {
    // Only booked and finished trips: drafts stay in Saved until they are
    // booked.
    bool inStatus(TripPlan p, TripStatus s) =>
        p.isFinished == (s == TripStatus.finished);
    final all = plans.trips;
    final trips = [
      for (final p in all)
        if (inStatus(p, _status)) p,
    ];
    final singles = _singles(all);
    bool singleIn(PortalBooking b, TripStatus s) =>
        _bookingFinished(b) == (s == TripStatus.finished);
    final groups = _byMonth([
      for (final t in trips) _Entry(t.startDate, plan: t),
      for (final b in singles)
        if (singleIn(b, _status)) _Entry(b.startDate!, booking: b),
    ]);

    final drafts = plans.drafts.length;
    return BottomTopMoveAnimationView(
      animationController: widget.animationController,
      child: LuxPage(
        scaffold: false,
        title: Loc.alized.trips,
        // Sample trips only exist in design builds; a real traveller's list is
        // their own.
        subtitle: Catalogue.usesPortal ? null : Loc.alized.sample_trips_note,
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 40),
        actions: [
          MorphAction(
            icon: Icons.qr_code_scanner,
            tooltip: Loc.alized.saved_import_trip,
            onPressed: () => TripImportScreen.open(),
          ),
        ],
        children: [
          _Segmented(
            value: _status,
            counts: {
              for (final s in TripStatus.values)
                s:
                    all.where((p) => inStatus(p, s)).length +
                    singles.where((b) => singleIn(b, s)).length,
            },
            onChanged: (s) => setState(() => _status = s),
          ),
          if (groups.isEmpty)
            EmptyState(
              icon: Icons.luggage_outlined,
              title: _status == TripStatus.upcoming
                  ? Loc.alized.trips_empty_booked
                  : Loc.alized.no_finished_trips,
              message: _status == TripStatus.upcoming
                  ? Loc.alized.trips_empty_booked_hint
                  : null,
              action: _status == TripStatus.upcoming
                  ? Column(
                      children: [
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.primaryColor,
                          ),
                          onPressed: () => Get.find<ShellController>().select(
                            ShellTab.tanova,
                          ),
                          child: Text(Loc.alized.plan_with_tanova),
                        ),
                        if (drafts > 0)
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primaryColor,
                            ),
                            onPressed: () => Get.find<ShellController>().select(
                              ShellTab.discover,
                            ),
                            child: Text(Loc.alized.trips_see_drafts),
                          ),
                      ],
                    )
                  : null,
            )
          else
            for (final entry in groups.entries) ...[
              const SizedBox(height: 22),
              Eyebrow(
                DateFormat('MMMM yyyy').format(entry.key),
                color: AppTheme.accentTextColor,
              ),
              const SizedBox(height: 10),
              for (final e in entry.value) ...[
                if (e.plan != null)
                  TripCard(plan: e.plan!)
                else
                  _BookingCard(booking: e.booking!),
                const SizedBox(height: 12),
              ],
            ],
        ],
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.value,
    required this.counts,
    required this.onChanged,
  });

  final TripStatus value;
  final Map<TripStatus, int> counts;
  final ValueChanged<TripStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(TripStatus s, String label) {
      final selected = s == value;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.control),
          onTap: () => onChanged(s),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppTheme.backgroundColor : Colors.transparent,
              borderRadius: BorderRadius.circular(LuxRadius.control),
              border: selected ? AppTheme.hairlineBorder : null,
            ),
            child: Text(
              '$label  ${counts[s]}',
              style: TextStyles(context).regular().copyWith(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected
                    ? AppTheme.primaryTextColor
                    : AppTheme.secondaryTextColor,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface,
        borderRadius: BorderRadius.circular(LuxRadius.control + 2),
      ),
      child: Row(
        children: [
          option(TripStatus.upcoming, Loc.alized.upcoming),
          option(TripStatus.finished, Loc.alized.finished),
        ],
      ),
    );
  }
}


/// A trip or a single booking, placed by the day it starts.
class _Entry {
  const _Entry(this.date, {this.plan, this.booking});

  final DateTime date;
  final TripPlan? plan;
  final PortalBooking? booking;
}

/// One thing booked on its own: what it is, when, for how many, and where
/// it stands. Opens My bookings, where it can be paid, rated or cancelled.
class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking});

  final PortalBooking booking;

  IconData get _icon => switch (booking.serviceType) {
    'hotel' || 'stay' => Icons.bed_outlined,
    'car' || 'transport' => Icons.directions_car_outlined,
    'event' => Icons.celebration_outlined,
    'space' => Icons.meeting_room_outlined,
    'boat' => Icons.sailing_outlined,
    _ => Icons.explore_outlined,
  };

  String get _status => switch (booking.status) {
    BookingStatus.awaitingPayment => Loc.alized.booking_status_awaiting,
    BookingStatus.partiallyPaid => Loc.alized.booking_status_partial,
    BookingStatus.paid => Loc.alized.booking_status_paid,
    BookingStatus.confirmed => Loc.alized.booking_status_confirmed,
    BookingStatus.completed => Loc.alized.booking_status_completed,
    BookingStatus.cancelled => Loc.alized.booking_status_cancelled,
    BookingStatus.unknown => '',
  };

  String get _when {
    final start = booking.startDate!;
    final end = booking.endDate;
    final f = DateFormat('EEE d MMM');
    if (end == null || DateUtils.isSameDay(start, end)) return f.format(start);
    return '${f.format(start)} – ${f.format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final good = b.status.isPaid;
    final guests = b.guests > 0
        ? ' · ${b.guests} ${b.guests == 1 ? 'guest' : 'guests'}'
        : '';
    return Material(
      color: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LuxRadius.card),
        side: AppTheme.hairlineBorder.top,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.card),
        onTap: () => Get.to(() => const MyBookingsScreen()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.isLightMode
                      ? LuxColors.tint
                      : LuxColors.darkSurface,
                  borderRadius: BorderRadius.circular(LuxRadius.control),
                ),
                child: Icon(_icon, color: AppTheme.primaryColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(context).regular().copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$_when$guests',
                      style: TextStyles(context).description().copyWith(
                        fontSize: 13,
                      ),
                    ),
                    if (_status.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        _status,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: good
                              ? AppTheme.primaryColor
                              : AppTheme.accentTextColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppTheme.secondaryTextColor),
            ],
          ),
        ),
      ),
    );
  }
}
