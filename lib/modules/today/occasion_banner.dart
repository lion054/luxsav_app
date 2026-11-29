import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/modules/discover/country_screen.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// A public holiday or festival at the destination Near You is showing,
/// within three weeks. Silent whenever there isn't one — most days, on most
/// trips. Reads off the same destination Near You already loaded; no
/// separate fetch.
class OccasionBanner extends StatelessWidget {
  const OccasionBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<NearYouController>()) return const SizedBox.shrink();
    return GetBuilder<NearYouController>(
      builder: (c) {
        final destination = c.destination;
        if (destination == null) return const SizedBox.shrink();
        final country = Catalogue.countryOf(destination.country);
        final next = country?.nextOccasion(c.now);
        if (country == null || next == null) return const SizedBox.shrink();
        final (occasion, date) = next;
        final today = DateTime(c.now.year, c.now.month, c.now.day);
        final days = date.difference(today).inDays;
        final b = context.brand;
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: InkWell(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            onTap: () => Get.to(() => CountryScreen(country: country)),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: b.fill,
                borderRadius: BorderRadius.circular(LuxRadius.card),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsLight.confetti,
                    size: 20,
                    color: b.accentText,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      days <= 0
                          ? Loc.alized.occasion_banner_today(
                              occasion.name,
                              country.name,
                            )
                          : Loc.alized.occasion_banner_soon(
                              occasion.name,
                              days,
                              country.name,
                            ),
                      style: TextStyles(
                        context,
                      ).regular().copyWith(fontSize: 14, height: 1.3),
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: b.textSecondary),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
