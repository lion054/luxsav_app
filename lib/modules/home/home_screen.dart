import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/localfiles.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/discover/destination_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/club/luxury_club_sheet.dart';
import 'package:luxsav_companion/modules/discover/search_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_feature.dart';
import 'package:luxsav_companion/modules/discover/service_list_screen.dart';
import 'package:luxsav_companion/modules/today/restaurant_sheet.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:luxsav_companion/widgets/dining_card.dart';
import 'package:luxsav_companion/modules/profile/notifications_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/plan_my_day_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/modules/today/clubs_card.dart';
import 'package:luxsav_companion/modules/today/clubs_controller.dart';
import 'package:luxsav_companion/modules/today/near_you_card.dart';
import 'package:luxsav_companion/modules/today/near_you_text.dart';
import 'package:luxsav_companion/modules/today/occasion_banner.dart';
import 'package:luxsav_companion/services/hero_photos.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/bottom_top_move_animation_view.dart';
import 'package:luxsav_companion/widgets/lux_logo.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:luxsav_companion/widgets/tap_effect.dart';
import 'package:luxsav_companion/widgets/trip_card.dart';

/// Home: the first thing a traveller sees, and a reason to open the app every day.
///
/// A full-bleed photograph of where they are (or, before we know, one LuxSav
/// destination for the day) with the one question that matters, "Where to
/// next?", the place's weather, and Tanova ready to answer; the four things
/// people come here to do, floating over the photograph's foot; the next trip;
/// what's happening around them today; clubs worth a day pass; then
/// destinations and experiences to fall for, and a person to talk to.
///
/// Every number and place on it is real: the weather and place come from
/// [NearYouController], clubs from the portal, and nothing is invented to fill
/// space. Most people open the app at home, planning, so the page never
/// depends on their location to have something on it.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.animationController});

  final AnimationController animationController;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Where the "Day trips" quick action glides the page to.
  final _dayTripsKey = GlobalKey();

  /// This visit's own shuffle: every row comes up in a new order each time
  /// Home is opened, and holds still while it is on screen.
  final _visit = Catalogue.freshSalt();

  final _scroll = ScrollController();

  /// The page has begun to scroll, so the logo and the bell, which stay at
  /// the top, sit on a solid bar instead of over the photograph.
  final _barSolid = ValueNotifier<bool>(false);

  /// How far the page scrolls before the bar turns solid: just before the
  /// greeting and headline would pass under the logo.
  static const _fold = 36.0;

  void _onScroll() {
    final solid = _scroll.offset > _fold;
    if (solid != _barSolid.value) _barSolid.value = solid;
  }

  /// "Day trips" opens Tanova's day-trip planner.
  void _toDayTrips() {
    Get.put(TanovaController(), permanent: true).setTripType(TripType.dayTrip);
    Get.find<ShellController>().select(ShellTab.tanova);
  }

  /// The banner's photograph: a different experience each time the home
  /// screen is opened (it is built afresh on every visit to the tab).
  HeroPhoto? _photo = HeroPhotos.next('home');

  // A newer catalogue arrived in the background: show it.
  void _onCatalogueChanged() {
    if (!mounted) return;
    setState(() => _photo ??= HeroPhotos.next('home'));
  }

  @override
  void dispose() {
    Catalogue.revision.removeListener(_onCatalogueChanged);
    _scroll.dispose();
    _barSolid.dispose();
    super.dispose();
  }

  @override
  void initState() {
    widget.animationController.forward();
    super.initState();
    _scroll.addListener(_onScroll);
    Catalogue.revision.addListener(_onCatalogueChanged);
    // Where they are, found before the hero below starts listening for it: a
    // load that begins mid-build would update a listener that is building.
    _nearYou().ensureLoaded();
    // Reminders for trips that are close, and the welcome note, each added
    // once. After the first frame, so the badge updates outside a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final inbox = NotificationsController.find();
      inbox.welcome();
      if (Get.isRegistered<PlansController>()) {
        inbox.syncTrips(Get.find<PlansController>().upcomingTrips);
      }
    });
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return Loc.alized.good_morning;
    if (h < 18) return Loc.alized.good_afternoon;
    return Loc.alized.good_evening;
  }

  @override
  Widget build(BuildContext context) {
    final notifications = NotificationsController.find();

    return BottomTopMoveAnimationView(
      animationController: widget.animationController,
      // The hero is a photograph: light status-bar icons over it.
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: GetBuilder<AccountController>(
          builder: (account) => GetBuilder<NotificationsController>(
            init: notifications,
            builder: (n) {
              final first = account.signedIn && account.name.isNotEmpty
                  ? account.name.split(' ').first
                  : null;
              return ColoredBox(
                color: AppTheme.backgroundColor,
                child: Stack(
                  children: [
                    CustomScrollView(
                      controller: _scroll,
                      slivers: [
                        SliverToBoxAdapter(
                          child: _Hero(
                            greeting: first == null
                                ? _greeting
                                : '$_greeting, $first',
                            photo: _photo,
                            onDayTrips: _toDayTrips,
                          ),
                        ),
                        // Redrawn once the app knows where the traveller is, for the 60% near them.
                        SliverToBoxAdapter(
                          child: GetBuilder<NearYouController>(
                            builder: (_) => _content(context, account),
                          ),
                        ),
                      ],
                    ),
                    // The logo and the bell stay put while the page scrolls.
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _barSolid,
                        builder: (_, solid, _) =>
                            _TopBar(solid: solid, unread: n.unread > 0),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, AccountController account) {
    final destinations = Catalogue.shuffled(
      Catalogue.destinations.where((d) => (d.image ?? '').isNotEmpty),
      13 + _visit,
    );
    // Experiences (under five hours) and day trips (over six): random each
    // time the app opens, about 60% where the traveller is now.
    final here = Get.isRegistered<NearYouController>()
        ? Get.find<NearYouController>().destination?.id
        : null;
    final experiences = Catalogue.homeMix(
      dayTrips: false,
      hereId: here,
      salt: _visit,
    );
    final dayTrips = Catalogue.homeMix(
      dayTrips: true,
      hereId: here,
      salt: _visit,
    );
    final journeys = _shelf(ServiceCategory.package, here, 1 + _visit);
    final stays = _shelf(ServiceCategory.stay, here, 2 + _visit);
    final events = _shelf(ServiceCategory.event, here, 4 + _visit);
    Widget rise(int i, Widget child) => FadeSlideIn(
      delay: Duration(milliseconds: 80 * i),
      child: child,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GetBuilder<PlansController>(
            builder: (plans) => switch (plans.upcomingTrips.firstOrNull) {
              final TripPlan trip => Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(
                      Loc.alized.today_next_trip,
                      color: AppTheme.accentTextColor,
                    ),
                    const SizedBox(height: 8),
                    TripCard(plan: trip, compact: true),
                  ],
                ),
              ),
              _ => const SizedBox.shrink(),
            },
          ),
          rise(0, const _NearYouSection()),
          rise(1, const _ClubsNearBlock()),
          // What the day itself brings, before anything to browse.
          const OccasionBanner(padding: EdgeInsets.only(top: 26)),
          _GettingAround(hereId: here),
          if (dayTrips.isNotEmpty)
            rise(
              2,
              Column(
                key: _dayTripsKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionTitle(
                    eyebrow: Loc.alized.home_eb_daytrips,
                    title: Loc.alized.home_daytrips_title,
                    subtitle: Loc.alized.home_daytrips_sub,
                    action: Loc.alized.view_all,
                    onAction: () => Get.to(
                      () => const SearchScreen(
                        initialCategory: ServiceCategory.activity,
                      ),
                    ),
                  ),
                  LuxCarousel(
                    bleed: 24,
                    height: LuxCarousel.scaled(context, 330),
                    itemCount: dayTrips.length,
                    itemBuilder: (_, i) => ServiceTileCard(
                      item: dayTrips[i],
                      width: 250,
                      height: 330,
                    ),
                  ),
                ],
              ),
            ),
          if (destinations.isNotEmpty) ...[
            _SectionTitle(
              eyebrow: Loc.alized.home_eb_destinations,
              title: Loc.alized.home_destinations_title,
              subtitle: Loc.alized.home_destinations_sub,
            ),
            LuxCarousel(
              bleed: 24,
              height: LuxCarousel.scaled(context, 236, text: 60),
              itemCount: destinations.length,
              itemBuilder: (_, i) =>
                  _DestinationCard(destination: destinations[i]),
            ),
          ],
          LuxStaysFeature(visit: _visit),
          if (journeys.isNotEmpty)
            _Shelf(
              eyebrow: Loc.alized.home_eb_journeys,
              title: Loc.alized.home_journeys_title,
              subtitle: Loc.alized.home_journeys_sub,
              items: journeys,
              category: ServiceCategory.package,
              tall: true,
            ),
          if (stays.isNotEmpty)
            _Shelf(
              eyebrow: Loc.alized.home_eb_stays,
              title: Loc.alized.home_stays_title,
              subtitle: Loc.alized.home_stays_sub,
              items: stays,
              category: ServiceCategory.stay,
            ),
          if (experiences.isNotEmpty) ...[
            _SectionTitle(
              eyebrow: Loc.alized.home_eb_experiences,
              title: Loc.alized.home_experiences_title,
              subtitle: Loc.alized.home_experiences_sub,
              action: Loc.alized.view_all,
              onAction: () => Get.to(
                () => const SearchScreen(
                  initialCategory: ServiceCategory.activity,
                ),
              ),
            ),
            LuxCarousel(
              bleed: 24,
              height: LuxCarousel.scaled(context, 270),
              itemCount: experiences.length,
              itemBuilder: (_, i) => ServiceTileCard(item: experiences[i]),
            ),
          ],
          if (events.isNotEmpty)
            _Shelf(
              eyebrow: Loc.alized.home_eb_events,
              title: Loc.alized.home_events_title,
              subtitle: Loc.alized.home_events_sub,
              items: events,
              category: ServiceCategory.event,
            ),
          _WhereToEat(hereId: here, salt: _visit),
          const _ClubBanner(),
          const SizedBox(height: 32),
          const Center(child: PoweredByTanova()),
        ],
      ),
    );
  }
}

/// Up to ten photographed listings of [category]: the traveller's own place
/// first (about 60%), then its country, then elsewhere; random for the
/// visit, like the rows above them.
List<ServiceItem> _shelf(ServiceCategory category, int? hereId, int salt) =>
    Catalogue.localMix(
      Catalogue.services(
        category: category,
      ).where((s) => (s.image ?? '').isNotEmpty),
      hereId: hereId,
      salt: salt,
    );

/// The controller behind "where you are", created on first use.
NearYouController _nearYou() => Get.isRegistered<NearYouController>()
    ? Get.find<NearYouController>()
    : Get.put(NearYouController(), permanent: true);

/// The photograph, the question, Tanova ready to answer it, and the four quick
/// actions floating over its foot.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.greeting,
    required this.photo,
    required this.onDayTrips,
  });

  final String greeting;
  final HeroPhoto? photo;
  final VoidCallback onDayTrips;

  /// How far the quick-actions card hangs below the photograph.
  static const _overlap = 44.0;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final photoHeight = LuxCarousel.scaled(context, 404, text: 160) + top;
    return GetBuilder<NearYouController>(
      init: _nearYou(),
      builder: (c) {
        // The photograph is always a chosen one (a place's catalogue photo can
        // be an ordinary street scene); where they are shows in the chip.
        final here = c.destination;
        final shown = photo;
        return Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: photoHeight,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Settles in from slightly close, once.
                    TweenAnimationBuilder<double>(
                      key: ValueKey(shown?.url),
                      tween: Tween(begin: 1.07, end: 1),
                      duration: const Duration(milliseconds: 1400),
                      curve: Curves.easeOutCubic,
                      builder: (_, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: shown != null
                          ? AdaptiveImage(
                              shown.url,
                              fit: BoxFit.cover,
                              sizes: shown.sizes,
                              colour: shown.colour,
                            )
                          : Image.asset(
                              Localfiles.introduction,
                              fit: BoxFit.cover,
                            ),
                    ),
                    // Dark at the top for the logo, clear in the middle for the
                    // photograph, dark at the foot for the words and the button.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, 0.2, 0.4, 1],
                          colors: [
                            LuxColors.charcoal.withValues(alpha: 0.6),
                            LuxColors.charcoal.withValues(alpha: 0.08),
                            LuxColors.charcoal.withValues(alpha: 0.62),
                            LuxColors.charcoal.withValues(alpha: 0.94),
                          ],
                        ),
                      ),
                    ),
                    // What the photograph is, under the bell; a tap opens it.
                    if (shown?.item != null)
                      Positioned(
                        top: top + 62,
                        right: 16,
                        left: 24,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: _PhotoCaption(photo: shown!),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        top + 10,
                        16,
                        _overlap + 22,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // The logo and the bell are in [_TopBar], which
                          // stays at the top; this keeps their room.
                          const SizedBox(height: 44),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  greeting.toUpperCase(),
                                  style: TextStyles(context)
                                      .description()
                                      .copyWith(
                                        color: LuxColors.gold,
                                        fontSize: 12,
                                        letterSpacing: 1.8,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                // Today, where they are; before the app
                                // knows where that is, the question.
                                Semantics(
                                  header: true,
                                  child: Text(
                                    here != null
                                        ? Loc.alized.nu_today_in(here.name)
                                        : Loc.alized.where_to_next,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyles(context)
                                        .cardName(fontSize: 42)
                                        .copyWith(
                                          color: LuxColors.white,
                                          height: 1.05,
                                        ),
                                  ),
                                ),
                                if (here != null) ...[
                                  const SizedBox(height: 12),
                                  _PlaceChip(controller: c),
                                ],
                                const SizedBox(height: 16),
                                _PlanPrompt(
                                  onTap: () => Get.find<ShellController>()
                                      .select(ShellTab.tanova),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, photoHeight - _overlap, 20, 0),
              child: _QuickActions(onDayTrips: onDayTrips),
            ),
          ],
        );
      },
    );
  }
}

/// What the banner shows and where: a small glass label that opens it.
class _PhotoCaption extends StatelessWidget {
  const _PhotoCaption({required this.photo});

  final HeroPhoto photo;

  @override
  Widget build(BuildContext context) {
    final item = photo.item!;
    final where = photo.place?.name;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        button: true,
        label: where == null ? item.name : '${item.name}, $where',
        child: GestureDetector(
          onTap: () => ServiceDetailScreen.open(item),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 230),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.photo_camera_outlined,
                    size: 13,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      where == null ? item.name : '${item.name} · $where',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(context).regular().copyWith(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 15,
                    color: Colors.white70,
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

/// Today's date where they are, and the weather there: a glass pill under
/// "Today in …". Weather is left out until it is known.
class _PlaceChip extends StatelessWidget {
  const _PlaceChip({required this.controller});

  final NearYouController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.destination == null) return const SizedBox.shrink();
    final weather = controller.weather;
    final date = DateFormat('EEEE d MMMM').format(controller.placeNow);
    final style = TextStyles(context).regular().copyWith(
      color: LuxColors.white,
      fontSize: 13,
      fontWeight: FontWeight.w500,
    );
    return Semantics(
      container: true,
      label: weather == null
          ? date
          : '$date. ${NearYouText.condition(weather.condition, isDay: weather.isDay)}, '
                '${weather.tempC.round()}°',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.32),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: LuxColors.gold,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  date,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (weather != null) ...[
                const SizedBox(width: 10),
                Container(width: 1, height: 14, color: Colors.white38),
                const SizedBox(width: 10),
                Icon(
                  WeatherGlyph.of(weather.condition, isDay: weather.isDay),
                  size: 17,
                  color: LuxColors.white,
                ),
                const SizedBox(width: 6),
                Text('${weather.tempC.round()}°', style: style),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The search-like button that opens Tanova: one tap from the question to a plan.
class _PlanPrompt extends StatelessWidget {
  const _PlanPrompt({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: Loc.alized.home_plan_prompt,
    child: Material(
      color: LuxColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(
            children: [
              const TanovaMark(size: 30, onDark: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Loc.alized.home_plan_prompt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(context).regular().copyWith(
                        color: LuxColors.charcoal,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      Loc.alized.home_plan_prompt_sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(context).regular().copyWith(
                        color: LuxColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: LuxColors.green,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward,
                  color: LuxColors.white,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The logo and the bell, pinned to the top of Home. Clear over the
/// photograph; once the photograph has scrolled away, on a solid bar with a
/// hairline under it, like every other page's.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.solid, required this.unread});

  final bool solid;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final top = MediaQuery.paddingOf(context).top;
    void open() => Get.to(() => const NotificationsScreen());
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: solid && AppTheme.isLightMode
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: EdgeInsets.fromLTRB(24, top + 10, 16, 10),
        decoration: BoxDecoration(
          color: b.scaffold.withValues(alpha: solid ? 1 : 0),
          border: Border(
            bottom: BorderSide(
              color: b.hairline.withValues(alpha: solid ? 1 : 0),
            ),
          ),
        ),
        child: Row(
          children: [
            // Over the photograph the green logo, as asked: gold was lost
            // against bright photographs. On the bar it follows the theme.
            LuxLogo.full(height: 30, onDark: solid ? null : false),
            const Spacer(),
            SizedBox(
              width: 44,
              height: 44,
              child: solid
                  ? Center(
                      child: MorphAction(
                        icon: Icons.notifications_none,
                        tooltip: Loc.alized.notifications,
                        badge: unread,
                        onPressed: open,
                      ),
                    )
                  : _GlassButton(
                      icon: Icons.notifications_none,
                      tooltip: Loc.alized.notifications,
                      badge: unread,
                      onTap: open,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round, see-through button for the top of the photograph.
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badge = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.black.withValues(alpha: 0.28),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, color: LuxColors.white, size: 22),
              if (badge)
                const Positioned(
                  top: 11,
                  right: 12,
                  child: CircleAvatar(
                    radius: 4,
                    backgroundColor: LuxColors.gold,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Clubs in the place they are: a day pass where one is sold, else how to join.
/// Nothing at all until the place has clubs to show.
class _ClubsNearBlock extends StatefulWidget {
  const _ClubsNearBlock();

  @override
  State<_ClubsNearBlock> createState() => _ClubsNearBlockState();
}

class _ClubsNearBlockState extends State<_ClubsNearBlock> {
  /// The kind of club shown (golf, tennis…); null shows them all.
  String? _kind;

  /// "Golf club" as a pill reads "Golf".
  static String _short(String type) =>
      type.replaceFirst(RegExp(r'\s+club$', caseSensitive: false), '');

  @override
  Widget build(BuildContext context) => GetBuilder<NearYouController>(
    init: _nearYou(),
    builder: (nc) {
      final place = nc.destination?.name;
      if (place == null || place.isEmpty) return const SizedBox.shrink();
      final at = nc.position ?? nc.destination?.location;
      final clubs = ClubsController.find();
      if (clubs.place != place) {
        // After this frame: loading updates the controller, which must not
        // happen in the middle of a build.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => clubs.ensureLoaded(place: place, at: at),
        );
      }
      return GetBuilder<ClubsController>(
        init: clubs,
        builder: (cc) {
          if (cc.place != place || cc.clubs.isEmpty) {
            return const SizedBox.shrink();
          }
          final kinds = {for (final c in cc.clubs) c.type}.toList();
          final kind = kinds.contains(_kind) ? _kind : null;
          final shown = [
            for (final c in cc.clubs)
              if (kind == null || c.type == kind) c,
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(
                title: Loc.alized.clubs_near(place),
                subtitle: Loc.alized.clubs_near_sub,
              ),
              // Golf, tennis, the boat club: straight to the kind wanted.
              if (kinds.length > 1) ...[
                LuxCarousel(
                  bleed: 24,
                  gap: 8,
                  height: 36 * MediaQuery.textScalerOf(context).scale(1),
                  itemCount: kinds.length + 1,
                  itemBuilder: (_, i) => _FilterPill(
                    label: i == 0 ? Loc.alized.all_text : _short(kinds[i - 1]),
                    selected: i == 0 ? kind == null : kind == kinds[i - 1],
                    onTap: () =>
                        setState(() => _kind = i == 0 ? null : kinds[i - 1]),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              LuxCarousel(
                bleed: 24,
                height: LuxCarousel.scaled(context, ClubsCard.height, text: 70),
                itemCount: shown.length,
                itemBuilder: (_, i) => ClubsCard(club: shown[i], at: at),
              ),
            ],
          );
        },
      );
    },
  );
}

/// A filter over a row: a quiet pill, filled when it is the one chosen.
class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: selected ? b.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: selected ? b.primary : b.hairline),
            ),
            child: Text(
              label,
              style: TextStyles(context).regular().copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: selected ? b.onPrimary : b.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The four things people come to Home to do, side by side so none is hidden
/// off the edge of the screen.
class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onDayTrips});

  /// Glides the page down to the day trips.
  final VoidCallback onDayTrips;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    Widget tile(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: b.fill,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: b.accentText, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tile(
          Icons.auto_awesome_outlined,
          Loc.alized.home_quick_plan,
          () => Get.find<ShellController>().select(ShellTab.tanova),
        ),
        tile(
          Icons.landscape_outlined,
          Loc.alized.home_quick_daytrips,
          onDayTrips,
        ),
        tile(Icons.wb_sunny_outlined, Loc.alized.dp_title, () {
          PlanMyDayScreen.open();
        }),
        tile(
          Icons.qr_code_2,
          Loc.alized.today_wallet,
          () => AuthGate.run(
            context,
            reason: Loc.alized.auth_reason_wallet,
            action: () => Get.to(() => const WalletScreen()),
          ),
        ),
      ],
    );

    // A card that floats over the photograph's foot.
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
      decoration: BoxDecoration(
        color: b.surface,
        borderRadius: BorderRadius.circular(LuxRadius.card + 8),
        border: b.hairlineBorder,
        boxShadow: [
          BoxShadow(
            color: LuxColors.charcoal.withValues(alpha: 0.12),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: row,
    );
  }
}

/// What's near the traveller. The full card only once it has something to
/// say (they are in a LuxSav destination, or they asked); before that a single
/// line offers it, so Home never opens on a request for permission.
class _NearYouSection extends StatefulWidget {
  const _NearYouSection();

  @override
  State<_NearYouSection> createState() => _NearYouSectionState();
}

class _NearYouSectionState extends State<_NearYouSection> {
  late final NearYouController _c;
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    _c = Get.isRegistered<NearYouController>()
        ? Get.find<NearYouController>()
        : Get.put(NearYouController(), permanent: true);
    _c.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) => GetBuilder<NearYouController>(
    init: _c,
    builder: (c) {
      final s = c.status;
      final hasSomething =
          s == NearYouStatus.ready || s == NearYouStatus.weatherUnavailable;
      if (hasSomething || (_asked && s != NearYouStatus.notNear)) {
        return const Padding(
          padding: EdgeInsets.only(top: 26),
          child: NearYouCard(),
        );
      }
      // Still finding out: nothing to show yet.
      if (s == NearYouStatus.idle || s == NearYouStatus.loading) {
        return const SizedBox.shrink();
      }
      // Somewhere LuxSav doesn't run trips: say so, and offer its places.
      final far = s == NearYouStatus.notNear;
      final b = context.brand;
      void choose() {
        setState(() => _asked = true);
        showPlacePicker(context, c);
      }

      return Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Material(
          color: b.fill,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          child: Column(
            children: [
              InkWell(
                onTap: far
                    ? choose
                    : () {
                        setState(() => _asked = true);
                        c.useMyLocation();
                      },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                  child: Row(
                    children: [
                      Icon(
                        far ? Icons.place_outlined : Icons.near_me_outlined,
                        color: b.accentText,
                        size: 22,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              far
                                  ? Loc.alized.nu_far_title
                                  : Loc.alized.home_near_title,
                              style: TextStyles(context).regular().copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              far
                                  ? Loc.alized.home_far_sub
                                  : Loc.alized.home_near_sub,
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
              // Location is never required: a place can be chosen by hand.
              if (!far) ...[
                Divider(height: 1, indent: 52, color: b.divider),
                InkWell(
                  onTap: choose,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(52, 11, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            Loc.alized.home_pick_place,
                            style: TextStyles(context).regular().copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: b.primary,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right, color: b.textSecondary),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// A section's heading, with an optional link to see everything in it.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.action,
    this.onAction,
  });

  final String title;

  /// Small gold capitals above the title, as on luxsav.com.
  final String? eyebrow;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 36, bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Eyebrow(eyebrow!, color: AppTheme.accentTextColor),
                const SizedBox(height: 4),
              ],
              Text(title, style: TextStyles(context).heading(fontSize: 26)),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 13.5),
                ),
            ],
          ),
        ),
        if (action != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              action!,
              style: TextStyles(context).regular().copyWith(
                color: context.brand.accentText,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
      ],
    ),
  );
}

/// A destination as a tall photograph with its name over it.
class _DestinationCard extends StatelessWidget {
  const _DestinationCard({required this.destination});

  final Destination destination;

  @override
  Widget build(BuildContext context) {
    final count = Catalogue.count(destination.id, ServiceCategory.activity);
    return Semantics(
      button: true,
      label: '${destination.name}, ${destination.country}',
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.card + 4),
        onTap: () => Get.to(() => DestinationScreen(destination: destination)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(LuxRadius.card + 4),
          child: SizedBox(
            width: 176,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AdaptiveImage(destination.image!, fit: BoxFit.cover),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.4, 1],
                      colors: [
                        Colors.transparent,
                        LuxColors.charcoal.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // A city that is its own country (Singapore) says it once.
                      if (destination.country.toLowerCase() !=
                          destination.name.toLowerCase())
                        Text(
                          destination.country.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(context).description().copyWith(
                            color: LuxColors.gold,
                            fontSize: 10.5,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        destination.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles(context)
                            .cardName(fontSize: 23)
                            .copyWith(color: LuxColors.white, height: 1.1),
                      ),
                      if (count > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          Loc.alized.experiences_count(count),
                          style: TextStyles(context).regular().copyWith(
                            color: Colors.white70,
                            fontSize: 12,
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
    );
  }
}

/// A titled row of listings with View all, for journeys, stays and events.
class _Shelf extends StatelessWidget {
  const _Shelf({
    this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.items,
    required this.category,
    this.tall = false,
  });

  final String? eyebrow;
  final String title;
  final String subtitle;
  final List<ServiceItem> items;
  final ServiceCategory category;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final w = tall ? 280.0 : 210.0;
    final h = tall ? 340.0 : 270.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          eyebrow: eyebrow,
          title: title,
          subtitle: subtitle,
          action: Loc.alized.view_all,
          onAction: () => Get.to(() => ServiceListScreen(category: category)),
        ),
        LuxCarousel(
          bleed: 24,
          height: LuxCarousel.scaled(context, h),
          itemCount: items.length,
          itemBuilder: (_, i) =>
              ServiceTileCard(item: items[i], width: w, height: h),
        ),
      ],
    );
  }
}

/// Transfers, a car with a driver, a car to drive: one tile each that has
/// something on sale, opening Transport where the traveller is (or anywhere).
class _GettingAround extends StatelessWidget {
  const _GettingAround({required this.hereId});

  final int? hereId;

  @override
  Widget build(BuildContext context) {
    final all = Catalogue.services(category: ServiceCategory.transport);
    final nearby = all.where((s) => s.destinationId == hereId).toList();
    final pool = nearby.isNotEmpty ? nearby : all;
    final destinationId = nearby.isNotEmpty ? hereId : null;
    final modes = [
      (
        TransportMode.transfer,
        Icons.airport_shuttle_outlined,
        Loc.alized.transport_mode_transfer,
        Loc.alized.transport_mode_transfer_sub,
      ),
      (
        TransportMode.withDriver,
        Icons.badge_outlined,
        Loc.alized.transport_mode_driver,
        Loc.alized.transport_mode_driver_sub,
      ),
      (
        TransportMode.selfDrive,
        Icons.directions_car_outlined,
        Loc.alized.transport_mode_self,
        Loc.alized.transport_mode_self_sub,
      ),
    ].where((m) => pool.any((s) => s.transportMode == m.$1)).toList();
    if (modes.isEmpty) return const SizedBox.shrink();
    final light = AppTheme.isLightMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          eyebrow: Loc.alized.home_eb_around,
          title: Loc.alized.home_around_title,
          subtitle: Loc.alized.home_around_sub,
        ),
        for (final (mode, icon, label, sub) in modes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TapEffect(
              onClick: () => Get.to(
                () => ServiceListScreen(
                  category: ServiceCategory.transport,
                  destinationId: destinationId,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: light ? LuxColors.tint : LuxColors.darkSurface,
                  borderRadius: BorderRadius.circular(LuxRadius.card),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: LuxColors.green,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyles(context).regular().copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 15.5,
                            ),
                          ),
                          Text(
                            sub,
                            style: TextStyles(
                              context,
                            ).description().copyWith(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${pool.where((s) => s.transportMode == mode).length}',
                      style: TextStyles(context).description().copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      color: light ? LuxColors.muted : LuxColors.mutedOnDark,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Restaurants where the traveller is: the same cards as a destination
/// page, with photos, hours and menus. Before the app knows where that is
/// (or when nothing is listed there) it is somewhere in the same country,
/// and failing that somewhere else, a different place each visit.
class _WhereToEat extends StatelessWidget {
  const _WhereToEat({required this.hereId, this.salt = 0});

  final int? hereId;
  final int salt;

  @override
  Widget build(BuildContext context) {
    final withFood = Catalogue.shuffled([
      for (final d in Catalogue.destinations)
        if (Catalogue.restaurantsFor(d.id).isNotEmpty) d,
    ], 5 + salt);
    if (withFood.isEmpty) return const SizedBox.shrink();
    final here = withFood.where((d) => d.id == hereId).firstOrNull;
    final country = Catalogue.destinations
        .where((d) => d.id == hereId)
        .firstOrNull
        ?.country;
    final place =
        here ??
        withFood.where((d) => d.country == country).firstOrNull ??
        withFood.first;
    final now = DateTime.now();
    final all = Catalogue.restaurantsFor(place.id);
    // Our own picks first, then a shuffled handful of the open-data ones.
    final list = [
      ...all.where((r) => !r.isOpenData),
      ...Catalogue.shuffled(all.where((r) => r.isOpenData), 9 + salt),
    ].take(12).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          eyebrow: Loc.alized.home_eb_eat,
          title: Loc.alized.home_eat_title(place.name),
          subtitle: Loc.alized.rest_where_to_eat_sub,
          action: Loc.alized.view_all,
          onAction: () => Get.to(() => DestinationScreen(destination: place)),
        ),
        LuxCarousel(
          bleed: 24,
          height: 214 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.4),
          itemCount: list.length,
          itemBuilder: (context, i) {
            final r = list[i];
            return DiningCard(
              kicker: r.isOpenData ? null : Loc.alized.rest_pick,
              name: r.name,
              icon: DiningIcons.forCuisine(r.cuisine),
              image: r.cardImage(width: 500),
              logo: r.logo,
              detail: r.subtitle.isEmpty ? null : r.subtitle,
              status: RestaurantText.openLine(
                r,
                now,
                use24: MediaQuery.alwaysUse24HourFormatOf(context),
              ),
              open: RestaurantText.isOpen(r, now),
              onTap: () => showRestaurantSheet(context, r, placeNow: now),
            );
          },
        ),
      ],
    );
  }
}

/// #LuxuryClub, for travellers who haven't joined: a photograph, what the
/// club is for, and each thing it gives as a picture of its own.
class _ClubBanner extends StatelessWidget {
  const _ClubBanner();

  static const _p = 'assets/images/catalogue/';

  @override
  Widget build(BuildContext context) {
    if (LuxuryClubController.maybe == null) return const SizedBox.shrink();
    final l = Loc.alized;
    final perks = <(String, String, String, IconData)>[
      (
        '${_p}day_trip_16_hwange_national_park_full_day_safari.jpg',
        l.club_benefit_trips,
        l.club_benefit_trips_sub,
        Icons.map_outlined,
      ),
      (
        '${_p}activity_56_signal_hill_sunset_tour.jpg',
        l.club_benefit_days,
        l.club_benefit_days_sub,
        Icons.wb_sunny_outlined,
      ),
      (
        '${_p}stay_2_victoria_falls_safari_lodge.jpg',
        l.club_benefit_discounts,
        l.club_benefit_discounts_sub,
        Icons.sell_outlined,
      ),
    ];
    return GetBuilder<LuxuryClubController>(
      builder: (c) {
        if (c.isMember) return const SizedBox.shrink();
        void open() => LuxuryClubSheet.show(context);
        return Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Material(
            color: const Color(0xFF173B2C),
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(LuxRadius.card + 4),
            child: InkWell(
              onTap: open,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The club's own picture, fading into the card.
                  SizedBox(
                    height: 150,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          '${_p}activity_74_sunset_dhow_cruise.jpg',
                          fit: BoxFit.cover,
                          alignment: const Alignment(0, 0.2),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0, 0.45, 1],
                              colors: [
                                Color(0x73000000),
                                Color(0x1A173B2C),
                                Color(0xFF173B2C),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 20,
                          top: 16,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.workspace_premium_outlined,
                                color: LuxColors.gold,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l.club_name.toUpperCase(),
                                style: const TextStyle(
                                  color: LuxColors.gold,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.club_headline,
                          style: TextStyles(context)
                              .heading(fontSize: 30)
                              .copyWith(color: Colors.white, height: 1.1),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l.club_pitch,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: LuxCarousel.scaled(context, 172, text: 80),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: perks.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => _ClubPerk(
                        photo: perks[i].$1,
                        title: perks[i].$2,
                        line: perks[i].$3,
                        icon: perks[i].$4,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: LuxColors.gold,
                        borderRadius: BorderRadius.circular(LuxRadius.control),
                      ),
                      child: Text(
                        l.home_club_cta.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: LuxColors.green,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.8,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One thing the club gives, as a small photograph with its name over it.
class _ClubPerk extends StatelessWidget {
  const _ClubPerk({
    required this.photo,
    required this.title,
    required this.line,
    required this.icon,
  });

  final String photo;
  final String title;
  final String line;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$title. $line',
    child: ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LuxRadius.card - 2),
        child: SizedBox(
          width: 168,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(photo, fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.1, 0.55, 1],
                    colors: [
                      Color(0x33000000),
                      Color(0x99102A20),
                      Color(0xF2102A20),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xCC102A20),
                    border: Border.all(color: LuxColors.gold, width: 0.8),
                  ),
                  child: Icon(icon, size: 17, color: LuxColors.gold),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      line,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
