import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/service_overlay.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';

/// The steps of an activity, in order, with clock times from its usual start:
/// meet, brief, do the thing, wrap up. Hand-written for the marquee activities
/// (`service_overlay.json`); the rest get steps built from the duration and
/// kind.
List<ServiceStage> stagesFor(ServiceItem item) {
  if (item.category != ServiceCategory.activity) return const [];
  if (item.stages.isNotEmpty) return item.stages;
  // Steps built from the duration and kind are placeholders for sample data.
  // With the portal's real catalogue nothing is invented: no recorded steps,
  // no timeline.
  if (Catalogue.usesPortal) return const [];

  final total = item.hours * 60;
  if (total <= 0) return const [];
  final l = Loc.alized;

  if (item.subtype == 'day_trip') {
    return [
      ServiceStage(0, l.stage_pickup, l.stage_pickup_desc),
      ServiceStage(15, l.stage_travel, l.stage_travel_desc),
      ServiceStage(60, l.stage_main, l.stage_main_desc),
      ServiceStage(total ~/ 2, l.stage_lunch, l.stage_lunch_desc),
      ServiceStage(total - 60, l.stage_return, l.stage_return_desc),
      ServiceStage(total, l.stage_dropoff, l.stage_dropoff_desc),
    ];
  }

  return [
    ServiceStage(0, l.stage_meet, l.stage_meet_desc),
    if (total >= 90)
      item.thrill == Thrill.easy
          ? ServiceStage(15, l.stage_welcome, l.stage_welcome_desc)
          : ServiceStage(15, l.stage_briefing, l.stage_briefing_desc),
    ServiceStage(
      total >= 90 ? 30 : 10,
      l.stage_experience,
      l.stage_experience_desc,
    ),
    if (total >= 180)
      ServiceStage(total ~/ 2, l.stage_break, l.stage_break_desc),
    if (total >= 60) ServiceStage(total - 15, l.stage_wrap, l.stage_wrap_desc),
    ServiceStage(total, l.stage_finish, l.stage_finish_desc),
  ];
}

/// A small vertical itinerary for one activity: what happens, and when.
class StageTimeline extends StatelessWidget {
  const StageTimeline({super.key, required this.item});

  final ServiceItem item;

  @override
  Widget build(BuildContext context) {
    final stages = stagesFor(item);
    if (stages.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 26),
        SectionHeader(
          title: Loc.alized.how_it_runs,
          padding: const EdgeInsets.only(bottom: 4),
        ),
        // A start time only when the portal recorded one; otherwise the steps
        // run from "Start", not from a made-up clock time.
        Text(
          [
            if (item.scheduleKnown)
              Loc.alized.stage_starts_at(
                ServiceOverlay.clock(item.startMinutes),
              ),
            ServiceLabels.duration(item),
          ].where((e) => e.isNotEmpty).join(' · '),
          style: TextStyles(context).description().copyWith(fontSize: 13),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < stages.length; i++)
          _StageRow(
            time: item.scheduleKnown
                ? ServiceOverlay.clock(item.startMinutes + stages[i].atMinutes)
                : stages[i].atMinutes == 0
                ? Loc.alized.stage_offset_start
                : Loc.alized.stage_offset_min(stages[i].atMinutes),
            stage: stages[i],
            first: i == 0,
            last: i == stages.length - 1,
          ),
      ],
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.time,
    required this.stage,
    required this.first,
    required this.last,
  });

  final String time;
  final ServiceStage stage;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    // Semantics reads the row as one sentence: "08:30, Meet at the bridge…".
    return Semantics(
      container: true,
      label: '$time, ${stage.title}. ${stage.detail}',
      child: ExcludeSemantics(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 46,
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    time,
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.accentTextColor,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 22,
                child: Column(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: first || last
                            ? LuxColors.green
                            : AppTheme.backgroundColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: LuxColors.green, width: 1.5),
                      ),
                    ),
                    if (!last)
                      Expanded(
                        child: Container(
                          width: 1.5,
                          color: AppTheme.dividerColor,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: last ? 0 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stage.title,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (stage.detail.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          stage.detail,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 13.5, height: 1.4),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
