import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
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
import 'package:luxsav_companion/modules/discover/search_screen.dart';
import 'package:luxsav_companion/modules/profile/notifications_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/plan_my_day_screen.dart';
import 'package:luxsav_companion/modules/today/good_morning_card.dart';
import 'package:luxsav_companion/modules/today/near_you_card.dart';
import 'package:luxsav_companion/modules/today/occasion_banner.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/bottom_top_move_animation_view.dart';
import 'package:luxsav_companion/widgets/lux_logo.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:luxsav_companion/widgets/tap_effect.dart';
import 'package:luxsav_companion/widgets/trip_card.dart';
import 'package:url_launcher/url_launcher.dart';

/// Home: the first thing a traveller sees, and a reason to go somewhere.
///
/// A photograph of one LuxSav destination with the one question that matters
/// ("Where to next?") and Tanova ready to answer it; the next trip when there
/// is one; the four things people come here to do; what's near them, but only
/// once there is something to show; then destinations and experiences to fall
/// for, and a person to talk to. Most people open the app at home, planning,
/// so the page never depends on their location to have something on it.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.animationController});

  final AnimationController animationController;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Where the "Day trips" quick action glides the page to.
  final _dayTripsKey = GlobalKey();

  void _toDayTrips() {
    final c = _dayTripsKey.currentContext;
    if (c == null) return;
    Scrollable.ensureVisible(
      c,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOutCubic,
      alignment: 0.04,
    );
  }

  // A newer catalogue arrived in the background: show it.
  void _onCatalogueChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Catalogue.revision.removeListener(_onCatalogueChanged);
    super.dispose();
  }

  @override
  void initState() {
    widget.animationController.forward();
    super.initState();
    Catalogue.revision.addListener(_onCatalogueChanged);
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

  /// One destination with a photograph, the same one all day.
  Destination? get _featured {
    final pool = Catalogue.destinations
        .where((d) => (d.image ?? '').isNotEmpty)
        .toList();
    if (pool.isEmpty) return null;
    final now = DateTime.now();
    final day = now.difference(DateTime(now.year)).inDays;
    return pool[day % pool.length];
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
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _Hero(
                        greeting: first == null
                            ? _greeting
                            : '$_greeting, $first',
                        featured: _featured,
                        unread: n.unread > 0,
                      ),
                    ),
                    SliverToBoxAdapter(child: _content(context, account)),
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
    final destinations = Catalogue.destinations
        .where((d) => (d.image ?? '').isNotEmpty)
        .toList();
    final experiences = Catalogue.featuredFor(account.profile.interests);
    // Day trips: one of LuxSav's best sellers, so they come first among things
    // to browse, the photographed ones that match what the traveller loves first.
    final dayTrips = Catalogue.services(category: ServiceCategory.activity)
        .where((s) => s.subtype == 'day_trip' && (s.image ?? '').isNotEmpty)
        .toList();
    Widget rise(int i, Widget child) => FadeSlideIn(
      delay: Duration(milliseconds: 80 * i),
      child: child,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GoodMorningCard(),
          GetBuilder<PlansController>(
            builder: (plans) => switch (plans.upcomingTrips.firstOrNull) {
              final TripPlan trip => Padding(
                padding: const EdgeInsets.only(bottom: 22),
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
          rise(0, _QuickActions(onDayTrips: _toDayTrips)),
          rise(1, const _NearYouSection()),
          if (dayTrips.isNotEmpty)
            rise(
              2,
              Column(
                key: _dayTripsKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionTitle(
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
          if (experiences.isNotEmpty) ...[
            _SectionTitle(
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
          const SizedBox(height: 26),
          const OccasionBanner(),
          const _ConciergeCard(),
          const SizedBox(height: 28),
          const Center(child: PoweredByTanova()),
        ],
      ),
    );
  }
}

/// The photograph, the question, and Tanova ready to answer it.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.greeting,
    required this.featured,
    required this.unread,
  });

  final String greeting;
  final Destination? featured;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final place = featured;
    return SizedBox(
      height: 440 + top,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (place?.image case final String image when image.isNotEmpty)
            AdaptiveImage(image, fit: BoxFit.cover)
          else
            Image.asset(Localfiles.introduction, fit: BoxFit.cover),
          // Dark at the top for the logo, clear in the middle for the
          // photograph, dark at the foot for the words and the button.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.24, 0.5, 1],
                colors: [
                  LuxColors.charcoal.withValues(alpha: 0.55),
                  LuxColors.charcoal.withValues(alpha: 0.05),
                  LuxColors.charcoal.withValues(alpha: 0.55),
                  LuxColors.charcoal.withValues(alpha: 0.92),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, top + 10, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const LuxLogo.full(height: 30, onDark: true),
                    const Spacer(),
                    _GlassButton(
                      icon: Icons.notifications_none,
                      tooltip: Loc.alized.notifications,
                      badge: unread,
                      onTap: () => Get.to(() => const NotificationsScreen()),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  greeting.toUpperCase(),
                  style: TextStyles(context).description().copyWith(
                    color: LuxColors.gold,
                    fontSize: 12,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Loc.alized.where_to_next,
                  style: TextStyles(context)
                      .cardName(fontSize: 42)
                      .copyWith(color: LuxColors.white, height: 1.05),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _PlanPrompt(
                    onTap: () =>
                        Get.find<ShellController>().select(ShellTab.tanova),
                  ),
                ),
                if (place != null) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () =>
                        Get.to(() => DestinationScreen(destination: place)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 15,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              Loc.alized.home_featured(
                                '${place.name}, ${place.country}',
                              ),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyles(context).regular().copyWith(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            size: 18,
                            color: Colors.white70,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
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
      borderRadius: BorderRadius.circular(18),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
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
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: b.fill,
                    borderRadius: BorderRadius.circular(18),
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
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Row(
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
      // Still finding out, or not in a LuxSav destination: nothing to show.
      if (s == NearYouStatus.idle ||
          s == NearYouStatus.loading ||
          s == NearYouStatus.notNear) {
        return const SizedBox.shrink();
      }
      final b = context.brand;
      return Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Material(
          color: b.fill,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          child: InkWell(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            onTap: () {
              setState(() => _asked = true);
              c.useMyLocation();
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Row(
                children: [
                  Icon(Icons.near_me_outlined, color: b.accentText, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Loc.alized.home_near_title,
                          style: TextStyles(context).regular().copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5,
                          ),
                        ),
                        Text(
                          Loc.alized.home_near_sub,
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
    },
  );
}

/// A section's heading, with an optional link to see everything in it.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.subtitle,
    this.action,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 32, bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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

/// A person to talk to: LuxSav's concierge on WhatsApp.
class _ConciergeCard extends StatelessWidget {
  const _ConciergeCard();

  static final _whatsApp = Uri.parse('https://wa.me/27646917115');

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Material(
      color: LuxColors.green,
      borderRadius: BorderRadius.circular(LuxRadius.card + 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.card + 4),
        onTap: () => launchUrl(_whatsApp, mode: LaunchMode.externalApplication),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: LuxColors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: FaIcon(
                    FontAwesomeIcons.whatsapp,
                    color: LuxColors.gold,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Loc.alized.home_concierge_title,
                      style: TextStyles(
                        context,
                      ).cardName(fontSize: 21).copyWith(color: LuxColors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Loc.alized.home_concierge_sub,
                      style: TextStyles(context).regular().copyWith(
                        color: Colors.white70,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white70),
            ],
          ),
        ),
      ),
    ),
  );
}
