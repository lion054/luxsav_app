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
import 'package:luxsav_companion/widgets/bottom_top_move_animation_view.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// Trips, split into Upcoming and Finished and grouped by month.
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key, required this.animationController});

  final AnimationController animationController;

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  TripStatus _status = TripStatus.upcoming;

  @override
  void initState() {
    widget.animationController.forward();
    super.initState();
    unawaited(PaymentSync.now());
  }

  /// Upcoming: soonest first. Finished: most recent first.
  Map<DateTime, List<TripPlan>> _byMonth(List<TripPlan> trips) {
    trips.sort(
      (a, b) => _status == TripStatus.upcoming
          ? a.startDate.compareTo(b.startDate)
          : b.startDate.compareTo(a.startDate),
    );
    final groups = <DateTime, List<TripPlan>>{};
    for (final t in trips) {
      (groups[DateTime(t.startDate.year, t.startDate.month)] ??= []).add(t);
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
    final groups = _byMonth(trips);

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
                s: all.where((p) => inStatus(p, s)).length,
            },
            onChanged: (s) => setState(() => _status = s),
          ),
          if (trips.isEmpty)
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
              for (final plan in entry.value) ...[
                TripCard(plan: plan),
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
