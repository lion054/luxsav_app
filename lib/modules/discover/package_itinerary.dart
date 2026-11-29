import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/service_overlay.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';

/// How a package is fed, in words.
String boardLabel(BoardBasis b) => switch (b) {
  BoardBasis.fullBoard => Loc.alized.board_full,
  BoardBasis.halfBoard => Loc.alized.board_half,
  BoardBasis.bedAndBreakfast => Loc.alized.board_bnb,
};

/// A package, day by day, with a clock time on every step: pickup, check-in,
/// each meal, each activity. The same layout as an activity's "How it runs",
/// grouped by day.
class PackageItinerary extends StatelessWidget {
  const PackageItinerary({super.key, required this.item});

  final ServiceItem item;

  static IconData iconFor(StopKind k) => switch (k) {
    StopKind.transfer => Icons.airport_shuttle_outlined,
    StopKind.meal => Icons.restaurant_outlined,
    StopKind.stay => Icons.king_bed_outlined,
    StopKind.free => Icons.spa_outlined,
    StopKind.activity => Icons.hiking,
  };

  /// What the package covers, worked out from its itinerary.
  static List<String> includedLines(ServiceItem item) {
    final days = item.itinerary;
    final stops = [for (final d in days) ...d.stops];
    return [
      if (item.packageNights != null && item.board != null)
        Loc.alized.package_inc_stay(
          item.packageNights!,
          boardLabel(item.board!).toLowerCase(),
        ),
      if (stops.any((s) => s.kind == StopKind.transfer))
        Loc.alized.package_inc_transfers,
      if (stops.any((s) => s.kind == StopKind.meal))
        Loc.alized.package_inc_meals,
      for (final s in stops)
        if (s.serviceId != null && Catalogue.service(s.serviceId!) != null)
          Catalogue.service(s.serviceId!)!.name,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final days = item.itinerary;
    if (days.isEmpty) return const SizedBox.shrink();
    final b = context.brand;
    final styles = TextStyles(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 26),
        SectionHeader(
          title: Loc.alized.package_itinerary,
          padding: const EdgeInsets.only(bottom: 4),
        ),
        Text(
          [
            if (item.packageNights != null)
              Loc.alized.n_nights(item.packageNights!),
            if (item.board != null) boardLabel(item.board!),
            Loc.alized.n_days(days.length),
          ].join(' · '),
          style: styles.description().copyWith(fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          Loc.alized.package_times_note,
          style: styles.description().copyWith(fontSize: 12),
        ),
        for (final day in days) ...[
          const SizedBox(height: 22),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: LuxColors.green,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  Loc.alized.package_day_n(day.day).toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                    color: LuxColors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  day.title,
                  style: styles.cardName(fontSize: 21).copyWith(height: 1.1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < day.stops.length; i++)
            _StopRow(stop: day.stops[i], last: i == day.stops.length - 1, b: b),
        ],
      ],
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({required this.stop, required this.last, required this.b});

  final PackageStop stop;
  final bool last;
  final BrandTokens b;

  @override
  Widget build(BuildContext context) {
    final linked = stop.serviceId == null
        ? null
        : Catalogue.service(stop.serviceId!);
    final time = ServiceOverlay.clock(stop.atMinutes);
    final styles = TextStyles(context);
    final row = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 46,
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                time,
                style: styles.regular().copyWith(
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
                    color: stop.kind == StopKind.activity
                        ? LuxColors.green
                        : AppTheme.backgroundColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: LuxColors.green, width: 1.5),
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(width: 1.5, color: AppTheme.dividerColor),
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
                  Row(
                    children: [
                      Icon(
                        PackageItinerary.iconFor(stop.kind),
                        size: 16,
                        color: b.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          stop.title,
                          style: styles.regular().copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (stop.detail.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      stop.detail,
                      style: styles.description().copyWith(
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (linked != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: b.primary,
                        ),
                        onPressed: () =>
                            Get.to(() => ServiceDetailScreen(item: linked)),
                        child: Text(Loc.alized.package_view_activity),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    // Read as one sentence: "08:30, Breakfast. A cooked breakfast…".
    return Semantics(
      container: true,
      label: '$time, ${stop.title}. ${stop.detail}',
      child: ExcludeSemantics(excluding: linked == null, child: row),
    );
  }
}
