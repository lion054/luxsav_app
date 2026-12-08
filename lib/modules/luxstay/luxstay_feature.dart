import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_sample.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';
import 'package:luxsav_companion/modules/luxstay/luxstays_screen.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';

/// LuxStays on Home and Discover: a deep-green band with the brand's gold,
/// a line about full board, a row of lodges, and "View all".
class LuxStaysFeature extends StatelessWidget {
  const LuxStaysFeature({super.key, this.bleed = 24});

  /// How far the band reaches past the parent's side padding.
  final double bleed;

  /// Every lodge, in this run's random order like the rows around it.
  static List<LuxStay> get stays => Catalogue.shuffled(LuxStaySample.all, 21);

  @override
  Widget build(BuildContext context) {
    final list = stays;
    if (list.isEmpty) return const SizedBox.shrink();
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
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: LuxStayHeading(
                        eyebrow: 'LuxStays · Full board',
                        title: 'Everything included, in one price',
                        subtitle:
                            'Lodges and retreats where your suite, every '
                            'meal and drink, and the best of each place '
                            'are already taken care of.',
                        onDark: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ViewAllLink(onTap: LuxStaysScreen.open),
                  ],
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
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _ViewAllButton(
                  count: list.length,
                  onTap: LuxStaysScreen.open,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "View all", beside the heading, the way every Home section has it.
class _ViewAllLink extends StatelessWidget {
  const _ViewAllLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(LuxRadius.small),
    onTap: onTap,
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Text(
        'View all',
        style: TextStyle(
          color: LuxColors.gold,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
      ),
    ),
  );
}

/// The band's call to action: every lodge, on its own page.
class _ViewAllButton extends StatelessWidget {
  const _ViewAllButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'View all $count LuxStays',
    child: ExcludeSemantics(
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LuxRadius.control),
          side: const BorderSide(color: LuxColors.gold),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.control),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: const SizedBox(
            height: 48,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'VIEW ALL LUXSTAYS',
                      style: TextStyle(
                        color: LuxColors.gold,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 2.1,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(width: 10),
                    Icon(Icons.arrow_forward, color: LuxColors.gold, size: 17),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
