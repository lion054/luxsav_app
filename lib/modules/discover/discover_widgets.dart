import 'dart:convert';

import 'package:luxsav_companion/services/hero_photos.dart';
import 'package:luxsav_companion/widgets/tap_effect.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/lux_logo.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/modules/saved/saved_screen.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';

/// Labels and icons shared by every screen that lists LuxSav services.
class ServiceLabels {
  ServiceLabels._();

  static String category(ServiceCategory c) => switch (c) {
    ServiceCategory.activity => Loc.alized.cat_activities,
    ServiceCategory.stay => Loc.alized.cat_stays,
    ServiceCategory.package => Loc.alized.cat_packages,
    ServiceCategory.transport => Loc.alized.cat_transport,
    ServiceCategory.event => Loc.alized.cat_events,
  };

  static String categorySubtitle(ServiceCategory c) => switch (c) {
    ServiceCategory.activity => Loc.alized.cat_activities_sub,
    ServiceCategory.stay => Loc.alized.cat_stays_sub,
    ServiceCategory.package => Loc.alized.cat_packages_sub,
    ServiceCategory.transport => Loc.alized.cat_transport_sub,
    ServiceCategory.event => Loc.alized.cat_events_sub,
  };

  /// The icon for one service: a restaurant gets a fork and knife rather than
  /// the activity icon.
  static IconData iconFor(ServiceItem s) =>
      s.subtype == 'restaurant' ? Icons.restaurant : icon(s.category);

  static IconData icon(ServiceCategory c) => switch (c) {
    ServiceCategory.activity => Icons.hiking,
    ServiceCategory.stay => Icons.king_bed_outlined,
    ServiceCategory.package => Icons.luggage_outlined,
    ServiceCategory.transport => Icons.directions_car_outlined,
    ServiceCategory.event => Icons.celebration_outlined,
  };

  /// What kind of service this is, in a few words.
  static String kind(ServiceItem s) => switch (s.subtype) {
    'day_trip' => Loc.alized.day_trip,
    'package' => Loc.alized.package_label,
    'stay' => Loc.alized.stay_label,
    'own_transport' => Loc.alized.own_transport,
    'some_transfers' => Loc.alized.transfers,
    'route_transfers' => Loc.alized.transport_group_routes,
    'transport_pass' => Loc.alized.transport_pass,
    'car_hire' => Loc.alized.car_hire,
    'chauffeured_car' => Loc.alized.chauffeur,
    'event' => Loc.alized.event_label,
    _ => s.type.isNotEmpty ? s.type : Loc.alized.activity_label,
  };

  static String duration(ServiceItem s) {
    final h = s.durationHours;
    if (h == null || h <= 0) return '';
    if (h >= 24) return Loc.alized.n_days((h / 24).round());
    return Loc.alized.n_hours(h);
  }

  static String unit(String priceUnit) => switch (priceUnit) {
    'per person' => Loc.alized.unit_per_person,
    'per night' => Loc.alized.unit_per_night,
    'per day' => Loc.alized.unit_per_day,
    _ => priceUnit,
  };

  /// A USD price shown in the traveller's chosen display currency.
  static String money(double amount) =>
      Get.find<CurrencyController>().format(amount);

  /// A price with its unit, always. Own transport is free, so say so.
  /// What a service includes, one line each. The platform sends either plain
  /// text or a JSON list.
  static List<String> includesOf(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return const [];
    if (t.startsWith('[')) {
      try {
        final d = jsonDecode(t);
        if (d is List) {
          return [
            for (final e in d)
              if (e.toString().trim().isNotEmpty) e.toString().trim(),
          ];
        }
      } catch (_) {
        // Not JSON after all: show it as it came.
      }
    }
    return [t];
  }

  static String price(ServiceItem s) => s.subtype == 'restaurant'
      ? (s.includes.isEmpty ? Loc.alized.rest_pay_there : s.includes)
      : s.price <= 0
      ? Loc.alized.no_charge
      : '${money(s.price)} ${unit(s.priceUnit)}';
}

/// A listing's photo, loaded at the size it is shown (see [AdaptiveImage]).
///
/// When the platform has no photo of it, the destination's own LuxSav
/// photograph stands in, labelled with what the listing is and where (so it
/// reads as the place, never as a picture of the listing itself). With no
/// photo at all, a designed tile in the brand's green with the category's icon.
class ServicePhoto extends StatelessWidget {
  const ServicePhoto({
    super.key,
    required this.image,
    required this.category,
    this.width,
    this.height,
    this.radius = 0,
    this.icon,
    this.sizes,
    this.colour,
    this.standIn,
    this.standInLabel,
  });

  /// The listing's photo, with its sizes, colour and destination stand-in.
  ServicePhoto.of(
    ServiceItem item, {
    Key? key,
    double? width,
    double? height,
    double radius = 0,
    IconData? icon,
    bool label = true,
  }) : this(
         key: key,
         // A package with no photo of its own shows what is in it.
         image: item.image ?? PackageCovers.of(item)?.url,
         category: item.category,
         width: width,
         height: height,
         radius: radius,
         icon: icon,
         sizes: item.image != null
             ? item.imageSizes
             : PackageCovers.of(item)?.sizes,
         colour: item.image != null
             ? item.imageColour
             : PackageCovers.of(item)?.colour,
         standIn: item.destination.image,
         // Off where the card already says what and where it is.
         standInLabel: label
             ? '${ServiceLabels.category(item.category)} · ${item.destination.name}'
             : null,
       );

  final String? image;
  final ServiceCategory category;

  /// Overrides the category's icon on the designed tile shown without a photo.
  final IconData? icon;
  final double? width;
  final double? height;
  final double radius;
  final ImageSizes? sizes;
  final int? colour;

  /// The destination's photograph, used when the listing has none.
  final String? standIn;

  /// What the stand-in is labelled with, e.g. "Activities · Victoria Falls".
  final String? standInLabel;

  Widget _tile(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: DesignedTile(
      icon: icon ?? ServiceLabels.icon(category),
      iconSize: ((height ?? 80) * 0.30).clamp(20.0, 44.0),
    ),
  );

  Widget _fallback(BuildContext context) {
    final photo = standIn;
    if (photo == null) return _tile(context);
    // Small thumbnails have no room for a label.
    final label = (height ?? 200) >= 90 ? standInLabel : null;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AdaptiveImage(
            photo,
            width: width,
            height: height,
            errorBuilder: _tile,
          ),
          if (label != null)
            Positioned(
              left: 10,
              bottom: 10,
              right: 10,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: LuxColors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final child = image != null
        ? AdaptiveImage(
            image!,
            width: width,
            height: height,
            sizes: sizes,
            colour: colour,
            errorBuilder: _fallback,
          )
        : _fallback(context);
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}

/// The brand's stand-in for a missing photo: a soft green gradient, the icon in
/// gold, and a faint larger copy of it bleeding off the corner. (In dark mode,
/// the dark surface.)
class DesignedTile extends StatelessWidget {
  const DesignedTile({super.key, required this.icon, this.iconSize = 30});

  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final light = AppTheme.isLightMode;
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: light
                  ? const [LuxColors.green, LuxColors.greenHover]
                  : const [LuxColors.darkSurface, LuxColors.darkBorder],
            ),
          ),
        ),
        Positioned(
          right: -iconSize * 0.5,
          bottom: -iconSize * 0.6,
          child: Opacity(
            opacity: 0.14,
            child: LuxLogo.mark(height: iconSize * 3.2, onDark: true),
          ),
        ),
        Center(
          child: Icon(icon, size: iconSize, color: LuxColors.gold),
        ),
      ],
    );
  }
}

class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.item, this.onPhoto = false});

  final ServiceItem item;

  /// On top of a photo the heart sits on a white disc so it stays visible.
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SavedController>(
      builder: (saved) {
        final isSaved = saved.isSaved(item);
        final icon = AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutBack,
            ),
            child: child,
          ),
          child: Icon(
            isSaved ? Icons.favorite : Icons.favorite_border,
            key: ValueKey<bool>(isSaved),
            size: 20,
            color: isSaved ? LuxColors.green : AppTheme.primaryTextColor,
          ),
        );
        return Semantics(
          button: true,
          label: isSaved ? Loc.alized.saved : Loc.alized.save,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              HapticFeedback.lightImpact();
              final was = saved.isSaved(item);
              saved.toggle(item);
              // Says where it went, and lets a slip be undone.
              final messenger = ScaffoldMessenger.maybeOf(context);
              messenger
                ?..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 3),
                    content: Text(
                      was ? Loc.alized.saved_removed : Loc.alized.saved_added,
                    ),
                    action: SnackBarAction(
                      label: was ? Loc.alized.undo : Loc.alized.saved_view,
                      onPressed: was
                          ? () => saved.restore(item)
                          : SavedScreen.open,
                    ),
                  ),
                );
            },
            child: onPhoto
                ? Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: icon,
                  )
                : Padding(padding: const EdgeInsets.all(6), child: icon),
          ),
        );
      },
    );
  }
}

/// Row-style card used in destination, category, search and saved lists.
class ServiceRowCard extends StatelessWidget {
  const ServiceRowCard({
    super.key,
    required this.item,
    this.showDestination = true,
    this.action,
  });

  final ServiceItem item;
  final bool showDestination;

  /// A button shown inside the card, under the price.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final meta = [
      ServiceLabels.kind(item),
      if (ServiceLabels.duration(item).isNotEmpty) ServiceLabels.duration(item),
    ].join(' · ');

    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: () => ServiceDetailScreen.open(item),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          border: AppTheme.hairlineBorder,
        ),
        // The photo runs to the card's edges, so the card clips it.
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 112),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Hero(
                  tag: 'service-photo-${item.id}',
                  child: SizedBox(
                    width: 112,
                    child: ServicePhoto.of(
                      item,
                      icon: ServiceLabels.iconFor(item),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(
                            context,
                          ).cardName(fontSize: 20).copyWith(height: 1.15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 12.5),
                        ),
                        if (showDestination)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.place_outlined,
                                  size: 13,
                                  color: AppTheme.secondaryTextColor,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    item.destination.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyles(
                                      context,
                                    ).description().copyWith(fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (item.rating != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: RatingLine(item.rating!, size: 12.5),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          ServiceLabels.price(item),
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        if (action != null) ...[
                          const SizedBox(height: 4),
                          action!,
                        ],
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6, right: 2),
                    child: SaveButton(item: item),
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

/// Tall photo card for horizontal carousels.
class ServiceTileCard extends StatelessWidget {
  const ServiceTileCard({
    super.key,
    required this.item,
    this.width = 210,
    this.height = 270,
  });

  final ServiceItem item;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final duration = ServiceLabels.duration(item);
    // Sinks a little under the finger, then opens.
    return PressableScale(
      child: Semantics(
        button: true,
        label:
            '${item.name}, ${item.destination.name}, ${ServiceLabels.price(item)}',
        child: SizedBox(
          width: width,
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(LuxRadius.card + 6),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ServicePhoto.of(item, icon: ServiceLabels.iconFor(item)),
                // Dark at the foot for the words, a little at the top for the chips.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0, 0.3, 0.55, 1],
                      colors: [
                        Color(0x4D000000),
                        Color(0x00000000),
                        Color(0x00000000),
                        Color(0xE0000000),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(context)
                              .cardName(fontSize: 21)
                              .copyWith(height: 1.12, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.destination.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            color: Color(0xD9FFFFFF),
                          ),
                        ),
                        Text(
                          ServiceLabels.price(item),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (duration.isNotEmpty)
                  Positioned(
                    left: 10,
                    top: 10,
                    child: ExcludeSemantics(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          duration,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: LuxColors.charcoal,
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(onTap: () => ServiceDetailScreen.open(item)),
                  ),
                ),
                // The heart sits above the tap target so it can be tapped on its own.
                Positioned(
                  top: 6,
                  right: 6,
                  child: SaveButton(item: item, onPhoto: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A stay package as a full-width card for vertical lists: a big photo with
/// the length of stay and board on it, the name and what it is, and what it
/// costs with a clear way in.
class PackageCard extends StatelessWidget {
  const PackageCard({super.key, required this.item});

  final ServiceItem item;

  @override
  Widget build(BuildContext context) {
    final nights = item.packageNights;
    final fullBoard = item.board == BoardBasis.fullBoard;
    final free = item.price <= 0;
    final description = item.description.trim();
    final radius = BorderRadius.circular(LuxRadius.card + 6);

    Widget pill(String text, {bool gold = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: gold ? LuxColors.gold : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        gold ? text.toUpperCase() : text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: gold ? 10.5 : 11.5,
          letterSpacing: gold ? 0.9 : 0,
          fontWeight: FontWeight.w600,
          color: gold ? LuxColors.green : LuxColors.charcoal,
        ),
      ),
    );

    // Sinks a little under the finger, then opens.
    return PressableScale(
      child: Semantics(
        button: true,
        label:
            '${item.name}, ${item.destination.name}, ${nights == null ? '' : '${Loc.alized.n_nights(nights)}, '}${ServiceLabels.price(item)}',
        child: Material(
          color: AppTheme.backgroundColor,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: AppTheme.cardBorderColor),
          ),
          child: InkWell(
            onTap: () => ServiceDetailScreen.open(item),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ServicePhoto.of(
                          item,
                          icon: ServiceLabels.iconFor(item),
                          label: false,
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0, 0.35, 0.6, 1],
                              colors: [
                                Color(0x40000000),
                                Color(0x00000000),
                                Color(0x00000000),
                                Color(0xB3000000),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          top: 12,
                          right: 56,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (nights != null && nights > 0)
                                pill(Loc.alized.n_nights(nights)),
                              if (fullBoard)
                                pill(Loc.alized.nu_full_board, gold: true),
                            ],
                          ),
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: SaveButton(item: item, onPhoto: true),
                        ),
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 12,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.place_outlined,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${item.destination.name}, ${item.destination.country}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(
                            context,
                          ).cardName(fontSize: 22).copyWith(height: 1.15),
                        ),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles(context).description().copyWith(
                              fontSize: 13.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Divider(height: 1, color: AppTheme.dividerColor),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!free)
                                    Text(
                                      Loc.alized.pkg_from.toUpperCase(),
                                      style: TextStyles(context)
                                          .description()
                                          .copyWith(
                                            fontSize: 10.5,
                                            letterSpacing: 1.3,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  Text.rich(
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: free
                                              ? Loc.alized.no_charge
                                              : ServiceLabels.money(item.price),
                                          style: TextStyles(context)
                                              .regular()
                                              .copyWith(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.primaryColor,
                                              ),
                                        ),
                                        if (!free)
                                          TextSpan(
                                            text:
                                                ' ${ServiceLabels.unit(item.priceUnit)}',
                                            style: TextStyles(context)
                                                .description()
                                                .copyWith(fontSize: 12.5),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.arrow_forward,
                                size: 20,
                                color: Theme.of(context).colorScheme.onPrimary,
                              ),
                            ),
                          ],
                        ),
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
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.padding,
  });

  final String title;
  final String? subtitle;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyles(context).heading(fontSize: 26)),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: TextStyles(context).description().copyWith(fontSize: 13.5),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small uppercase label, as luxsav.com uses above headings.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyles(context).description().copyWith(
      fontSize: 11.5,
      letterSpacing: 1.6,
      fontWeight: FontWeight.w600,
      color: color,
    ),
  );
}

/// Round back button that stays legible over a hero photo.
class PhotoBackButton extends StatelessWidget {
  const PhotoBackButton({super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: () => Navigator.of(context).maybePop(),
      child: const SizedBox(
        width: 40,
        height: 40,
        child: Icon(Icons.arrow_back, color: LuxColors.charcoal, size: 20),
      ),
    ),
  );
}

/// Empty state with an icon, a message and an optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
    child: Column(
      children: [
        Icon(icon, size: 40, color: AppTheme.accentTextColor),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyles(context).heading(fontSize: 24),
        ),
        if (message != null) ...[
          const SizedBox(height: 6),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: TextStyles(context).description().copyWith(fontSize: 14),
          ),
        ],
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    ),
  );
}

/// Transport, grouped the way a traveller chooses it: simple transfers, a car
/// with a driver, a car to drive yourself, then the rest (passes, own vehicle).
/// Returns the headings and rows as one flat list, ready for a list view.
List<Widget> transportSections(
  BuildContext context,
  List<ServiceItem> items, {
  bool showDestination = true,
}) {
  String label(TransportMode m) => switch (m) {
    TransportMode.transfer => Loc.alized.transport_group_transfers,
    TransportMode.withDriver => Loc.alized.transport_group_driver,
    TransportMode.selfDrive => Loc.alized.transport_group_self,
    TransportMode.pass => Loc.alized.transport_group_other,
  };
  IconData icon(TransportMode m) => switch (m) {
    TransportMode.transfer => Icons.airport_shuttle_outlined,
    TransportMode.withDriver => Icons.badge_outlined,
    TransportMode.selfDrive => Icons.directions_car_outlined,
    TransportMode.pass => Icons.confirmation_number_outlined,
  };
  final out = <Widget>[];
  // Each way of getting about, then the airport and border transfers.
  final groups = <(String, IconData, List<ServiceItem>)>[
    for (final mode in TransportMode.values)
      (
        label(mode),
        icon(mode),
        [
          for (final s in items)
            if (s.transportMode == mode) s,
        ],
      ),
    (
      Loc.alized.transport_group_routes,
      Icons.flight_land_outlined,
      [
        for (final s in items)
          if (s.subtype == 'route_transfers') s,
      ],
    ),
  ];
  for (final (title, groupIcon, group) in groups) {
    if (group.isEmpty) continue;
    out.add(
      Padding(
        padding: EdgeInsets.only(top: out.isEmpty ? 0 : 22, bottom: 10),
        child: Row(
          children: [
            Icon(groupIcon, size: 20, color: AppTheme.accentTextColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyles(context).heading(fontSize: 22),
              ),
            ),
            Text(
              '${group.length}',
              style: TextStyles(context).description().copyWith(fontSize: 13),
            ),
          ],
        ),
      ),
    );
    for (final s in group) {
      out
        ..add(ServiceRowCard(item: s, showDestination: showDestination))
        ..add(const SizedBox(height: 10));
    }
  }
  return out;
}

/// "★ 4.8 · 23 reviews": shown only for a listing with real reviews.
class RatingLine extends StatelessWidget {
  const RatingLine(this.rating, {super.key, this.size = 13.5});

  final ServiceRating rating;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: Loc.alized.rating_semantics(
      rating.score.toStringAsFixed(1),
      rating.count,
    ),
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: size + 3, color: LuxColors.gold),
        const SizedBox(width: 3),
        Text(
          rating.score.toStringAsFixed(1),
          style: TextStyles(context).bold().copyWith(fontSize: size),
        ),
        Text(
          ' · ${Loc.alized.n_reviews(rating.count)}',
          style: TextStyles(context).description().copyWith(fontSize: size),
        ),
      ],
    ),
  );
}
