import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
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

/// A place to eat, as a card: a coloured header with what it serves, the name,
/// a line on what it is and costs, and whether it is open. Used on Today and in
/// day-trip results, for LuxSav's own restaurants and for nearby places alike.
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
  });

  final String name;
  final IconData icon;
  final VoidCallback onTap;

  /// A small label on the header, such as "LuxSav pick".
  final String? kicker;

  /// What it serves and costs, or how far it is.
  final String? detail;

  /// "Open until 9:00 PM".
  final String? status;

  /// Whether the doors are open now: colours the status. Null when unknown.
  final bool? open;

  /// Null lets the card fill whatever space it is given (a grid cell).
  final double? width;

  /// The card's own colour. Defaults to the page surface.
  final Color? color;

  static const headerHeight = 92.0;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final base = b.isTanova ? b.ink : LuxColors.green;
    final second = b.isTanova ? const Color(0xFF2E2E2E) : LuxColors.greenHover;
    final glyph = b.isTanova ? Colors.white : LuxColors.gold;
    final statusColor = open == true ? b.primary : b.textSecondary;
    return Semantics(
      button: true,
      label: [name, ?detail, ?status].join('. '),
      child: SizedBox(
        width: width,
        child: Material(
          color: color ?? b.surface,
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
                  SizedBox(
                    height: headerHeight,
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [base, second],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: -18,
                          bottom: -26,
                          child: Icon(
                            icon,
                            size: 104,
                            color: Colors.white.withValues(alpha: 0.09),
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
                                color: b.isTanova
                                    ? Colors.white
                                    : LuxColors.gold,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                kicker!.toUpperCase(),
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 9.5,
                                  letterSpacing: 0.9,
                                  fontWeight: FontWeight.w700,
                                  color: b.isTanova
                                      ? Colors.black
                                      : LuxColors.green,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          left: 10,
                          bottom: 10,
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
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles(context).regular().copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.22,
                              color: b.text,
                            ),
                          ),
                          if (detail != null && detail!.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              detail!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyles(context).description().copyWith(
                                fontSize: 12.5,
                                height: 1.3,
                              ),
                            ),
                          ],
                          const Spacer(),
                          if (status != null)
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: open == true
                                        ? (b.isTanova
                                              ? b.ink
                                              : LuxColors.greenHover)
                                        : b.textSecondary.withValues(
                                            alpha: 0.5,
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    status!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyles(context)
                                        .regular()
                                        .copyWith(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: statusColor,
                                        ),
                                  ),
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
      ),
    );
  }
}
