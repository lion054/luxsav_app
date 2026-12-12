import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';
import 'package:luxsav_companion/widgets/tap_effect.dart';

/// A listing as a large photo card, the way the browse pages show activities,
/// stays, packages and transport: the photo first and big, what it is and how
/// long on glass chips over it, then the name, where, and the price.
class ListingCard extends StatelessWidget {
  const ListingCard({
    super.key,
    required this.item,
    this.showDestination = true,
  });

  final ServiceItem item;
  final bool showDestination;

  /// The chips over the photo: what kind of thing it is and how long it lasts,
  /// nights and board for a package or a stay.
  List<String> get _chips {
    final out = <String>[];
    final nights = item.packageNights;
    if (item.category == ServiceCategory.package &&
        nights != null &&
        nights > 0) {
      out.add(Loc.alized.n_nights(nights));
    } else {
      final d = ServiceLabels.duration(item);
      if (d.isNotEmpty && item.category == ServiceCategory.activity) out.add(d);
    }
    final kind = ServiceLabels.kind(item);
    if (kind.isNotEmpty && item.category != ServiceCategory.package) {
      out.insert(0, kind);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final free = item.price <= 0;
    final fullBoard = item.board == BoardBasis.fullBoard;
    final radius = BorderRadius.circular(22);
    final where = '${item.destination.name}, ${item.destination.country}';

    return PressableScale(
      child: Semantics(
        button: true,
        label:
            '${item.name}, ${item.destination.name}, ${ServiceLabels.price(item)}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => ServiceDetailScreen.open(item),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ClipRRect(
                    borderRadius: radius,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: 'service-photo-${item.id}',
                          child: ServicePhoto.of(
                            item,
                            icon: ServiceLabels.iconFor(item),
                            label: false,
                          ),
                        ),
                        // A little shade at the top for the chips and the heart.
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0, 0.32],
                              colors: [Color(0x47000000), Color(0x00000000)],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          top: 12,
                          right: 60,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final c in _chips) _GlassChip(c),
                              if (fullBoard)
                                _GlassChip(
                                  Loc.alized.nu_full_board,
                                  gold: true,
                                ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: SaveButton(item: item, onPhoto: true),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(
                            context,
                          ).cardName(fontSize: 21).copyWith(height: 1.15),
                        ),
                      ),
                      if (item.rating != null) ...[
                        const SizedBox(width: 10),
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: RatingLine(item.rating!, size: 13),
                        ),
                      ],
                    ],
                  ),
                ),
                if (showDestination)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.place_outlined,
                          size: 14,
                          color: AppTheme.secondaryTextColor,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            where,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles(
                              context,
                            ).description().copyWith(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Who runs it, as luxsav.com's cards say (never for restaurants).
                if (item.offeredBy case final by?
                    when item.subtype != 'restaurant')
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 3, 4, 0),
                    child: Text(
                      Loc.alized.rest_offered_by(by),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(context).description().copyWith(
                        fontSize: 12.5,
                        color: LuxColors.green,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                  child: Text.rich(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    TextSpan(
                      children: [
                        if (!free && item.category == ServiceCategory.package)
                          TextSpan(
                            text: '${Loc.alized.pkg_from} ',
                            style: TextStyles(
                              context,
                            ).description().copyWith(fontSize: 13),
                          ),
                        TextSpan(
                          text: item.subtype == 'restaurant' || free
                              ? ServiceLabels.price(item)
                              : ServiceLabels.money(item.price),
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        if (!free && item.subtype != 'restaurant')
                          TextSpan(
                            text: ' ${ServiceLabels.unit(item.priceUnit)}',
                            style: TextStyles(
                              context,
                            ).description().copyWith(fontSize: 13),
                          ),
                      ],
                    ),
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

/// A frosted label on a photo.
class _GlassChip extends StatelessWidget {
  const _GlassChip(this.text, {this.gold = false});

  final String text;
  final bool gold;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: gold ? LuxColors.gold : Colors.white.withValues(alpha: 0.93),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      gold ? text.toUpperCase() : text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: gold ? 10.5 : 11.5,
        letterSpacing: gold ? 0.9 : 0,
        fontWeight: FontWeight.w600,
        color: gold ? LuxColors.green : LuxColors.charcoal,
      ),
    ),
  );
}
