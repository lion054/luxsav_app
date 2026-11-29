import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';

/// A trip as a photo: the picture fills the whole card, with when it is and
/// whether it is booked on chips over it, and the name and dates at the foot.
/// Used on Trips and on Today.
class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.plan, this.compact = false});

  final TripPlan plan;

  /// The shorter card for Today's "your next trip".
  final bool compact;

  static const _radius = 22.0;

  /// Greys the photo of a finished trip.
  static const _grey = ColorFilter.matrix([
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  String get _dates {
    final s = plan.startDate;
    final e = plan.endDate;
    if (compact) return DateFormat('d MMM').format(s);
    if (plan.dayCount == 1) return DateFormat('d MMM').format(s);
    return s.month == e.month
        ? '${DateFormat('d').format(s)} – ${DateFormat('d MMM').format(e)}'
        : '${DateFormat('d MMM').format(s)} – ${DateFormat('d MMM').format(e)}';
  }

  @override
  Widget build(BuildContext context) {
    final daysAway = plan.startDate.difference(DateTime.now()).inDays;
    final finished = plan.isFinished || plan.status == PlanStatus.finished;
    final booked = plan.status == PlanStatus.booked;
    final image = plan.destination.image;
    final meta = [
      _dates,
      if (plan.nights > 0) Loc.alized.n_nights(plan.nights),
      if (!compact) Loc.alized.n_going(plan.party.size),
    ].join(' · ');
    final label = [
      plan.title,
      meta,
      if (!finished)
        booked ? Loc.alized.status_booked : Loc.alized.status_draft,
    ].join(', ');

    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: SizedBox(
            // Taller when the phone's text is large, so the words always fit.
            height:
                (compact ? 128 : 200) +
                90 *
                    (MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.8) -
                        1),
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: LuxColors.green),
                if (image != null)
                  finished
                      ? ColorFiltered(
                          colorFilter: _grey,
                          child: AdaptiveImage(image, fit: BoxFit.cover),
                        )
                      : AdaptiveImage(image, fit: BoxFit.cover),
                // Dark at the foot for the words, a little at the top for the chips.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0, 0.35, 1],
                      colors: [
                        Color(0x59000000),
                        Color(0x00000000),
                        Color(0xD9000000),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(compact ? 14 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (!finished && daysAway >= 0)
                            _Chip(Loc.alized.in_n_days(daysAway)),
                          const Spacer(),
                          if (!finished && !compact)
                            _Chip(
                              booked
                                  ? Loc.alized.status_booked
                                  : Loc.alized.status_draft,
                              filled: booked,
                            ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  plan.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyles(context)
                                      .heading(fontSize: compact ? 22 : 27)
                                      .copyWith(
                                        color: Colors.white,
                                        height: 1.1,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  meta,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    color: Color(0xE6FFFFFF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward,
                              size: 18,
                              color: LuxColors.charcoal,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // The tap target, above the picture so its ripple shows.
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(onTap: () => PlanEditorScreen.open(plan)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, {this.filled = false});

  final String text;

  /// A solid green chip (booked) rather than a white one.
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: filled ? LuxColors.green : Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 10.5,
        letterSpacing: 1.1,
        fontWeight: FontWeight.w600,
        color: filled ? Colors.white : LuxColors.charcoal,
      ),
    ),
  );
}
