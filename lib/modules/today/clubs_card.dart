import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/modules/today/club_sheet.dart';
import 'package:luxsav_companion/modules/today/clubs.dart';

/// A club in the "Clubs near you" carousel: a green panel with the kind of
/// club and how far it is, then its name, who may visit, and the one thing to
/// do next (a day pass where one is sold, else how to join). The whole card
/// opens the club's sheet, where the details and the way in are.
class ClubsCard extends StatelessWidget {
  const ClubsCard({super.key, required this.club, required this.at});

  /// The card's height before large text grows it.
  static const double height = 214;

  final Club club;
  final GeoPoint? at;

  /// The icon that says what kind of club this is.
  static IconData iconFor(Club club) {
    final t = club.type.toLowerCase();
    if (t.contains('golf')) return Icons.sports_golf;
    if (t.contains('tennis')) return Icons.sports_tennis;
    if (t.contains('boat') || t.contains('yacht') || t.contains('sail')) {
      return Icons.sailing;
    }
    if (t.contains('night')) return Icons.nightlife_outlined;
    return Icons.groups_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final distance = club.distanceKm(at);
    final price = club.dayPassPrice;
    return SizedBox(
      width: 236,
      child: Semantics(
        button: true,
        label: '${club.name}, ${club.type}',
        child: Material(
          color: b.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LuxRadius.card + 4),
            side: BorderSide(color: b.hairline),
          ),
          child: InkWell(
            onTap: () => ClubSheet.show(context, club),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 78,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [LuxColors.green, LuxColors.greenHover],
                    ),
                  ),
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned(
                        right: -8,
                        bottom: -14,
                        child: Icon(
                          iconFor(club),
                          size: 96,
                          color: LuxColors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      Positioned(
                        left: 14,
                        top: 12,
                        right: 14,
                        child: Row(
                          children: [
                            Icon(
                              iconFor(club),
                              size: 18,
                              color: LuxColors.gold,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                club.type.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyles(context)
                                    .description()
                                    .copyWith(
                                      color: LuxColors.gold,
                                      fontSize: 11,
                                      letterSpacing: 1.4,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (distance != null)
                        Positioned(
                          left: 14,
                          bottom: 10,
                          child: Text(
                            '${distance.toStringAsFixed(1)} km',
                            style: TextStyles(context).regular().copyWith(
                              color: LuxColors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          club.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(context)
                              .cardName(fontSize: 18)
                              .copyWith(height: 1.15, color: b.text),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          club.visitorPolicy,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(context).description().copyWith(
                            fontSize: 12.5,
                            color: b.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                price != null
                                    ? '${Loc.alized.club_day_pass} · '
                                          'US\$${price.toStringAsFixed(0)}'
                                    : Loc.alized.club_how_to_join,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyles(context).regular().copyWith(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: b.accentText,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward,
                              size: 18,
                              color: b.accentText,
                            ),
                          ],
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
