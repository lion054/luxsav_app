import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/day_context.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/weather_service.dart';

/// The numbered dot on a stop, matching its pin on the map. Tapping it shows
/// the stop on the map.
class StopNumber extends StatelessWidget {
  const StopNumber({
    super.key,
    required this.number,
    required this.day,
    required this.itemId,
  });

  final int number;
  final DayContext day;
  final String itemId;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      label: '${Loc.alized.dp_show_on_map} $number',
      child: ExcludeSemantics(
        child: InkResponse(
          onTap: () => day.focus.value = itemId,
          radius: 24,
          child: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: b.ink, shape: BoxShape.circle),
            child: Text(
              '$number',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: b.onInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "≈ 12 min by car" between two stops, from the distance between them.
class TravelGap extends StatelessWidget {
  const TravelGap({super.key, required this.from, required this.to});

  final PlanItem from;
  final PlanItem to;

  @override
  Widget build(BuildContext context) {
    final leg = Travel.betweenStops(from.service.location, to.service.location);
    final text = !leg.known
        ? Loc.alized.dp_travel_unknown
        : leg.walking
        ? Loc.alized.dp_travel_walk(leg.minutes)
        : Loc.alized.dp_travel_drive(leg.minutes);
    final b = context.brand;
    return Padding(
      padding: const EdgeInsets.only(left: 10, bottom: 8),
      child: Row(
        children: [
          Icon(
            leg.walking ? Icons.directions_walk : Icons.arrow_downward,
            size: 16,
            color: b.textSecondary,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

/// A stop the weather is against: says so, and swaps it for an indoor option
/// in one tap.
class RainNotice extends StatelessWidget {
  const RainNotice({
    super.key,
    required this.controller,
    required this.item,
    required this.day,
  });

  final PlanController controller;
  final PlanItem item;
  final DayContext day;

  /// The rain chance at this stop, when it is outdoors and above the rule.
  static int? rainFor(TripPlan plan, PlanItem item, DayContext day) {
    final w = day.weather;
    if (w == null || NearYouService.isIndoor(item.service)) return null;
    final end = item.start + item.service.hours * 60;
    final p = DayPlanner.rainDuring(w, plan.startDate, item.start, end);
    return p > WeatherRules.rainyAbove ? p : null;
  }

  void _swap(BuildContext context) {
    final w = day.weather;
    final plan = controller.plan;
    final alt = w == null
        ? null
        : DayPlanner.indoorAlternative(plan: plan, item: item, weather: w);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    if (alt == null) {
      messenger.showSnackBar(SnackBar(content: Text(Loc.alized.dp_no_indoor)));
      return;
    }
    controller.swapItem(item.id, alt, keepTime: true);
    messenger.showSnackBar(
      SnackBar(
        content: Text(Loc.alized.dp_swapped_indoor(alt.name)),
        action: SnackBarAction(
          label: Loc.alized.undo,
          onPressed: controller.undo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rain = rainFor(controller.plan, item, day);
    if (rain == null || !controller.editable) return const SizedBox.shrink();
    final b = context.brand;
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: BoxDecoration(
          color: b.fill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: b.error.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(Icons.umbrella_outlined, size: 18, color: b.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${Loc.alized.dp_rain_likely}. ${Loc.alized.dp_rain_at(rain)}',
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 12.5),
              ),
            ),
            TextButton(
              onPressed: () => _swap(context),
              child: Text(Loc.alized.dp_swap_indoor),
            ),
          ],
        ),
      ),
    );
  }
}
