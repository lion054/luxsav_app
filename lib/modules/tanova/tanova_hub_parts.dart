import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/plan_my_day_screen.dart';
import 'package:luxsav_companion/modules/today/near_you_card.dart';
import 'package:luxsav_companion/modules/today/near_you_text.dart';
import 'package:luxsav_companion/services/hero_photos.dart';
import 'package:luxsav_companion/services/weather_service.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Plan my day" at the top of the Tanova tab: the place and today's weather,
/// on a photo of something to do there (a different one each visit). Without a
/// place it asks where they are.
class PlanMyDayCard extends StatefulWidget {
  const PlanMyDayCard({super.key});

  @override
  State<PlanMyDayCard> createState() => _PlanMyDayCardState();
}

class _PlanMyDayCardState extends State<PlanMyDayCard> {
  /// The photo shown, and the destination it was chosen for.
  HeroPhoto? _photo;
  int? _photoFor;

  HeroPhoto? _photoOf(int destinationId) {
    if (_photoFor != destinationId || _photo == null) {
      _photoFor = destinationId;
      _photo = HeroPhotos.next('planday', destinationId: destinationId);
    }
    // Only a photo of that city: one from elsewhere would mislead.
    return _photo?.place?.id == destinationId ? _photo : null;
  }

  /// A picture of the place when it has no photographed experience: one of
  /// its other listings' photos, else the place's own. Without this the card
  /// was a dark box with a faint cloud on it.
  String? _placePhoto(Destination d) {
    for (final s in Catalogue.services(destinationId: d.id)) {
      if ((s.image ?? '').isNotEmpty && s.subtype != 'restaurant') {
        return s.image;
      }
    }
    return (d.image ?? '').isNotEmpty ? d.image : null;
  }

  @override
  Widget build(BuildContext context) {
    final near = Get.isRegistered<NearYouController>()
        ? Get.find<NearYouController>()
        : Get.put(NearYouController(), permanent: true);
    near.ensureLoaded();
    return GetBuilder<NearYouController>(
      init: near,
      builder: (c) {
        final ready = c.status == NearYouStatus.ready && c.weather != null;
        final w = c.weather;
        final dest = c.destination;
        final subtitle = ready
            ? '${dest!.name} · ${w!.tempC.round()}° · ${NearYouText.condition(w.condition, isDay: w.isDay)}'
            : switch (c.status) {
                NearYouStatus.weatherUnavailable => Loc.alized.nu_no_weather,
                NearYouStatus.loading || NearYouStatus.idle => '',
                _ => Loc.alized.nu_where_title,
              };
        final photo = dest == null ? null : _photoOf(dest.id);
        final fallback = dest == null || photo != null
            ? null
            : _placePhoto(dest);
        return _HubCard(
          key: const ValueKey('planMyDayCard'),
          background: photo != null
              ? AdaptiveImage(
                  photo.url,
                  sizes: photo.sizes,
                  colour: photo.colour,
                  fit: BoxFit.cover,
                )
              : fallback != null
              ? AdaptiveImage(
                  fallback,
                  fit: BoxFit.cover,
                  errorBuilder: (_) => w == null
                      ? const SizedBox.shrink()
                      : _WeatherHero(condition: w.condition, isDay: w.isDay),
                )
              : w == null
              ? null
              : _WeatherHero(condition: w.condition, isDay: w.isDay),
          title: Loc.alized.dp_title,
          subtitle: subtitle,
          glyph: ready ? WeatherGlyph.of(w!.condition, isDay: w.isDay) : null,
          onTap: () =>
              ready ? PlanMyDayScreen.open() : showPlacePicker(context, c),
        );
      },
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.background,
    this.glyph,
  });

  final String title;
  final String subtitle;

  /// What sits behind the text, under the dark gradient: a photo of an
  /// experience in the city (never the city's own general photo, which can be
  /// an ordinary street), the weather's colours without one, black before
  /// either is known.
  final Widget? background;
  final IconData? glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$title. $subtitle',
    child: ExcludeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.card),
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          child: SizedBox(
            height:
                150 +
                90 *
                    (MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0) -
                        1),
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // LuxSav's deep green under the weather tint.
                const ColoredBox(color: Color(0xFF14352A)),
                if (background != null) background!,
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.1, 0.9],
                      colors: [Color(0x33000000), Color(0xE6000000)],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          if (glyph != null) ...[
                            Icon(glyph, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward,
                            color: Colors.white,
                            size: 20,
                          ),
                        ],
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            color: Color(0xFFE6E6E6),
                          ),
                        ),
                      ],
                    ],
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

/// A coloured stand-in for a photo, true to the weather itself (a warm gold
/// for sun, cool grey for cloud, blue for rain), with the same glyph shown big
/// and faint behind the text. Every destination gets the same quality of hero,
/// whether or not LuxSav has a good photo of it on file.
class _WeatherHero extends StatelessWidget {
  const _WeatherHero({required this.condition, required this.isDay});

  final WeatherCondition condition;
  final bool isDay;

  @override
  Widget build(BuildContext context) {
    final tone = WeatherGlyph.colorOf(condition, isDay: isDay);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tone, Color.lerp(tone, Colors.black, 0.35)!],
        ),
      ),
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Icon(
            WeatherGlyph.of(condition, isDay: isDay),
            size: 120,
            color: Colors.white.withValues(alpha: 0.34),
          ),
        ),
      ),
    );
  }
}

/// The traveller's latest plans, one tap to reopen.
class RecentPlans extends StatelessWidget {
  const RecentPlans({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<PlansController>()) return const SizedBox.shrink();
    return GetBuilder<PlansController>(
      builder: (store) {
        final plans = store.upcoming.take(3).toList();
        if (plans.isEmpty) return const SizedBox.shrink();
        final b = context.brand;
        final fmt = DateFormat('EEE d MMM');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 28),
            Text(
              Loc.alized.hub_recent,
              style: TextStyles(context).bold().copyWith(fontSize: 15),
            ),
            const SizedBox(height: 8),
            for (final p in plans) _RecentRow(plan: p, fmt: fmt, b: b),
          ],
        );
      },
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.plan, required this.fmt, required this.b});

  final TripPlan plan;
  final DateFormat fmt;
  final BrandTokens b;

  @override
  Widget build(BuildContext context) {
    final dates = plan.dayCount == 1
        ? fmt.format(plan.startDate)
        : '${fmt.format(plan.startDate)} – ${fmt.format(plan.endDate)}';
    return Semantics(
      button: true,
      label: '${plan.title}, $dates',
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.card),
        onTap: () => PlanEditorScreen.open(plan),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: ExcludeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${plan.destination.name} · $dates',
                        style: TextStyles(
                          context,
                        ).description().copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: b.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The first time the Tanova tab opens: what Tanova is, in three lines.
class MeetTanova {
  MeetTanova._();

  static const _key = 'luxsav_meet_tanova_v1';

  /// Shows the sheet once. Safe to call on every visit.
  static Future<void> showOnce(BuildContext context) async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    if (prefs.getBool(_key) ?? false) return;
    await prefs.setBool(_key, true);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => TanovaScope(child: const _MeetSheet()),
    );
  }
}

class _MeetSheet extends StatelessWidget {
  const _MeetSheet();

  @override
  Widget build(BuildContext context) {
    final lines = [Loc.alized.meet_1, Loc.alized.meet_2, Loc.alized.meet_3];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TanovaWordmark(height: 26),
          const SizedBox(height: 16),
          Text(
            Loc.alized.meet_title,
            style: TextStyles(context).heading(fontSize: 28),
          ),
          const SizedBox(height: 14),
          for (final l in lines) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 12),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: context.brand.text,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    l,
                    style: TextStyles(
                      context,
                    ).regular().copyWith(fontSize: 15, height: 1.4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 10),
          CommonButton(buttonText: Loc.alized.meet_start, onTap: Get.back),
        ],
      ),
    );
  }
}
