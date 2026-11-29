import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/modules/today/near_you_text.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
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

  /// "Open until 23:00" while the doors are open, "Opens 12:00" otherwise;
  /// null when the hours aren't known.
  static String? openLine(
    Restaurant r,
    DateTime placeNow, {
    required bool use24,
  }) {
    if (r.opens == null || r.closes == null) return null;
    final now = placeNow.hour * 60 + placeNow.minute;
    return r.isOpenAt(now)
        ? Loc.alized.rest_open_until(clock(r.closes!, use24: use24))
        : Loc.alized.rest_opens_at(clock(r.opens!, use24: use24));
  }
}

/// Opens a search for the restaurant in the phone's maps app (the portal
/// has no coordinates for it), falling back to the web.
Future<void> openRestaurantInMaps(Restaurant r) async {
  final place = Catalogue.destination(r.destinationId).name;
  final q = Uri.encodeQueryComponent('${r.name}, $place');
  for (final u in [
    Uri.parse('geo:0,0?q=$q'),
    Uri.parse('https://www.google.com/maps/search/?api=1&query=$q'),
  ]) {
    try {
      if (await launchUrl(u, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Try the next.
    }
  }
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

Future<void> _openWebsite(String url) async {
  final withScheme = url.startsWith('http') ? url : 'https://$url';
  try {
    await launchUrl(
      Uri.parse(withScheme),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    // Nothing to fall back to.
  }
}

/// A restaurant's details: what it is, what it costs, when it is open, and a
/// way to get there. Shared by the bottom sheet and the full page.
class RestaurantBody extends StatelessWidget {
  const RestaurantBody({
    super.key,
    required this.restaurant,
    required this.placeNow,
  });

  final Restaurant restaurant;
  final DateTime placeNow;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final b = context.brand;
    final use24 = MediaQuery.alwaysUse24HourFormatOf(context);
    final open = RestaurantText.openLine(r, placeNow, use24: use24);
    Widget fact(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: b.accentText),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (r.isPartner)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              Loc.alized.rest_pick.toUpperCase(),
              style: TextStyles(context).description().copyWith(
                fontSize: 11,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w600,
                color: b.accentText,
              ),
            ),
          ),
        Text(r.name, style: TextStyles(context).heading(fontSize: 28)),
        if (r.cuisine != null) ...[
          const SizedBox(height: 2),
          Text(
            r.cuisine!,
            style: TextStyles(context).description().copyWith(fontSize: 14),
          ),
        ],
        if (r.summary.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            r.summary,
            style: TextStyles(context).description().copyWith(
              fontSize: 14.5,
              height: 1.45,
              color: b.text,
            ),
          ),
        ],
        const SizedBox(height: 18),
        if (r.priceText != null) fact(Icons.payments_outlined, r.priceText!),
        if (r.hours != null)
          fact(Icons.schedule, '${r.hours}${open == null ? '' : ' · $open'}'),
        if (r.offeredBy != null)
          fact(
            Icons.storefront_outlined,
            Loc.alized.rest_offered_by(r.offeredBy!),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: CommonButton(
                buttonText: Loc.alized.nu_directions,
                onTap: () => openRestaurantInMaps(r),
              ),
            ),
            if (r.url != null) ...[
              const SizedBox(width: 10),
              Expanded(
                child: CommonButton(
                  isOutlined: true,
                  buttonText: Loc.alized.rest_website,
                  onTap: () => _openWebsite(r.url!),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

Future<void> showRestaurantSheet(
  BuildContext context,
  Restaurant r, {
  required DateTime placeNow,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
    child: RestaurantBody(restaurant: r, placeNow: placeNow),
  ),
);

/// A restaurant as a full page, for when one is opened from a plan.
class RestaurantScreen extends StatelessWidget {
  const RestaurantScreen({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final placeNow = Get.isRegistered<NearYouController>()
        ? Get.find<NearYouController>().placeNow
        : DateTime.now();
    return Scaffold(
      backgroundColor: context.brand.scaffold,
      appBar: LuxAppBar(title: restaurant.name),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: RestaurantBody(restaurant: restaurant, placeNow: placeNow),
        ),
      ),
    );
  }
}
