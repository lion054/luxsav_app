import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/add_to_plan_sheet.dart';
import 'package:luxsav_companion/modules/today/near_you_text.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/dining_card.dart';
import 'package:url_launcher/url_launcher.dart';

/// The words for a restaurant's hours.
class RestaurantText {
  RestaurantText._();

  static String clock(String hhmm, {required bool use24}) {
    final p = hhmm.split(':');
    return NearYouText.clock(
      DateTime.utc(2000, 1, 1, int.parse(p[0]) % 24, int.parse(p[1])),
      use24: use24,
    );
  }

  static int? _mins(String hhmm) {
    final p = hhmm.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    return h == null || m == null ? null : h * 60 + m;
  }

  /// Whether the doors are open at [placeNow], using that day's hours when
  /// they are known day by day. Null when the hours aren't known.
  static bool? isOpen(Restaurant r, DateTime placeNow) {
    final today = r.hoursOn(placeNow);
    if (today == null) {
      return r.hoursByDay != null ? false : null;
    }
    final p = today.split('-');
    final o = _mins(p.first);
    final c = p.length > 1 ? _mins(p[1]) : null;
    if (o == null || c == null) return null;
    final now = placeNow.hour * 60 + placeNow.minute;
    return c > o ? now >= o && now < c : now >= o || now < c;
  }

  /// "Open until 23:00" while the doors are open, "Opens 12:00" otherwise,
  /// "Closed today" on a day it is shut; null when the hours aren't known.
  static String? openLine(
    Restaurant r,
    DateTime placeNow, {
    required bool use24,
  }) {
    final open = isOpen(r, placeNow);
    if (open == null) return null;
    final today = r.hoursOn(placeNow);
    if (today == null) return Loc.alized.rest_shut_today;
    final p = today.split('-');
    return open
        ? Loc.alized.rest_open_until(clock(p[1], use24: use24))
        : Loc.alized.rest_opens_at(clock(p[0], use24: use24));
  }
}

/// Opens the restaurant in the phone's maps app: at its position when it is
/// known, else a search for its name in the place; the web as fallback.
Future<void> openRestaurantInMaps(Restaurant r) {
  final place = Catalogue.destination(r.destinationId).name;
  return openPlaceInMaps('${r.name}, $place', lat: r.lat, lng: r.lng);
}

/// Opens a place in the phone's maps app: at its position when the portal
/// records one, else a search for its name or address; the web as fallback.
Future<void> openPlaceInMaps(String query, {double? lat, double? lng}) async {
  final q = Uri.encodeQueryComponent(query);
  final at = lat != null && lng != null ? '$lat,$lng' : null;
  for (final u in [
    Uri.parse(at != null ? 'geo:$at?q=$at($q)' : 'geo:0,0?q=$q'),
    Uri.parse('https://www.google.com/maps/search/?api=1&query=${at ?? q}'),
  ]) {
    try {
      if (await launchUrl(u, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Try the next.
    }
  }
}

Future<void> _open(Uri u) async {
  try {
    await launchUrl(u, mode: LaunchMode.externalApplication);
  } catch (_) {
    // Nothing to fall back to.
  }
}

Uri _web(String url) =>
    Uri.parse(url.startsWith('http') ? url : 'https://$url');

/// The delivery apps that work in a country, by the country's name as the
/// catalogue writes it. Only where they actually operate: a link to an app
/// that doesn't deliver there would be a dead end.
class OrderIn {
  OrderIn._();

  static const _uberEats = {
    'United States',
    'Canada',
    'Mexico',
    'Brazil',
    'Chile',
    'Colombia',
    'Costa Rica',
    'Dominican Republic',
    'Ecuador',
    'Guatemala',
    'Panama',
    'Peru',
    'Uruguay',
    'United Kingdom',
    'Ireland',
    'France',
    'Belgium',
    'Netherlands',
    'Spain',
    'Portugal',
    'Italy',
    'Germany',
    'Austria',
    'Switzerland',
    'Sweden',
    'Poland',
    'Czech Republic',
    'Japan',
    'Taiwan',
    'Australia',
    'New Zealand',
    'South Africa',
    'Kenya',
    'Sri Lanka',
    'Hong Kong',
    'Saudi Arabia',
    'United Arab Emirates',
    'Qatar',
  };
  static const _doorDash = {
    'United States',
    'Canada',
    'Australia',
    'New Zealand',
    'Japan',
    'Germany',
  };

  static List<(String, Uri)> links(Restaurant r) {
    final country = Catalogue.destination(r.destinationId).country;
    final q = Uri.encodeComponent(r.name);
    return [
      if (_uberEats.contains(country))
        (
          Loc.alized.rest_uber_eats,
          Uri.parse('https://www.ubereats.com/search?q=$q'),
        ),
      if (_doorDash.contains(country))
        (
          Loc.alized.rest_doordash,
          Uri.parse('https://www.doordash.com/search/store/$q/'),
        ),
    ];
  }
}

/// Opens a restaurant's page.
Future<void> showRestaurantSheet(
  BuildContext context,
  Restaurant r, {
  required DateTime placeNow,
}) async {
  HapticFeedback.selectionClick();
  await Get.to<void>(
    () => RestaurantScreen(restaurant: r, placeNow: placeNow),
    preventDuplicates: false,
    routeName: '/restaurant/${r.id}',
  );
}

/// A restaurant as a full page, for people who travel to eat: its photos, what
/// it serves, the menu (photos of it, the dishes, or a link), when it is open
/// day by day, and every way to reach it. Not booked here: saved, added to a
/// trip, or found on a delivery app where one works.
class RestaurantScreen extends StatelessWidget {
  const RestaurantScreen({super.key, required this.restaurant, this.placeNow});

  final Restaurant restaurant;

  /// The time where the restaurant is; defaults to Today's clock.
  final DateTime? placeNow;

  static const _heroHeight = 320.0;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final b = context.brand;
    final now =
        placeNow ??
        (Get.isRegistered<NearYouController>()
            ? Get.find<NearYouController>().placeNow
            : DateTime.now());
    final stop = r.asStop;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: b.scaffold,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: _heroHeight,
            pinned: true,
            stretch: true,
            backgroundColor: b.scaffold,
            surfaceTintColor: Colors.transparent,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: _RoundButton(
                icon: Icons.arrow_back_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.maybePop(context),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SaveButton(item: stop, onPhoto: true),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: _Hero(restaurant: r, topInset: top),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: _Details(restaurant: r, placeNow: now),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: BoxDecoration(
            color: b.surface,
            border: Border(top: BorderSide(color: b.hairline)),
          ),
          child: Row(
            children: [
              Expanded(
                child: CommonButton(
                  isOutlined: true,
                  buttonText: Loc.alized.nu_directions,
                  onTap: () => openRestaurantInMaps(r),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CommonButton(
                  buttonText: Loc.alized.add_to_trip,
                  onTap: () => AddToPlanSheet.show(context, stop),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    elevation: 1,
    child: IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: 20),
      color: LuxColors.charcoal,
      onPressed: onTap,
    ),
  );
}

/// The photos, swiped through; the logo on LuxSav green when there are none,
/// or what it serves drawn large.
class _Hero extends StatefulWidget {
  const _Hero({required this.restaurant, required this.topInset});

  final Restaurant restaurant;
  final double topInset;

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  int _at = 0;

  @override
  Widget build(BuildContext context) {
    final r = widget.restaurant;
    final photos = r.photos;
    final b = context.brand;
    final base = b.isTanova ? b.ink : LuxColors.green;
    final second = b.isTanova ? const Color(0xFF2E2E2E) : LuxColors.greenHover;
    Widget fallback() => DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, second],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            bottom: -50,
            child: Icon(
              DiningIcons.forCuisine(r.cuisine),
              size: 260,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Center(
            child: r.logo != null
                ? Container(
                    width: 112,
                    height: 112,
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: AdaptiveImage(
                        r.logo!,
                        fit: BoxFit.contain,
                        errorBuilder: (_) => Icon(
                          DiningIcons.forCuisine(r.cuisine),
                          size: 44,
                          color: LuxColors.green,
                        ),
                      ),
                    ),
                  )
                : Icon(
                    DiningIcons.forCuisine(r.cuisine),
                    size: 64,
                    color: b.isTanova ? Colors.white : LuxColors.gold,
                  ),
          ),
        ],
      ),
    );
    if (photos.isEmpty) {
      // No photo of its own: a typical dish of what it serves, said to be so.
      final dish = r.cuisinePhoto;
      return Stack(
        fit: StackFit.expand,
        children: [
          AdaptiveImage(dish.url(width: 1000), errorBuilder: (_) => fallback()),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.3, 0.7, 1],
                  colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.45),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: GestureDetector(
              onTap: () => _open(Uri.parse(dish.sourcePage)),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${Loc.alized.rest_typical_dish(dish.dish)} · Wikimedia Commons',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          if (r.logo != null)
            Positioned(
              left: 16,
              bottom: 14,
              child: Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: AdaptiveImage(
                    r.logo!,
                    fit: BoxFit.contain,
                    errorBuilder: (_) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: photos.length,
          onPageChanged: (i) => setState(() => _at = i),
          itemBuilder: (_, i) => GestureDetector(
            onTap: () => PhotoViewer.open(context, photos, start: i),
            child: AdaptiveImage(photos[i], errorBuilder: (_) => fallback()),
          ),
        ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.25, 0.7, 1],
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.25),
                ],
              ),
            ),
          ),
        ),
        if (photos.length > 1)
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < photos.length && i < 8; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _at ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: i == _at ? 1 : 0.6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        if (r.logo != null)
          Positioned(
            left: 16,
            bottom: 14,
            child: Container(
              width: 52,
              height: 52,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: ClipOval(
                child: AdaptiveImage(
                  r.logo!,
                  fit: BoxFit.contain,
                  errorBuilder: (_) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Everything under the photos.
class _Details extends StatelessWidget {
  const _Details({required this.restaurant, required this.placeNow});

  final Restaurant restaurant;
  final DateTime placeNow;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final b = context.brand;
    final l = Loc.alized;
    final use24 = MediaQuery.alwaysUse24HourFormatOf(context);
    final open = RestaurantText.isOpen(r, placeNow);
    final openLine = RestaurantText.openLine(r, placeNow, use24: use24);
    final band = r.priceBand?.clamp(1, 4);
    final sub = [?r.cuisine, if (band != null) '\$' * band].join(' · ');
    final tags = [
      ...r.dietary,
      if (r.delivery) l.rest_delivery,
      if (r.takeaway) l.rest_takeaway,
      if (r.outdoor) l.rest_outdoor,
    ];
    // Directions is in the bar at the bottom; these are the other ways in.
    final actions = <(IconData, String, VoidCallback)>[
      if (r.phone != null)
        (
          Icons.call_outlined,
          l.rest_call,
          () => _open(Uri(scheme: 'tel', path: r.phone!.replaceAll(' ', ''))),
        ),
      if (r.whatsapp != null)
        (
          FontAwesomeIcons.whatsapp,
          l.rest_whatsapp,
          () => _open(
            Uri.parse(
              'https://wa.me/${r.whatsapp!.replaceAll(RegExp(r'[^0-9]'), '')}',
            ),
          ),
        ),
      if (r.email != null)
        (
          Icons.mail_outline,
          l.rest_email,
          () => _open(Uri(scheme: 'mailto', path: r.email)),
        ),
      if (r.url != null)
        (Icons.language, l.rest_website, () => _open(_web(r.url!))),
    ];
    final orderIn = OrderIn.links(r);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!r.isOpenData)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l.rest_pick.toUpperCase(),
              style: TextStyles(context).description().copyWith(
                fontSize: 11,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w700,
                color: b.accentText,
              ),
            ),
          ),
        Text(r.name, style: TextStyles(context).heading(fontSize: 30)),
        if (sub.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            sub,
            style: TextStyles(context).description().copyWith(fontSize: 14.5),
          ),
        ],
        if (openLine != null) ...[
          const SizedBox(height: 12),
          _StatusPill(text: openLine, open: open == true),
        ],
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final t in tags) _Tag(text: t)],
          ),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 22),
          _Actions(actions: actions),
        ],
        if (r.summary.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text(
            r.summary,
            style: TextStyles(
              context,
            ).regular().copyWith(fontSize: 15, height: 1.55, color: b.text),
          ),
        ],
        const SizedBox(height: 30),
        _MenuSection(restaurant: r),
        const SizedBox(height: 30),
        _Section(
          title: l.rest_hours,
          child: _Hours(restaurant: r, placeNow: placeNow, use24: use24),
        ),
        if (r.priceText != null || r.offeredBy != null) ...[
          const SizedBox(height: 30),
          _Section(
            title: l.rest_good_to_know,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (r.priceText != null)
                  _Fact(icon: Icons.payments_outlined, text: r.priceText!),
                _Fact(
                  icon: Icons.receipt_long_outlined,
                  text: l.rest_pay_there,
                ),
                if (r.offeredBy != null)
                  _Fact(
                    icon: Icons.storefront_outlined,
                    text: l.rest_offered_by(r.offeredBy!),
                  ),
              ],
            ),
          ),
        ],
        if (orderIn.isNotEmpty) ...[
          const SizedBox(height: 30),
          _Section(
            title: l.rest_order_in,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (label, uri) in orderIn)
                  OutlinedButton.icon(
                    onPressed: () => _open(uri),
                    icon: const Icon(Icons.delivery_dining_outlined, size: 18),
                    label: Text(label),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: b.primary,
                      side: BorderSide(color: b.hairline),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (r.isOpenData) ...[
          const SizedBox(height: 28),
          Text(
            l.rest_osm,
            style: TextStyles(context).description().copyWith(fontSize: 12),
          ),
        ],
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.text, required this.open});

  final String text;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final colour = open ? b.primary : b.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: open ? b.primary.withValues(alpha: 0.08) : b.fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: colour),
          ),
          const SizedBox(width: 7),
          Text(
            text,
            style: TextStyles(context).regular().copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colour,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        border: Border.all(color: b.hairline),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyles(context).regular().copyWith(fontSize: 12.5),
      ),
    );
  }
}

/// Directions, call, WhatsApp, email and website, as round buttons with a
/// word under each; only the ones this restaurant has.
class _Actions extends StatelessWidget {
  const _Actions({required this.actions});

  final List<(IconData, String, VoidCallback)> actions;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Row(
      children: [
        for (final (icon, label, onTap) in actions)
          Expanded(
            child: Semantics(
              button: true,
              label: label,
              child: ExcludeSemantics(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: b.hairline),
                          ),
                          child: Center(
                            child: Icon(icon, size: 20, color: b.primary),
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: TextStyles(context).regular().copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Keep each button the same width when there are only one or two.
        for (var i = actions.length; i < 4; i++) const Spacer(),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: TextStyles(context).heading(fontSize: 22)),
      const SizedBox(height: 12),
      child,
    ],
  );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.brand.accentText),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyles(context).regular().copyWith(fontSize: 14.5),
          ),
        ),
      ],
    ),
  );
}

/// The menu: photos of it (tap to read full screen), the dishes the portal
/// records, or a link to it online, with a word that it may have changed.
class _MenuSection extends StatelessWidget {
  const _MenuSection({required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final b = context.brand;
    final l = Loc.alized;
    final hasAny =
        r.menuImages.isNotEmpty || r.menu.isNotEmpty || r.menuUrl != null;
    final courses = <String, List<MenuDish>>{};
    for (final d in r.menu) {
      courses.putIfAbsent(d.course ?? '', () => []).add(d);
    }
    String courseName(String c) =>
        c.isEmpty ? '' : '${c[0].toUpperCase()}${c.substring(1)}s';
    final money = NumberFormat.simpleCurrency(name: 'USD');
    return _Section(
      title: l.rest_menu,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (r.menuImages.isNotEmpty) ...[
            SizedBox(
              height: 200,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: r.menuImages.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () =>
                      PhotoViewer.open(context, r.menuImages, start: i),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(LuxRadius.small),
                    child: Container(
                      width: 150,
                      decoration: BoxDecoration(
                        border: Border.all(color: b.hairline),
                        borderRadius: BorderRadius.circular(LuxRadius.small),
                      ),
                      child: AdaptiveImage(
                        r.menuImages[i],
                        errorBuilder: (_) => ColoredBox(color: b.fill),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          for (final e in courses.entries) ...[
            if (e.key.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 6),
                child: Text(
                  courseName(e.key).toUpperCase(),
                  style: TextStyles(context).description().copyWith(
                    fontSize: 11,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                    color: b.accentText,
                  ),
                ),
              ),
            for (final d in e.value)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.name,
                            style: TextStyles(context).regular().copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (d.description != null)
                            Text(
                              d.description!,
                              style: TextStyles(
                                context,
                              ).description().copyWith(fontSize: 13),
                            ),
                          if (d.dietary.isNotEmpty)
                            Text(
                              d.dietary.join(' · '),
                              style: TextStyles(context).description().copyWith(
                                fontSize: 12,
                                color: b.accentText,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (d.price != null && d.price! > 0) ...[
                      const SizedBox(width: 12),
                      Text(
                        money.format(d.price),
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
          if (r.menuUrl != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton.icon(
                onPressed: () => _open(_web(r.menuUrl!)),
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: Text(l.rest_menu_online),
                style: OutlinedButton.styleFrom(
                  foregroundColor: b.primary,
                  side: BorderSide(color: b.hairline),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: b.fill,
              borderRadius: BorderRadius.circular(LuxRadius.small),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: b.textSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hasAny ? l.rest_menu_note : l.rest_no_menu,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 13, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Monday to Sunday with today picked out, when the hours are known day by
/// day; otherwise the one line the portal has, or a word to call ahead.
class _Hours extends StatelessWidget {
  const _Hours({
    required this.restaurant,
    required this.placeNow,
    required this.use24,
  });

  final Restaurant restaurant;
  final DateTime placeNow;
  final bool use24;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final b = context.brand;
    final l = Loc.alized;
    final byDay = r.hoursByDay;
    String range(String h) {
      final p = h.split('-');
      if (p.length != 2) return h;
      try {
        return '${RestaurantText.clock(p[0], use24: use24)} – '
            '${RestaurantText.clock(p[1], use24: use24)}';
      } catch (_) {
        return h;
      }
    }

    if (byDay == null) {
      final h = r.hours;
      return _Fact(
        icon: Icons.schedule,
        text: h == null ? l.rest_hours_unknown : h.replaceAll('-', '–'),
      );
    }
    final monday = DateTime(2024, 1, 1); // a Monday, for the day names
    final today = placeNow.weekday - 1;
    return Column(
      children: [
        for (var i = 0; i < 7; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: i == today ? b.primary.withValues(alpha: 0.07) : null,
              borderRadius: BorderRadius.circular(LuxRadius.small),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    i == today
                        ? '${DateFormat.EEEE().format(monday.add(Duration(days: i)))} · ${l.rest_today}'
                        : DateFormat.EEEE().format(
                            monday.add(Duration(days: i)),
                          ),
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 14.5,
                      fontWeight: i == today
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
                Text(
                  byDay[Restaurant.weekdays[i]] == null
                      ? l.rest_closed_day
                      : range(byDay[Restaurant.weekdays[i]]!),
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 14.5,
                    fontWeight: i == today ? FontWeight.w700 : FontWeight.w400,
                    color: byDay[Restaurant.weekdays[i]] == null
                        ? b.textSecondary
                        : b.text,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Photos full screen on black, swiped through and pinched to read (a menu).
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.photos, this.start = 0});

  final List<String> photos;
  final int start;

  static Future<void> open(
    BuildContext context,
    List<String> photos, {
    int start = 0,
  }) => Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, _, _) => PhotoViewer(photos: photos, start: start),
      transitionsBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
    ),
  );

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final _pages = PageController(initialPage: widget.start);
  late int _at = widget.start;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(
      children: [
        PageView.builder(
          controller: _pages,
          itemCount: widget.photos.length,
          onPageChanged: (i) => setState(() => _at = i),
          itemBuilder: (_, i) => InteractiveViewer(
            maxScale: 5,
            child: Center(
              child: AdaptiveImage(
                widget.photos[i],
                fit: BoxFit.contain,
                errorBuilder: (_) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white54,
                  size: 40,
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const Spacer(),
                if (widget.photos.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Text(
                      '${_at + 1} / ${widget.photos.length}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
