import 'dart:async';
import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/pill_button.dart';
import 'package:luxsav_companion/config/app_config.dart';
import 'package:share_plus/share_plus.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/widgets/deposit_note.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/booking/booking_screen.dart';
import 'package:luxsav_companion/modules/discover/destination_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/discover/image_viewer_screen.dart';
import 'package:luxsav_companion/modules/discover/package_itinerary.dart';
import 'package:luxsav_companion/modules/discover/stage_timeline.dart';
import 'package:luxsav_companion/modules/plan/add_to_plan_sheet.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/modules/today/restaurant_sheet.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';
import 'package:luxsav_companion/widgets/addon_sheet.dart';
import 'package:luxsav_companion/widgets/choice_sheets.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/widgets/addon_tile.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// One screen for every kind of LuxSav service. Sections appear only when the
/// platform has the data: vehicles for transport, room types for stays.
class ServiceDetailScreen extends StatefulWidget {
  const ServiceDetailScreen({super.key, required this.item});

  final ServiceItem item;

  /// Opens a listing. Always a new page, even from another listing's page
  /// ("You might also like"): GetX would otherwise refuse a second page of
  /// the same kind and the tap would do nothing.
  static Future<T?>? open<T>(ServiceItem item) => Get.to<T>(
    () => ServiceDetailScreen(item: item),
    preventDuplicates: false,
    routeName: '/listing/${item.id}',
  );

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  @override
  void initState() {
    super.initState();
    final item = widget.item;
    unawaited(
      AnalyticsService.viewItem(
        item.id,
        item.name,
        item.category.name,
        price: item.price > 0 ? item.price : null,
        currency: 'USD',
      ),
    );
  }

  bool _expanded = false;

  /// A link to this listing: opens it in the app where LuxSav is installed,
  /// and a page with its photo and the stores where it is not.
  Future<void> _share(ServiceItem item) async {
    unawaited(AnalyticsService.share('listing', item.id, 'link'));
    final link =
        'https://${AppConfig.linkHost}/s/${item.destinationId}/${item.id}';
    try {
      await SharePlus.instance.share(
        ShareParams(text: '${item.name} · LuxSav\n$link', subject: item.name),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    // A restaurant stop from a day plan: not sold here, so no booking page.
    if (Catalogue.restaurantOf(item) case final restaurant?) {
      return RestaurantScreen(restaurant: restaurant);
    }
    final destination = item.destination;
    final facts = <(IconData, String)>[
      (ServiceLabels.icon(item.category), ServiceLabels.kind(item)),
      if (ServiceLabels.duration(item).isNotEmpty)
        (Icons.schedule, ServiceLabels.duration(item)),
      if (item.packageNights != null)
        (Icons.nights_stay_outlined, Loc.alized.n_nights(item.packageNights!)),
      if (item.board != null)
        (Icons.restaurant_outlined, boardLabel(item.board!)),
      if (item.isExperience && (item.minAge ?? 0) >= 4)
        (Icons.child_care, Loc.alized.ages_from(item.minAge!)),
      if (item.isExperience && item.maxPax < 20)
        (Icons.groups_outlined, Loc.alized.max_group(item.maxPax)),
      if (item.isExperience && item.minPax > 1)
        (Icons.groups_outlined, Loc.alized.min_group(item.minPax)),
      (Icons.place_outlined, '${destination.name}, ${destination.country}'),
      if (item.offeredBy case final by?)
        (Icons.verified_outlined, Loc.alized.rest_offered_by(by)),
    ];
    // Only this listing's own photographs: never other listings' pictures
    // shown as if they were this one's.
    final gallery = [
      for (final u in item.images)
        if (u != item.image) u,
    ];
    final allImages = <String>[if (item.image != null) item.image!, ...gallery];
    final similar = Catalogue.similarTo(item);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: item.image == null ? 190 : 300,
            pinned: true,
            stretch: true,
            backgroundColor: AppTheme.scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            leading: const Padding(
              padding: EdgeInsets.all(8),
              child: PhotoBackButton(),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Semantics(
                  button: true,
                  label: Loc.alized.share_listing,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _share(item),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.ios_share,
                        size: 19,
                        color: AppTheme.primaryTextColor,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: SaveButton(item: item, onPhoto: true),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: GestureDetector(
                onTap: allImages.isEmpty
                    ? null
                    : () => Get.to(
                        () => ImageViewerScreen(
                          images: allImages,
                          initialIndex: 0,
                        ),
                      ),
                child: Hero(
                  tag: 'service-photo-${item.id}',
                  child: ServicePhoto.of(item, height: 300),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 120),
            sliver: SliverList.list(
              children: [
                Eyebrow(
                  ServiceLabels.category(item.category),
                  color: AppTheme.accentTextColor,
                ),
                const SizedBox(height: 4),
                Text(
                  item.name,
                  style: TextStyles(context).heading(fontSize: 32),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    for (final (icon, label) in facts)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 16,
                            color: AppTheme.secondaryTextColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: TextStyles(
                              context,
                            ).description().copyWith(fontSize: 13.5),
                          ),
                        ],
                      ),
                  ],
                ),
                if (item.rating != null) ...[
                  const SizedBox(height: 10),
                  RatingLine(item.rating!),
                ],
                if (item.category != ServiceCategory.package) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: PillButton(
                      label: Loc.alized.add_to_trip,
                      icon: Icons.event_available_outlined,
                      dense: false,
                      onTap: () => AddToPlanSheet.show(context, item),
                    ),
                  ),
                ],
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Text(
                    item.description,
                    maxLines: _expanded ? null : 5,
                    overflow: _expanded ? null : TextOverflow.fade,
                    style: TextStyles(
                      context,
                    ).regular().copyWith(fontSize: 15, height: 1.55),
                  ),
                  if (item.description.length > 260)
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor: AppTheme.primaryColor,
                      ),
                      onPressed: () => setState(() => _expanded = !_expanded),
                      child: Text(
                        _expanded ? Loc.alized.less : Loc.alized.read_more,
                      ),
                    ),
                ],
                if (item.category == ServiceCategory.event &&
                    (item.eventDates.isNotEmpty ||
                        item.tickets.isNotEmpty)) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: 'When',
                    padding: const EdgeInsets.only(bottom: 10),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final d in item.eventDates.take(8))
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              LuxRadius.control,
                            ),
                            border: AppTheme.hairlineBorder,
                          ),
                          child: Text(
                            '${DateFormat('EEE d MMM').format(d)}'
                            '${item.eventStart == null ? '' : ' · ${item.eventStart}'}',
                            style: TextStyles(
                              context,
                            ).regular().copyWith(fontSize: 13.5),
                          ),
                        ),
                    ],
                  ),
                  for (final t in item.tickets)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _row(
                        context,
                        Icons.confirmation_number_outlined,
                        t.name,
                        null,
                        ServiceLabels.money(t.price),
                      ),
                    ),
                ],
                StageTimeline(item: item),
                PackageItinerary(item: item),
                if (item.steps.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.how_it_goes,
                    padding: const EdgeInsets.only(bottom: 10),
                  ),
                  for (final (i, step) in item.steps.indexed)
                    _step(
                      context,
                      i + 1,
                      step,
                      last: i == item.steps.length - 1,
                    ),
                ],
                if (item.vehicles.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.vehicles,
                    padding: const EdgeInsets.only(bottom: 10),
                  ),
                  // Each opens in full (its photos, seats, day rate); "Hire
                  // this" goes straight to booking it, no trip needed.
                  for (final v in item.vehicles)
                    if (v.photos.isNotEmpty)
                      GestureDetector(
                        onTap: () => _openVehicle(item, v),
                        child: _vehicleCard(context, item, v),
                      )
                    else
                      ChoiceCard(
                        title: v.name,
                        subtitle: [
                          if (v.capacity != null)
                            Loc.alized.n_seats(v.capacity!),
                          if (v.details.isNotEmpty) v.details,
                        ].join(' · '),
                        price: Loc.alized.car_day_rate(
                          ServiceLabels.money(item.price + v.extra),
                        ),
                        image: item.image,
                        onTap: () => _openVehicle(item, v),
                      ),
                ],
                if (item.routes.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.route_fares,
                    padding: const EdgeInsets.only(bottom: 10),
                  ),
                  // Each route is an option: tapping one books it.
                  for (final r in item.routes)
                    InkWell(
                      onTap: () => Get.to(
                        () => BookingScreen(
                          title: item.name,
                          subtitle:
                              '${item.destination.name}, ${item.destination.country}',
                          item: item,
                          route: r,
                        ),
                      ),
                      child: _row(
                        context,
                        Icons.route_outlined,
                        r.name,
                        [
                          Loc.alized.per_person_one_way,
                          if (r.childPrice != null)
                            Loc.alized.child_fare(
                              ServiceLabels.money(r.childPrice!),
                            ),
                          if (r.note.isNotEmpty) r.note,
                        ].join(' · '),
                        ServiceLabels.money(r.price),
                      ),
                    ),
                ],
                if (item.rooms.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.room_types,
                    padding: const EdgeInsets.only(bottom: 10),
                  ),
                  // Each room in full (its photos, beds, who it sleeps);
                  // "Book this room" goes on with it chosen.
                  for (final r in item.rooms)
                    ChoiceCard(
                      title: r.name,
                      subtitle: [
                        'Sleeps ${r.sleeps}',
                        if ((r.beds ?? 0) > 0)
                          '${r.beds} ${r.beds == 1 ? 'bed' : 'beds'}',
                        if ((r.size ?? 0) > 0) '${r.size} m²',
                      ].join(' · '),
                      price:
                          '${ServiceLabels.money(r.price)} ${Loc.alized.unit_per_night}',
                      image: r.image ?? item.image,
                      sizes: r.image != null ? r.imageSizes : item.imageSizes,
                      onTap: () => _openRoom(item, r),
                    ),
                ],
                if (item.includes.isNotEmpty || item.itinerary.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.whats_included,
                    padding: const EdgeInsets.only(bottom: 8),
                  ),
                  for (final line in [
                    ...ServiceLabels.includesOf(item.includes),
                    ...PackageItinerary.includedLines(item),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 9, right: 10),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              line,
                              style: TextStyles(
                                context,
                              ).regular().copyWith(fontSize: 15, height: 1.45),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (item.excludes.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: Loc.alized.not_included,
                    padding: const EdgeInsets.only(bottom: 8),
                  ),
                  for (final line in item.excludes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 3, right: 8),
                            child: Icon(
                              Icons.close,
                              size: 15,
                              color: AppTheme.secondaryTextColor,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              line,
                              style: TextStyles(
                                context,
                              ).regular().copyWith(fontSize: 15, height: 1.45),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (item.goodToKnow.isNotEmpty || item.minAge != null) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.good_to_know,
                    padding: const EdgeInsets.only(bottom: 8),
                  ),
                  if (item.minAge != null)
                    _note(
                      context,
                      Loc.alized.minimum_age_q,
                      Loc.alized.n_years(item.minAge!),
                    ),
                  for (final n in item.goodToKnow)
                    _note(context, n.question, n.answer),
                ],
                // A stay's house rules and its times, as the property states them.
                if (item.houseRules.isNotEmpty ||
                    item.checkIn != null ||
                    item.checkOut != null) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.house_rules,
                    padding: const EdgeInsets.only(bottom: 8),
                  ),
                  if (item.checkIn != null)
                    _note(context, Loc.alized.check_in, item.checkIn!),
                  if (item.checkOut != null)
                    _note(context, Loc.alized.check_out, item.checkOut!),
                  for (final r in item.houseRules)
                    _note(context, r.question, r.answer),
                ],
                // Its child price and paid add-ons, as Tanova lists them;
                // they are chosen on the trip's activity, and booked with it.
                if (item.childPrice != null || item.addons.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  const SectionHeader(
                    title: 'Prices',
                    padding: EdgeInsets.only(bottom: 8),
                  ),
                  _row(
                    context,
                    Icons.person_outline_rounded,
                    item.addons.isEmpty ? 'Adult' : 'Adult · from',
                    null,
                    ServiceLabels.money(item.price),
                  ),
                  if (item.childPrice != null)
                    _row(
                      context,
                      Icons.child_care_rounded,
                      'Child',
                      null,
                      ServiceLabels.money(item.childPrice!),
                    ),
                  // Each option with its picture and what it is (the boat,
                  // the meal, the longer flight).
                  if (item.addons.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    SectionHeader(
                      title: item.addons.every((a) => a.chooseOne)
                          ? 'Options · choose one'
                          : 'Options',
                      padding: const EdgeInsets.only(bottom: 8),
                    ),
                  ],
                  // Tapped, each opens in full to read, then books with it.
                  for (final a in item.addons)
                    AddonTile(
                      addon: a,
                      fallback: item.image,
                      fallbackSizes: item.imageSizes,
                      onTap: () => _openAddon(item, a),
                    ),
                ],
                if (item.securityDeposit case final d?) ...[
                  const SizedBox(height: 26),
                  DepositNote(amount: d),
                ],
                if (item.cancellation != null) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.cancellation_title,
                    padding: const EdgeInsets.only(bottom: 8),
                  ),
                  Text(
                    item.cancellation!,
                    style: TextStyles(
                      context,
                    ).regular().copyWith(fontSize: 14, height: 1.5),
                  ),
                ],
                if (item.address.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.address_label,
                    padding: const EdgeInsets.only(bottom: 8),
                  ),
                  Text(
                    item.address,
                    style: TextStyles(context).regular().copyWith(fontSize: 15),
                  ),
                ],
                if (gallery.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: 'Gallery',
                    padding: const EdgeInsets.only(bottom: 10),
                  ),
                  SizedBox(
                    height: 140,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: gallery.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => InkWell(
                        borderRadius: BorderRadius.circular(
                          LuxRadius.small + 2,
                        ),
                        onTap: () => Get.to(
                          () => ImageViewerScreen(
                            images: allImages,
                            initialIndex: i + 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            LuxRadius.small + 2,
                          ),
                          child: AdaptiveImage(
                            gallery[i],
                            width: 200,
                            height: 140,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (item.address.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(
                    title: Loc.alized.location,
                    padding: const EdgeInsets.only(bottom: 10),
                  ),
                  _locationCard(context, item),
                ],
                const SizedBox(height: 26),
                InkWell(
                  borderRadius: BorderRadius.circular(LuxRadius.card),
                  onTap: () =>
                      Get.to(() => DestinationScreen(destination: destination)),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(LuxRadius.card),
                      border: AppTheme.hairlineBorder,
                      color: AppTheme.backgroundColor,
                    ),
                    child: Row(
                      children: [
                        ServicePhoto(
                          image: destination.image,
                          category: item.category,
                          width: 52,
                          height: 52,
                          radius: LuxRadius.small,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                Loc.alized.more_in(destination.name),
                                style: TextStyles(
                                  context,
                                ).cardName(fontSize: 19),
                              ),
                              Text(
                                destination.country,
                                style: TextStyles(
                                  context,
                                ).description().copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: AppTheme.secondaryTextColor,
                        ),
                      ],
                    ),
                  ),
                ),
                if (similar.isNotEmpty) ...[
                  const SizedBox(height: 30),
                  SectionHeader(
                    title: item.category == ServiceCategory.stay
                        ? Loc.alized.more_places_to_stay
                        : Loc.alized.you_might_also_like,
                    padding: const EdgeInsets.only(bottom: 12),
                  ),
                  LuxCarousel(
                    bleed: 24,
                    height: LuxCarousel.scaled(context, 260),
                    itemCount: similar.length,
                    itemBuilder: (_, i) => ServiceTileCard(
                      item: similar[i],
                      width: 200,
                      height: 260,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          12 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          border: Border(top: BorderSide(color: AppTheme.cardBorderColor)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.price <= 0
                        ? Loc.alized.no_charge
                        : ServiceLabels.money(item.price),
                    style: TextStyles(context).price(fontSize: 26),
                  ),
                  if (item.price > 0)
                    Text(
                      item.pricePerTrip != null
                          ? '${ServiceLabels.unit(item.priceUnit)} · ${ServiceLabels.money(item.pricePerTrip!)} ${Loc.alized.unit_per_trip}'
                          : ServiceLabels.unit(item.priceUnit),
                      style: TextStyles(
                        context,
                      ).description().copyWith(fontSize: 12.5),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 150,
              // Getting around is booked with a trip (a car on its days, a
              // transfer to each activity), never on its own, as on luxsav.com.
              child: CommonButton(
                buttonText: item.subtype == 'route_transfers'
                    ? Loc.alized.book_now
                    : _hireable(item)
                    ? 'Hire now'
                    : item.category == ServiceCategory.transport
                    ? Loc.alized.add_to_trip
                    : Loc.alized.book_now,
                onTap: () {
                  // Airport and border transfers: a route, a day, the party.
                  if (item.subtype == 'route_transfers') {
                    Get.to(
                      () => BookingScreen(
                        title: item.name,
                        subtitle:
                            '${item.destination.name}, ${item.destination.country}',
                        item: item,
                      ),
                    );
                    return;
                  }
                  if (item.category == ServiceCategory.transport &&
                      !_hireable(item)) {
                    AddToPlanSheet.show(context, item);
                    return;
                  }
                  Get.to(
                    () => BookingScreen(
                      title: item.name,
                      subtitle:
                          '${item.destination.name}, ${item.destination.country}',
                      item: item,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A car with driver or a self-drive car: hired on its own, for some days.
  static bool _hireable(ServiceItem item) =>
      (item.subtype == 'car_hire' || item.subtype == 'chauffeured_car') &&
      item.vehicles.isNotEmpty;

  int get _party => Get.isRegistered<TanovaController>()
      ? Get.find<TanovaController>().party.size
      : 1;

  /// A room in full; "Book this room" books the stay with it (and how many).
  Future<void> _openRoom(ServiceItem item, RoomType r) async {
    final pick = await RoomSheet.show(
      context,
      room: r,
      stay: item,
      actionLabel: 'Book this room',
    );
    if (pick == null || pick.count < 1 || !mounted) return;
    Get.to(
      () => BookingScreen(
        title: item.name,
        subtitle: '${item.destination.name}, ${item.destination.country}',
        item: item,
        rooms: {r: pick.count},
      ),
    );
  }

  /// A vehicle in full; "Hire this" books it, no trip needed.
  Future<void> _openVehicle(ServiceItem item, Vehicle v) async {
    final ok = await VehicleSheet.show(
      context,
      vehicle: v,
      transport: item,
      party: _party,
      actionLabel: _hireable(item) ? 'Hire this' : 'Close',
    );
    if (ok != true || !_hireable(item) || !mounted) return;
    Get.to(
      () => BookingScreen(
        title: item.name,
        subtitle: '${item.destination.name}, ${item.destination.country}',
        item: item,
        vehicle: v,
      ),
    );
  }

  /// An option in full: its picture, what it is, and for how many; "Book
  /// with this" goes on to booking with it already chosen.
  Future<void> _openAddon(ServiceItem item, ServiceAddon a) async {
    final party = _party;
    final pick = await AddonSheet.show(
      context,
      addon: a,
      fallback: item.image,
      fallbackSizes: item.imageSizes,
      partySize: party,
      actionLabel: 'Book with this',
    );
    if (pick == null || !pick.take || !mounted) return;
    final defaults = AddonChoice.defaults(item.addons);
    Get.to(
      () => BookingScreen(
        title: item.name,
        subtitle: '${item.destination.name}, ${item.destination.country}',
        item: item,
        extras: defaults.contains(a.key)
            ? defaults
            : AddonChoice.toggle(item.addons, defaults, a),
        extraQty: pick.people < party ? {a.key: pick.people} : const {},
      ),
    );
  }

  /// One step of how it goes: its number on a line, the step beside it.
  Widget _step(
    BuildContext context,
    int n,
    ServiceStep step, {
    required bool last,
  }) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$n',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (!last)
              Expanded(
                child: Container(width: 2, color: AppTheme.accentTextColor),
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : 16, top: 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (step.detail.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      step.detail,
                      style: TextStyles(
                        context,
                      ).description().copyWith(fontSize: 14, height: 1.45),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  /// A question and its answer, under "Good to know".
  Widget _note(BuildContext context, String q, String a) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          q,
          style: TextStyles(
            context,
          ).regular().copyWith(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          a,
          style: TextStyles(
            context,
          ).description().copyWith(fontSize: 14, height: 1.45),
        ),
      ],
    ),
  );

  /// A hire car as a photo card: its photo (tap for the gallery), what it is
  /// and what it costs a day, the transport's day rate included.
  Widget _vehicleCard(BuildContext context, ServiceItem item, Vehicle v) {
    final perDay = item.price + v.extra;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(LuxRadius.card),
        border: AppTheme.hairlineBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: () => Get.to(() => ImageViewerScreen(images: v.photos)),
            child: Stack(
              children: [
                AdaptiveImage(v.photos.first, height: 180),
                if (v.photos.length > 1)
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(LuxRadius.small),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.photo_library_outlined,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${v.photos.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.name,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (v.details.isNotEmpty || v.capacity != null)
                        Text(
                          v.details.isNotEmpty
                              ? v.details
                              : Loc.alized.n_seats(v.capacity!),
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 12.5),
                        ),
                    ],
                  ),
                ),
                Text(
                  Loc.alized.car_day_rate(ServiceLabels.money(perDay)),
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    IconData icon,
    String title,
    String? subtitle,
    String trailing,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(LuxRadius.small + 4),
        border: AppTheme.hairlineBorder,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppTheme.accentTextColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 12.5),
                  ),
              ],
            ),
          ),
          Text(
            trailing,
            style: TextStyles(
              context,
            ).regular().copyWith(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  /// Where it is: the address, and a way to open it in the phone's maps.
  /// The portal's own position is used when it has one; otherwise the
  /// address is searched. No pretend map.
  Widget _locationCard(BuildContext context, ServiceItem item) {
    final p = item.locationApprox ? null : item.location;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LuxRadius.card),
        border: AppTheme.hairlineBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.location_on_outlined, color: AppTheme.primaryColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.address,
                  style: TextStyles(context).regular().copyWith(fontSize: 13.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PillButton(
            label: Loc.alized.open_in_maps,
            icon: Icons.map_outlined,
            onTap: () => openPlaceInMaps(
              '${item.address}, ${item.destination.name}',
              lat: p?.lat,
              lng: p?.lng,
            ),
          ),
        ],
      ),
    );
  }
}
