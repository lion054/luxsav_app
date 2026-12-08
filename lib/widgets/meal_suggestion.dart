import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/dining_card.dart';

/// A restaurant in a plan, drawn as what it is: a suggestion for a meal, not
/// one of the day's booked activities. A pale tinted card with a gold outline,
/// a round plate badge, and "SUGGESTION · LUNCH" above the name.
class MealSuggestion extends StatelessWidget {
  const MealSuggestion({
    super.key,
    required this.service,
    required this.startMinutes,
    this.compact = false,
  });

  final ServiceItem service;
  final int startMinutes;

  /// Smaller, for the day options list.
  final bool compact;

  static bool isMeal(ServiceItem s) => s.subtype == 'restaurant';

  static String mealName(int minutes) => minutes < 11 * 60
      ? Loc.alized.meal_breakfast
      : minutes < 16 * 60
      ? Loc.alized.meal_lunch
      : Loc.alized.meal_dinner;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final r = Catalogue.restaurantOf(service);
    final photo = r == null
        ? null
        : (r.photos.firstOrNull ?? r.logo ?? r.cuisinePhoto.url(width: 200));
    final size = compact ? 40.0 : 46.0;
    final line = [?r?.cuisine, Loc.alized.meal_suggestion_note].join(' · ');
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: b.isTanova ? b.fill : LuxColors.tint,
        borderRadius: BorderRadius.circular(LuxRadius.card),
        border: Border.all(
          color: b.isTanova
              ? b.hairline
              : LuxColors.gold.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: b.isTanova ? b.ink : LuxColors.green,
            ),
            clipBehavior: Clip.antiAlias,
            child: photo != null
                ? AdaptiveImage(
                    photo,
                    errorBuilder: (_) => _glyph(context, r?.cuisine),
                  )
                : _glyph(context, r?.cuisine),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Loc.alized.meal_suggestion} · ${mealName(startMinutes)}'
                      .toUpperCase(),
                  style: TextStyles(context).description().copyWith(
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                    color: b.accentText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  service.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: compact ? 14 : 15,
                    fontWeight: FontWeight.w600,
                    fontStyle: FontStyle.italic,
                    color: b.text,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  line,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 20, color: b.textSecondary),
        ],
      ),
    );
  }

  Widget _glyph(BuildContext context, String? cuisine) => Center(
    child: Icon(
      DiningIcons.forCuisine(cuisine),
      size: compact ? 19 : 21,
      color: context.brand.isTanova ? Colors.white : LuxColors.gold,
    ),
  );
}
