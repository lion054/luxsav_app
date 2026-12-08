import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// The icon for somewhere to eat, from what it serves.
class DiningIcons {
  DiningIcons._();

  static IconData forCuisine(String? cuisine, {bool cafe = false}) {
    if (cafe) return PhosphorIconsLight.coffee;
    final c = (cuisine ?? '').toLowerCase();
    if (RegExp(
      r'japan|chin|asian|thai|korea|vietnam|malay|peranakan|noodle|indian',
    ).hasMatch(c)) {
      return PhosphorIconsLight.bowlFood;
    }
    if (c.contains('seafood') || c.contains('fish')) {
      return PhosphorIconsLight.fish;
    }
    if (c.contains('pizza') || c.contains('italian')) {
      return PhosphorIconsLight.pizza;
    }
    if (RegExp(r'steak|braai|barbecue|grill|african').hasMatch(c)) {
      return PhosphorIconsLight.cookingPot;
    }
    return PhosphorIconsLight.forkKnife;
  }
}

/// A place to eat, as a card: one photograph (or, when there is none, the
/// brand's colour with what it serves drawn large) with the name, a line on
/// what it is and costs, and whether it is open, set over its foot. Whatever
/// is known fills the card: a restaurant with only a name is the picture and
/// its name, with no empty half underneath. Used on Home and in day-trip
/// results, for LuxSav's own restaurants and for nearby places alike.
class DiningCard extends StatelessWidget {
  const DiningCard({
    super.key,
    required this.name,
    required this.icon,
    required this.onTap,
    this.kicker,
    this.detail,
    this.status,
    this.open,
    this.width = 196,
    this.color,
    this.image,
    this.logo,
  });

  /// The restaurant's logo, in the round badge instead of the icon.
  final String? logo;

  /// A photo for the card; the brand's colour with the cuisine's icon when
  /// there is none.
  final String? image;

  final String name;
  final IconData icon;
  final VoidCallback onTap;

  /// A small label at the top, such as "LuxSav pick".
  final String? kicker;

  /// What it serves and costs, or how far it is.
  final String? detail;

  /// "Open until 9:00 PM".
  final String? status;

  /// Whether the doors are open now: colours the status. Null when unknown.
  final bool? open;

  /// Null lets the card fill whatever space it is given (a grid cell).
  final double? width;

  /// Kept for callers that set it; the card is its photograph now, so there
  /// is no plain ground left to colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final base = b.isTanova ? b.ink : LuxColors.green;
    final second = b.isTanova ? const Color(0xFF2E2E2E) : LuxColors.greenHover;
    final glyph = b.isTanova ? Colors.white : LuxColors.gold;
    final hasDetail = detail != null && detail!.isNotEmpty;
    return Semantics(
      button: true,
      label: [name, if (hasDetail) detail!, ?status].join('. '),
      child: SizedBox(
        width: width,
        child: Material(
          color: base,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LuxRadius.card),
          ),
          child: InkWell(
            onTap: onTap,
            child: ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [base, second],
                      ),
                    ),
                  ),
                  if (image != null)
                    AdaptiveImage(
                      image!,
                      errorBuilder: (_) => const SizedBox.shrink(),
                    )
                  else
                    Positioned(
                      right: -22,
                      top: 18,
                      child: Icon(
                        icon,
                        size: 132,
                        color: Colors.white.withValues(alpha: 0.09),
                      ),
                    ),
                  // Dark at the foot, so the words read on any photograph.
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.3, 0.62, 1],
                          colors: [
                            Colors.transparent,
                            LuxColors.charcoal.withValues(alpha: 0.6),
                            LuxColors.charcoal.withValues(alpha: 0.92),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (kicker != null)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: b.isTanova ? Colors.white : LuxColors.gold,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          kicker!.toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.5,
                            letterSpacing: 0.9,
                            fontWeight: FontWeight.w700,
                            color: b.isTanova ? Colors.black : LuxColors.green,
                          ),
                        ),
                      ),
                    ),
                  if (logo != null)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 40,
                        height: 40,
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: ClipOval(
                          child: AdaptiveImage(
                            logo!,
                            fit: BoxFit.contain,
                            errorBuilder: (_) =>
                                Icon(icon, size: 20, color: base),
                          ),
                        ),
                      ),
                    )
                  else if (image == null)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                        child: Icon(icon, size: 21, color: glyph),
                      ),
                    ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                            color: Colors.white,
                          ),
                        ),
                        if (hasDetail) ...[
                          const SizedBox(height: 3),
                          Text(
                            detail!,
                            maxLines: status == null ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles(context).regular().copyWith(
                              fontSize: 12.5,
                              height: 1.3,
                              color: Colors.white.withValues(alpha: 0.86),
                            ),
                          ),
                        ],
                        if (status != null) ...[
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: open == true
                                      ? (b.isTanova
                                            ? Colors.white
                                            : const Color(0xFF8FD9B6))
                                      : Colors.white.withValues(alpha: 0.5),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  status!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyles(context).regular().copyWith(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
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
}
