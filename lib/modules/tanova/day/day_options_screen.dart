import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/meal_suggestion.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/tanova/day/day_building_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/day_plan_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/day_text.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';

/// Up to three ways to spend the day: best fit, easiest, adventurous. Each
/// shows its stops with times, the cost for the party and the travel, and
/// marks any stop the weather is against.
class DayOptionsScreen extends StatelessWidget {
  const DayOptionsScreen({
    super.key,
    required this.request,
    required this.options,
    this.failed = false,
    this.whiteLabel = false,
  });

  final DayRequest request;
  final List<DayOption> options;

  /// The planner could not be reached, which is not the same as nothing fitting.
  final bool failed;

  /// Shown inside a LuxSav page: LuxSav's look, "Powered by Tanova".
  final bool whiteLabel;

  @override
  Widget build(BuildContext context) => whiteLabel
      ? Builder(builder: _content)
      : TanovaScope(child: Builder(builder: _content));

  Widget _content(BuildContext context) {
    final b = context.brand;
    final city = request.destination.name;
    return Scaffold(
      backgroundColor: b.scaffold,
      appBar: LuxAppBar(title: request.title),
      body: failed
          ? _unreachable(context)
          : options.isEmpty
          ? _none(context)
          : ListView(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
              children: [
                Text(
                  Loc.alized.dp_options_h,
                  style: TextStyles(context).heading(fontSize: 26),
                ),
                const SizedBox(height: 4),
                Text(
                  Loc.alized.dp_options_sub(city),
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 14),
                ),
                const SizedBox(height: 18),
                for (final o in options) ...[
                  _OptionCard(
                    option: o,
                    partySize: request.party.size,
                    onTap: () => DayPlanScreen.open(o, whiteLabel: whiteLabel),
                  ),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 8),
                Center(
                  child: whiteLabel
                      ? const PoweredByTanova()
                      : const TanovaEndorsement(),
                ),
              ],
            ),
    );
  }

  Widget _unreachable(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          whiteLabel
              ? const PoweredByTanova()
              : const TanovaWordmark(height: 20),
          const SizedBox(height: 16),
          Text(
            Loc.alized.dp_unreachable_h,
            textAlign: TextAlign.center,
            style: TextStyles(context).heading(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(
            Loc.alized.dp_unreachable_body,
            textAlign: TextAlign.center,
            style: TextStyles(context).description(),
          ),
          const SizedBox(height: 22),
          CommonButton(
            buttonText: Loc.alized.dp_try_again,
            onTap: () => Get.off(
              () => DayBuildingScreen(request: request, whiteLabel: whiteLabel),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _none(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          whiteLabel
              ? const PoweredByTanova()
              : const TanovaWordmark(height: 20),
          const SizedBox(height: 16),
          Text(
            Loc.alized.dp_none_h,
            textAlign: TextAlign.center,
            style: TextStyles(context).heading(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(
            Loc.alized.dp_none_body,
            textAlign: TextAlign.center,
            style: TextStyles(context).description(),
          ),
          const SizedBox(height: 22),
          CommonButton(buttonText: Loc.alized.dp_change_time, onTap: Get.back),
          if (!request.tomorrow) ...[
            const SizedBox(height: 10),
            CommonButton(
              isOutlined: true,
              buttonText: Loc.alized.dp_plan_tomorrow,
              onTap: () {
                final next = request.copyWith(
                  tomorrow: true,
                  when: DayWhen.rest,
                  title: DayText.title(
                    DayWhen.rest,
                    true,
                    request.destination.name,
                  ),
                );
                Get.off(
                  () =>
                      DayBuildingScreen(request: next, whiteLabel: whiteLabel),
                );
              },
            ),
          ],
        ],
      ),
    ),
  );
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.option,
    required this.partySize,
    required this.onTap,
  });

  final DayOption option;
  final int partySize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final label = DayText.style(option.style);
    final meals = option.stops.any(
      (s) => s.item.service.subtype == 'restaurant',
    );
    // Meals are paid at the restaurant, so they are not in the total.
    final total = option.total <= 0 && meals
        ? Loc.alized.rest_pay_there
        : meals
        ? '${Loc.alized.dp_total_for(ServiceLabels.money(option.total), partySize)}, ${Loc.alized.dp_excl_meals}'
        : Loc.alized.dp_total_for(ServiceLabels.money(option.total), partySize);
    final travel = option.stops.length < 2
        ? null
        : option.hasUnknownTravel
        ? Loc.alized.dp_travel_unknown
        : Loc.alized.dp_travel_min(option.travelMinutes);
    return Semantics(
      button: true,
      label: '$label. ${Loc.alized.dp_stops_n(option.stops.length)}. $total',
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: b.surface,
            borderRadius: BorderRadius.circular(LuxRadius.card),
            border: b.hairlineBorder,
          ),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: b.ink,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          label.toUpperCase(),
                          style: TextStyles(context).description().copyWith(
                            fontSize: 11,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w600,
                            color: b.onInk,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        Loc.alized.dp_stops_n(option.stops.length),
                        textAlign: TextAlign.end,
                        style: TextStyles(
                          context,
                        ).description().copyWith(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < option.stops.length; i++) ...[
                  _StopRow(stop: option.stops[i]),
                  if (i < option.stops.length - 1) const SizedBox(height: 12),
                ],
                const SizedBox(height: 14),
                Container(height: 1, color: b.hairline),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        total,
                        style: TextStyles(
                          context,
                        ).bold().copyWith(fontSize: 15),
                      ),
                    ),
                    if (travel != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          travel,
                          textAlign: TextAlign.end,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({required this.stop});

  final DayStop stop;

  @override
  Widget build(BuildContext context) {
    final s = stop.item.service;
    final b = context.brand;
    final time = SizedBox(
      width: 62,
      child: Text(
        DayText.time(context, stop.startMinutes),
        style: TextStyles(context).bold().copyWith(fontSize: 14),
      ),
    );
    // A table is a suggestion, not one of the day's activities: drawn apart.
    if (MealSuggestion.isMeal(s)) {
      return Row(
        children: [
          time,
          Expanded(
            child: MealSuggestion(
              service: s,
              startMinutes: stop.startMinutes,
              compact: true,
            ),
          ),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        time,
        ServicePhoto.of(
          s,
          icon: ServiceLabels.iconFor(s),
          width: 44,
          height: 44,
          radius: 8,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyles(context).regular().copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: b.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                DayText.length(s.hours * 60),
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 12.5),
              ),
              if (stop.rainy) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.umbrella_outlined, size: 14, color: b.error),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${Loc.alized.dp_rain_likely} · ${stop.rainPercent}%',
                        style: TextStyles(
                          context,
                        ).description().copyWith(fontSize: 12, color: b.error),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
