import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstays_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';

/// LuxStays on Home and Discover: a deep-green band with the brand's gold,
/// a line about full board, and a row of lodges.
class LuxStaysFeature extends StatelessWidget {
  const LuxStaysFeature({super.key, this.bleed = 24, this.visit = 0});

  /// The page visit's salt: each visit to Home or Discover brings up a new
  /// five, which hold still while the page is open.
  final int visit;

  /// How far the band reaches past the parent's side padding.
  final double bleed;

  /// Every lodge LuxSav sells, from the portal, in this run's order. Tests
  /// and screenshots can put design samples here instead.
  static List<LuxStay> get stays => testStays ?? Catalogue.luxStays;

  /// Replaced in tests and the screenshot harness.
  static List<LuxStay>? testStays;

  /// How many lodges the band shows; "View all" opens every one.
  static const shown = 5;

  /// A random [shown] of the lodges for this visit. Tests keep the order
  /// they set.
  static List<LuxStay> pick(List<LuxStay> all, [int visit = 0]) {
    if (testStays != null || all.length <= shown) {
      return all.take(shown).toList();
    }
    return Catalogue.shuffled(all, 23 + visit).take(shown).toList();
  }

  @override
  Widget build(BuildContext context) {
    final all = stays;
    if (all.isEmpty) return const SizedBox.shrink();
    final list = pick(all, visit);
    final rule = BorderSide(
      color: LuxColors.gold.withValues(alpha: 0.4),
      width: 0.8,
    );
    return Bleed(
      amount: bleed,
      child: LayoutBuilder(
        builder: (context, box) => Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 36),
          padding: const EdgeInsets.symmetric(vertical: 30),
          decoration: BoxDecoration(
            color: luxDeep,
            border: Border(top: rule, bottom: rule),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: LuxStayHeading(
                  trailing: LuxViewAll(
                    count: all.length,
                    onTap: LuxStaysScreen.open,
                  ),
                  eyebrow: 'LuxStays · Full board',
                  title: 'Everything included, in one price',
                  subtitle:
                      'Lodges and retreats where your suite, every '
                      'meal and drink, and the best of each place '
                      'are already taken care of.',
                  onDark: true,
                ),
              ),
              const SizedBox(height: 20),
              LuxCarousel(
                height: LuxCarousel.scaled(context, 436, text: 190),
                bleed: 0,
                gap: 14,
                itemCount: list.length,
                itemBuilder: (context, i) => Padding(
                  padding: EdgeInsets.only(
                    left: i == 0 ? 24 : 0,
                    right: i == list.length - 1 ? 24 : 0,
                  ),
                  child: LuxStayCard(
                    stay: list[i],
                    onDark: true,
                    photoHeight: 172,
                    width: list.length == 1 ? box.maxWidth - 48 : 286,
                    onTap: () => LuxStayScreen.open(list[i]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
