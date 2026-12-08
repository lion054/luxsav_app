import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/logic/controllers/live_wallet_controller.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/discover/search_screen.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';
import 'package:luxsav_companion/modules/plan/day_context.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/plan_my_day_screen.dart';
import 'package:luxsav_companion/modules/today/near_you_text.dart';
import 'package:luxsav_companion/modules/today/restaurant_sheet.dart';
import 'package:luxsav_companion/models/cuisine_photo.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/services/live_day.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/nearby_places_service.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:luxsav_companion/services/weather_service.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/dining_card.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Tanova inside LuxSav's Today page, as a white-label feature: LuxSav's own
/// colours, type and buttons, with a quiet "Powered by Tanova". It shows where
/// you are, the place's time and weather, and one call to plan the day. The
/// flow it opens stays in LuxSav's look too; the Tanova tab is where Tanova
/// keeps its own black and white.
class NearYouCard extends StatefulWidget {
  const NearYouCard({super.key, this.onPlan});

  /// Called with the controller when the traveller taps the main button.
  /// Defaults to opening Plan my day.
  final void Function(NearYouController c)? onPlan;

  @override
  State<NearYouCard> createState() => _NearYouCardState();
}

class _NearYouCardState extends State<NearYouCard> {
  static const double _cardPadding = 18;

  late final NearYouController _c;

  /// "Eat nearby" shows only the places known to be open right now.
  bool _openOnly = false;

  @override
  void initState() {
    super.initState();
    _c = Get.isRegistered<NearYouController>()
        ? Get.find<NearYouController>()
        : Get.put(NearYouController(), permanent: true);
    _c.ensureLoaded();
  }

  bool _use24(BuildContext context) =>
      MediaQuery.alwaysUse24HourFormatOf(context);

  void _plan() {
    final f = widget.onPlan;
    if (f != null) {
      f(_c);
    } else {
      PlanMyDayScreen.open(whiteLabel: true);
    }
  }

  /// The card itself is just today's snapshot (where you are, the weather, one
  /// live or planning action): a normal card, sized to fit. What it suggests —
  /// things to do, places to eat — reads as its own page sections underneath,
  /// full width, the same way "Browse by service" and "Countries" do, rather
  /// than piling everything into one box that never stops scrolling.
  @override
  Widget build(BuildContext context) => GetBuilder<NearYouController>(
    init: _c,
    builder: (c) {
      final suggest = c.status == NearYouStatus.ready && c.live == null;
      return Column(
        key: const ValueKey('nearYouCard'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(context, c),
          if (suggest) ...[
            const SizedBox(height: 20),
            _suggested(
              context,
              c,
              c.suggestion?.picks ?? const <NearYouPick>[],
              c.suggestion?.tomorrow ?? false,
            ),
            _tonight(context, c),
            _eatNearby(context, c),
          ],
          _footer(context),
        ],
      );
    },
  );

  Widget _card(BuildContext context, NearYouController c) {
    final b = context.brand;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(_cardPadding, 16, _cardPadding, 18),
      decoration: BoxDecoration(
        color: b.surface,
        borderRadius: BorderRadius.circular(LuxRadius.card + 6),
        border: b.hairlineBorder,
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 240),
        alignment: Alignment.topCenter,
        child: switch (c.status) {
          NearYouStatus.idle || NearYouStatus.loading => _loading(context),
          NearYouStatus.ready => _ready(context, c),
          NearYouStatus.needsLocation => _needsLocation(context, c),
          NearYouStatus.locationDenied => _denied(context, c),
          NearYouStatus.notNear => _notNear(context, c),
          NearYouStatus.weatherUnavailable => _noWeather(context, c),
        },
      ),
    );
  }

  /// Attribution for the near-you feature as a whole, once, at the true end of
  /// it — not mid-page, and not repeated per section.
  Widget _footer(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      children: [
        Divider(height: 1, color: context.brand.divider),
        const SizedBox(height: 12),
        const Center(child: PoweredByTanova()),
      ],
    ),
  );

  // Shared bits ---------------------------------------------------------------

  /// Where and when, as a small label; nothing when there is no place yet.
  Widget _top(BuildContext context, {String? left}) => left == null
      ? const SizedBox.shrink()
      : Text(
          left.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyles(context).description().copyWith(
            fontSize: 11.5,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
            color: context.brand.accentText,
          ),
        );

  Widget _headline(BuildContext context, String text) => Semantics(
    header: true,
    child: Text(text, style: TextStyles(context).heading(fontSize: 27)),
  );

  Widget _body(BuildContext context, String text) => Text(
    text,
    style: TextStyles(
      context,
    ).description().copyWith(fontSize: 14, height: 1.4),
  );

  Widget _link(BuildContext context, String label, VoidCallback onTap) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Text(
            label,
            style: TextStyles(context).regular().copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: context.brand.primary,
            ),
          ),
        ),
      );

  // States --------------------------------------------------------------------

  Widget _loading(BuildContext context) {
    final fill = context.brand.fill;
    Widget bar(double f, double h) => FractionallySizedBox(
      widthFactor: f,
      child: Container(
        height: h,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        bar(0.8, 26),
        const SizedBox(height: 8),
        bar(0.5, 26),
        const SizedBox(height: 16),
        bar(1, 92),
        const SizedBox(height: 14),
        bar(1, 48),
      ],
    );
  }

  Widget _needsLocation(BuildContext context, NearYouController c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _headline(context, Loc.alized.nu_where_title),
      const SizedBox(height: 6),
      _body(context, Loc.alized.nu_where_body),
      const SizedBox(height: 16),
      CommonButton(
        buttonText: Loc.alized.nu_use_location,
        onTap: c.useMyLocation,
      ),
      Center(
        child: _link(
          context,
          Loc.alized.nu_choose_place,
          () => showPlacePicker(context, c),
        ),
      ),
    ],
  );

  Widget _denied(BuildContext context, NearYouController c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _headline(context, Loc.alized.nu_where_title),
      const SizedBox(height: 6),
      _body(context, Loc.alized.nu_denied_body),
      const SizedBox(height: 16),
      CommonButton(
        buttonText: Loc.alized.nu_choose_place,
        onTap: () => showPlacePicker(context, c),
      ),
      Center(
        child: _link(
          context,
          Loc.alized.nu_open_settings,
          Geolocator.openAppSettings,
        ),
      ),
    ],
  );

  Widget _notNear(BuildContext context, NearYouController c) {
    final far = c.far;
    final w = c.weather;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _headline(context, Loc.alized.nu_far_title),
        if (far != null && w != null) ...[
          const SizedBox(height: 6),
          _body(
            context,
            Loc.alized.nu_far_body(
              far.destination.name,
              w.tempC.round(),
              NearYouText.condition(w.condition, isDay: w.isDay),
            ),
          ),
        ],
        const SizedBox(height: 16),
        CommonButton(
          buttonText: Loc.alized.nu_far_cta,
          onTap: () => Get.to(() => const SearchScreen()),
        ),
        Center(
          child: _link(
            context,
            Loc.alized.nu_choose_place,
            () => showPlacePicker(context, c),
          ),
        ),
      ],
    );
  }

  Widget _noWeather(BuildContext context, NearYouController c) {
    final city = c.destination?.name ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _top(context, left: city),
        const SizedBox(height: 14),
        _headline(context, Loc.alized.nu_afternoon_h(city)),
        const SizedBox(height: 6),
        _body(context, Loc.alized.nu_no_weather),
        const SizedBox(height: 16),
        CommonButton(buttonText: Loc.alized.nu_plan_with_tanova, onTap: _plan),
        Center(child: _link(context, Loc.alized.nu_try_again, c.retry)),
      ],
    );
  }

  Widget _ready(BuildContext context, NearYouController c) {
    final w = c.weather!;
    final city = c.destination!.name;
    final placeNow = c.placeNow;
    final mood = c.mood!;
    final use24 = _use24(context);
    final live = c.live;
    // The "why" line only earns its place when the weather changes the plan.
    final weatherChangesPlan = {
      NearYouMood.rain,
      NearYouMood.heat,
      NearYouMood.cold,
      NearYouMood.storm,
    }.contains(mood);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _top(
          context,
          left: '$city · ${NearYouText.clock(placeNow, use24: use24)}',
        ),
        const SizedBox(height: 12),
        _headline(
          context,
          live != null
              ? Loc.alized.nu_today_in(city)
              : NearYouText.headline(mood, city),
        ),
        const SizedBox(height: 8),
        _sun(context, w, placeNow, mood, use24),
        const SizedBox(height: 14),
        _weather(context, w, placeNow, use24),
        if (live != null) ...[
          const SizedBox(height: 14),
          _liveBlock(context, c, live, use24),
          if (!live.done) ...[
            const SizedBox(height: 12),
            LuxTonalButton(
              icon: PhosphorIconsLight.plus,
              label: Loc.alized.nu_add_stop,
              onTap: _plan,
            ),
          ],
        ] else ...[
          if (weatherChangesPlan) ...[
            const SizedBox(height: 12),
            _body(context, NearYouText.why(mood)),
          ],
          const SizedBox(height: 14),
          CommonButton(
            buttonText: Loc.alized.nu_plan_with_tanova,
            onTap: _plan,
          ),
          _birthday(context, c),
        ],
        Align(
          alignment: Alignment.centerRight,
          child: _link(
            context,
            c.stale
                ? '${Loc.alized.nu_updated_ago(NearYouText.ago(w.age(c.now)))} · ${Loc.alized.nu_change_place}'
                : Loc.alized.nu_change_place,
            () => showPlacePicker(context, c),
          ),
        ),
      ],
    );
  }

  /// A traveller's birthday inside a live trip gets a line of its own.
  Widget _birthday(BuildContext context, NearYouController c) {
    final birthday = c.tripToday?.birthdaysDuring
        .where(
          (b) =>
              b.$2.year == c.placeNow.year &&
              b.$2.month == c.placeNow.month &&
              b.$2.day == c.placeNow.day,
        )
        .firstOrNull;
    if (birthday == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _subheading(context, Loc.alized.nu_tonight_heading),
          _body(context, Loc.alized.nu_tonight_birthday(birthday.$1.firstName)),
        ],
      ),
    );
  }

  /// Sunrise and sunset, on one quiet line.
  Widget _sun(
    BuildContext context,
    WeatherSnapshot w,
    DateTime placeNow,
    NearYouMood mood,
    bool use24,
  ) {
    final (rise, set) = NearYouText.sunLines(w, placeNow, mood, use24: use24);
    final b = context.brand;
    Widget item(IconData icon, String text) => Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 7),
              child: Icon(icon, size: 17, color: b.accentText),
            ),
          ),
          TextSpan(text: text),
        ],
      ),
      style: TextStyles(context).description().copyWith(fontSize: 13.5),
    );
    return Wrap(
      spacing: 18,
      runSpacing: 4,
      children: [
        item(PhosphorIconsLight.sunHorizon, rise),
        item(PhosphorIconsLight.moonStars, set),
      ],
    );
  }

  // Side-slides -----------------------------------------------------------------

  /// The day's things to do, sliding sideways. With the evening coming, the
  /// golden-hour pick leads.
  Widget _suggested(
    BuildContext context,
    NearYouController c,
    List<NearYouPick> picks,
    bool tomorrow,
  ) {
    final sunset = c.sunsetPick;
    // With a table to follow, the golden-hour pick is in "Tonight" instead.
    final paired = sunset != null && _dinner(c) != null;
    final slides = [
      if (sunset != null &&
          !paired &&
          !picks.any((p) => p.service.id == sunset.service.id))
        sunset,
      for (final p in picks)
        if (!paired || p.service.id != sunset.service.id) p,
    ];
    if (slides.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: tomorrow
                ? Loc.alized.nu_suggested_tomorrow
                : Loc.alized.nu_suggested_today,
            padding: const EdgeInsets.only(bottom: 12),
          ),
          LuxCarousel(
            bleed: 24,
            height: LuxCarousel.scaled(context, 238, text: 120),
            itemCount: slides.length,
            itemBuilder: (_, i) => _pickCard(context, slides[i]),
          ),
        ],
      ),
    );
  }

  /// Somewhere for dinner after the golden hour: one of LuxSav's own picks
  /// first, open from seven to half past eight. Null when none is.
  Restaurant? _dinner(NearYouController c) {
    final d = c.destination;
    if (d == null) return null;
    final open = Catalogue.restaurantsFor(
      d.id,
    ).where((r) => r.isOpenDuring(19 * 60, 20 * 60 + 30));
    return open.where((r) => !r.isOpenData).firstOrNull ?? open.firstOrNull;
  }

  /// Tonight: the golden-hour activity, then a table. Only in the evening
  /// window, when there is both something to do and somewhere to eat.
  Widget _tonight(BuildContext context, NearYouController c) {
    final sunset = c.sunsetPick;
    final dinner = _dinner(c);
    if (sunset == null || dinner == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: Loc.alized.home_tonight_title,
            subtitle: Loc.alized.home_tonight_sub,
            padding: const EdgeInsets.only(bottom: 12),
          ),
          LuxCarousel(
            bleed: 24,
            height: LuxCarousel.scaled(context, 238, text: 120),
            itemCount: 2,
            itemBuilder: (_, i) => i == 0
                ? _pickCard(context, sunset)
                : _restaurantCard(
                    context,
                    dinner,
                    c.placeNow,
                    kicker: Loc.alized.home_tonight_then,
                  ),
          ),
        ],
      ),
    );
  }

  /// LuxSav's own restaurants for the place, the ones open now first; with
  /// [_openOnly], only the open ones.
  List<Restaurant> _curated(NearYouController c) {
    final d = c.destination;
    if (d == null) return const [];
    final now = c.placeNow.hour * 60 + c.placeNow.minute;
    final all = Catalogue.restaurantsFor(d.id);
    final open = all.where((r) => r.isOpenAt(now));
    if (_openOnly) return open.take(12).toList();
    final closed = all.where((r) => !r.isOpenAt(now));
    return [...open, ...closed].take(6).toList();
  }

  /// Whether the place has restaurants whose hours are known, so "Open now"
  /// has something to go on.
  bool _hoursKnown(NearYouController c) {
    final d = c.destination;
    return d != null &&
        Catalogue.restaurantsFor(
          d.id,
        ).any((r) => RestaurantText.isOpen(r, c.placeNow) != null);
  }

  /// Somewhere to eat, sliding sideways: LuxSav's own picks first, then the
  /// restaurants and cafés nearby from OpenStreetMap.
  Widget _eatNearby(BuildContext context, NearYouController c) {
    final height = LuxCarousel.scaled(context, 214, text: 120);
    final curated = _curated(c);
    final loading =
        !_openOnly &&
        (c.foodStatus == FoodStatus.idle || c.foodStatus == FoodStatus.loading);
    // Nearby places come without hours, so "Open now" leaves them out.
    final places = c.foodStatus == FoodStatus.ready && !_openOnly
        ? c.food
              .where(
                (p) => !curated.any(
                  (r) => r.name.toLowerCase() == p.name.toLowerCase(),
                ),
              )
              .take(8)
              .toList()
        : const <NearbyPlace>[];

    final Widget body;
    if (curated.isNotEmpty || places.isNotEmpty) {
      final slots = curated.length + places.length + (loading ? 2 : 0);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LuxCarousel(
            bleed: 24,
            height: height,
            itemCount: slots,
            itemBuilder: (_, i) {
              if (i < curated.length) {
                return _restaurantCard(context, curated[i], c.placeNow);
              }
              if (i < curated.length + places.length) {
                return _placeCard(context, places[i - curated.length]);
              }
              return _skeletonCard(context);
            },
          ),
          if (places.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              Loc.alized.nu_places_credit,
              style: TextStyles(context).description().copyWith(fontSize: 10.5),
            ),
          ],
        ],
      );
    } else if (loading) {
      body = LuxCarousel(
        bleed: 24,
        height: height,
        itemCount: 3,
        itemBuilder: (_, _) => _skeletonCard(context),
      );
    } else if (_openOnly) {
      body = _body(context, Loc.alized.home_none_open);
    } else if (c.foodStatus == FoodStatus.failed) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _body(context, Loc.alized.nu_food_failed),
          _link(context, Loc.alized.nu_try_again, c.loadFood),
        ],
      );
    } else {
      body = _body(context, Loc.alized.nu_food_none);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: SectionHeader(
                title: Loc.alized.nu_eat_nearby,
                padding: EdgeInsets.zero,
              ),
            ),
            if (_hoursKnown(c)) _openNowPill(context),
          ],
        ),
        const SizedBox(height: 12),
        body,
        const SizedBox(height: 4),
      ],
    );
  }

  /// "Open now": a pill beside the heading, filled while it is on.
  Widget _openNowPill(BuildContext context) {
    final b = context.brand;
    final on = _openOnly;
    return Semantics(
      button: true,
      selected: on,
      label: Loc.alized.home_open_now,
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _openOnly = !_openOnly),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: on ? b.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: on ? b.primary : b.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  on ? Icons.check : Icons.schedule,
                  size: 15,
                  color: on ? b.onPrimary : b.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  Loc.alized.home_open_now,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: on ? b.onPrimary : b.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _skeletonCard(BuildContext context) => Container(
    width: 196,
    decoration: BoxDecoration(
      color: context.brand.fill,
      borderRadius: BorderRadius.circular(LuxRadius.card),
    ),
  );

  Widget _subheading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: TextStyles(context).description().copyWith(
        fontSize: 11,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w600,
        color: context.brand.accentText,
      ),
    ),
  );

  /// A pill that sits on a photo.
  Widget _photoPill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: LuxColors.charcoal,
      ),
    ),
  );

  /// A thing to do: a photo, the name, the reason, and what it costs.
  Widget _pickCard(BuildContext context, NearYouPick p) {
    final b = context.brand;
    final s = p.service;
    final hours = s.durationHours;
    return _SlideCard(
      width: 208,
      mediaHeight: 118,
      semantics:
          '${s.name}. ${NearYouText.reason(p.reason)}. ${ServiceLabels.price(s)}',
      onTap: () => ServiceDetailScreen.open(s),
      media: Stack(
        fit: StackFit.expand,
        children: [
          ServicePhoto.of(s, icon: ServiceLabels.iconFor(s)),
          if (hours != null && hours > 0)
            Positioned(
              left: 8,
              top: 8,
              child: _photoPill(NearYouText.duration(Duration(hours: hours))),
            ),
        ],
      ),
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
              height: 1.25,
              color: b.text,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            NearYouText.reason(p.reason),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
          const Spacer(),
          Text(
            ServiceLabels.price(s),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles(context).regular().copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: b.primary,
            ),
          ),
        ],
      ),
    );
  }

  /// One of LuxSav's own restaurants: what it serves and costs, and whether it
  /// is open. Tap for details.
  Widget _restaurantCard(
    BuildContext context,
    Restaurant r,
    DateTime now, {
    String? kicker,
  }) {
    final open = RestaurantText.openLine(r, now, use24: _use24(context));
    return DiningCard(
      color: context.brand.scaffold,
      kicker: kicker ?? (r.isOpenData ? null : Loc.alized.rest_pick),
      name: r.name,
      icon: DiningIcons.forCuisine(r.cuisine),
      image: r.cardImage(width: 500),
      logo: r.logo,
      detail: r.subtitle,
      status: open,
      open: RestaurantText.isOpen(r, now),
      onTap: () => showRestaurantSheet(context, r, placeNow: now),
    );
  }

  /// One restaurant or café nearby (OpenStreetMap has no photos). Tap for the
  /// route.
  Widget _placeCard(BuildContext context, NearbyPlace p) {
    final cafe = p.kind == PlaceKind.cafe;
    final kind = cafe ? Loc.alized.nu_kind_cafe : Loc.alized.nu_kind_restaurant;
    return DiningCard(
      color: context.brand.scaffold,
      name: p.name,
      icon: DiningIcons.forCuisine(p.cuisine, cafe: cafe),
      image: CuisinePhoto.of(
        cafe ? 'cafe ${p.cuisine ?? ''}' : p.cuisine,
        name: p.name,
      ).url(width: 500),
      detail: '${p.cuisine ?? kind} · ${p.distanceLabel}',
      onTap: () => openMap(p.name, p.location),
    );
  }

  /// One row: the weather now, then the next few hours.
  Widget _weather(
    BuildContext context,
    WeatherSnapshot w,
    DateTime placeNow,
    bool use24,
  ) {
    final b = context.brand;
    final cond = NearYouText.condition(w.condition, isDay: w.isDay);
    final today = w.today;
    final hours = w.nextHours(placeNow, count: 5);
    final hilo = Loc.alized.wx_hilo(today.hiC.round(), today.loC.round());
    return Semantics(
      container: true,
      label: '$cond, ${w.tempC.round()}°. $hilo',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          decoration: BoxDecoration(
            color: b.fill,
            borderRadius: BorderRadius.circular(LuxRadius.card),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    WeatherGlyph.of(w.condition, isDay: w.isDay),
                    size: 36,
                    color: WeatherGlyph.colorOf(w.condition, isDay: w.isDay),
                  ),
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 96),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${w.tempC.round()}°',
                        // Sans, not the serif: Cormorant's degree sign floats.
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 38,
                          fontWeight: FontWeight.w300,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cond,
                          style: TextStyles(
                            context,
                          ).bold().copyWith(fontSize: 15),
                        ),
                        Text(
                          hilo,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (hours.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 10,
                  runSpacing: 10,
                  children: [for (final h in hours) _hour(context, h, use24)],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _hour(BuildContext context, HourWeather h, bool use24) {
    final small = TextStyles(context).description().copyWith(fontSize: 11.5);
    return Column(
      children: [
        Text(
          use24
              ? DateFormat('HH').format(h.time)
              : DateFormat('ha').format(h.time).toLowerCase(),
          style: small,
        ),
        const SizedBox(height: 5),
        Icon(
          WeatherGlyph.of(h.condition, isDay: h.isDay),
          size: 20,
          color: WeatherGlyph.colorOf(h.condition, isDay: h.isDay),
        ),
        const SizedBox(height: 5),
        Text(
          '${h.tempC.round()}°',
          style: TextStyles(context).bold().copyWith(fontSize: 13),
        ),
        if (h.rainProb >= 30)
          Text('${h.rainProb}%', style: small.copyWith(fontSize: 10.5)),
      ],
    );
  }

  // Live: a booked day, today ------------------------------------------------

  String _minutes(int m, bool use24) => NearYouText.clock(
    DateTime.utc(2000, 1, 1, m ~/ 60 % 24, m % 60),
    use24: use24,
  );

  Widget _liveBlock(
    BuildContext context,
    NearYouController c,
    LiveDay live,
    bool use24,
  ) {
    final b = context.brand;
    if (live.done) {
      return _body(context, Loc.alized.nu_day_done);
    }
    final n = live.next!;
    final s = n.item.service;
    final label = n.inProgress
        ? Loc.alized.nu_live_now(_minutes(n.endMinutes, use24))
        : Loc.alized.nu_next_up(_minutes(n.startMinutes, use24));
    final travel = !n.leave.known
        ? null
        : n.leave.walking
        ? Loc.alized.dp_travel_walk(n.leave.minutes)
        : Loc.alized.dp_travel_drive(n.leave.minutes);
    final leaveBy = _minutes(n.leaveByMinutes, use24);
    final leaveLine = travel == null
        ? Loc.alized.nu_leave_by(leaveBy)
        : Loc.alized.nu_leave_by_travel(leaveBy, travel);
    return Container(
      key: const ValueKey('liveBlock'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: b.fill,
        borderRadius: BorderRadius.circular(LuxRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyles(context).description().copyWith(
              fontSize: 11.5,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w600,
              color: b.accentText,
            ),
          ),
          const SizedBox(height: 6),
          Text(s.name, style: TextStyles(context).heading(fontSize: 22)),
          if (!n.inProgress) ...[
            const SizedBox(height: 4),
            Text(
              leaveLine,
              style: TextStyles(context).description().copyWith(fontSize: 13.5),
            ),
          ],
          if (n.rainy) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.umbrella_outlined, size: 16, color: b.error),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    Loc.alized.nu_live_rain(n.rainPercent),
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 12.5),
                  ),
                ),
                _link(
                  context,
                  Loc.alized.nu_review_day,
                  () => _review(c, live),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (s.location != null) ...[
                Expanded(
                  child: CommonButton(
                    buttonText: Loc.alized.nu_directions,
                    onTap: () => _directions(s),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: CommonButton(
                  isOutlined: true,
                  buttonText: Loc.alized.nu_voucher,
                  onTap: () => _voucher(context, live.plan, n.item),
                ),
              ),
            ],
          ),
          if (live.later.isNotEmpty) const SizedBox(height: 6),
          // Each later stop opens what it is.
          for (final l in live.later)
            InkWell(
              borderRadius: BorderRadius.circular(LuxRadius.small),
              onTap: () => ServiceDetailScreen.open(l.service),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        Loc.alized.nu_later(
                          _minutes(l.start, use24),
                          l.service.name,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles(
                          context,
                        ).regular().copyWith(fontSize: 13.5),
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 18, color: b.textSecondary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// A day out opens with its map; a longer trip opens as the trip.
  void _review(NearYouController c, LiveDay live) {
    final plan = live.plan;
    final single = plan.dayCount == 1 && plan.stays.isEmpty;
    PlanEditorScreen.open(
      plan,
      whiteLabel: true,
      day: single
          ? DayContext(weather: c.weather, placeNow: c.placeNow, me: c.position)
          : null,
    );
  }

  /// Opens the phone's maps app at the stop. An Android geo: link first, then
  /// OpenStreetMap in the browser.
  Future<void> _directions(ServiceItem s) async {
    final p = s.location;
    if (p == null) return;
    await openMap(s.name, p);
  }

  /// Opens the phone's maps app at a place.
  static Future<void> openMap(String name, GeoPoint p) async {
    final q = Uri.encodeComponent(name);
    final options = [
      Uri.parse('geo:${p.lat},${p.lng}?q=${p.lat},${p.lng}($q)'),
      Uri.parse(
        'https://www.openstreetmap.org/?mlat=${p.lat}&mlon=${p.lng}#map=16/${p.lat}/${p.lng}',
      ),
    ];
    for (final u in options) {
      try {
        if (await launchUrl(u, mode: LaunchMode.externalApplication)) return;
      } catch (_) {
        // Try the next.
      }
    }
  }

  /// The paid Tanova booking's own ticket for this stop, or null.
  Voucher? _liveVoucher(TripPlan plan, PlanItem item) {
    for (var d = 0; d < plan.days.length; d++) {
      if (plan.days[d].items.any((i) => i.id == item.id)) {
        return LiveWalletController.find().forService(
          item.service,
          plan.dateOf(d),
        );
      }
    }
    return null;
  }

  /// The stop's QR code, big enough to scan from a phone screen.
  Future<void> _voucher(BuildContext context, TripPlan plan, PlanItem item) {
    final v = TsokaTripService.isLive
        ? _liveVoucher(plan, item)
        : Voucher.forItem(plan, item.id);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (v == null)
              Text(Loc.alized.nu_no_voucher)
            else ...[
              Text(
                v.service.name,
                textAlign: TextAlign.center,
                style: TextStyles(ctx).heading(fontSize: 22),
              ),
              const SizedBox(height: 4),
              Text(
                '${v.when} · ${v.who}',
                textAlign: TextAlign.center,
                style: TextStyles(ctx).description().copyWith(fontSize: 13),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(12),
                color: Colors.white,
                child: QrImageView(
                  data: v.qrData,
                  size: 200,
                  backgroundColor: Colors.white,
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${Loc.alized.booking_reference}: ${v.shown}',
                style: TextStyles(ctx).description().copyWith(fontSize: 12.5),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Choose where you are from LuxSav's destinations, when location isn't used.
/// It takes on whichever brand it is opened from.
Future<void> showPlacePicker(BuildContext context, NearYouController c) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              Loc.alized.nu_where_title,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.my_location),
              title: Text(Loc.alized.nu_use_location),
              onTap: () {
                Navigator.of(ctx).pop();
                c.useMyLocation();
              },
            ),
            const Divider(height: 1),
            for (final d in Catalogue.destinations.where(
              (d) => d.location != null,
            ))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(d.name),
                subtitle: Text(d.country),
                onTap: () {
                  Navigator.of(ctx).pop();
                  c.choosePlace(d);
                },
              ),
          ],
        ),
      );
    },
  );
}

/// A card in a side-slide: media on top, then a fixed-size text area, and the
/// whole card is one tap target.
class _SlideCard extends StatelessWidget {
  const _SlideCard({
    required this.width,
    required this.mediaHeight,
    required this.media,
    required this.child,
    required this.semantics,
    required this.onTap,
  });

  final double width;
  final double mediaHeight;
  final Widget media;
  final Widget child;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      label: semantics,
      child: SizedBox(
        width: width,
        child: Material(
          color: b.scaffold,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            side: BorderSide(color: b.hairline),
          ),
          child: InkWell(
            onTap: onTap,
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: mediaHeight, child: media),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: child,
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
