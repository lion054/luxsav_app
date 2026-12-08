import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_sample.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';

/// LuxStays on Home and Discover: a deep-green band with the brand's gold,
/// a line about full board, and a large card for each lodge.
class LuxStaysFeature extends StatelessWidget {
  const LuxStaysFeature({super.key, this.bleed = 24});

  /// How far the band reaches past the parent's side padding.
  final double bleed;

  static List<LuxStay> get stays => LuxStaySample.all;

  @override
  Widget build(BuildContext context) {
    final list = stays;
    if (list.isEmpty) return const SizedBox.shrink();
    return Bleed(
      amount: bleed,
      child: LayoutBuilder(
        builder: (context, box) => Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 36),
          padding: const EdgeInsets.fromLTRB(0, 30, 0, 30),
          color: luxDeep,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: LuxStayHeading(
                  eyebrow: 'LuxStays · Fully inclusive',
                  title: 'One price, nothing left to arrange',
                  subtitle:
                      'Lodges where every meal, the cellar, the game drives '
                      'and the river are part of your stay.',
                  onDark: true,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 360,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) => _LuxStayCard(
                    stay: list[i],
                    width: list.length == 1 ? box.maxWidth - 48 : 300,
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

class _LuxStayCard extends StatelessWidget {
  const _LuxStayCard({required this.stay, required this.width});

  final LuxStay stay;
  final double width;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => LuxStayScreen.open(stay),
    child: SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(stay.photos.first, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x55000000), Colors.transparent, luxDeep],
                  stops: [0, 0.35, 1],
                ),
              ),
            ),
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  const GoldTag('Full board'),
                  const Spacer(),
                  if (stay.sample) const GoldTag('Preview', filled: true),
                ],
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${stay.place}, ${stay.country}'.toUpperCase(),
                    style: const TextStyle(
                      color: LuxColors.gold,
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    stay.name,
                    style: TextStyles(context)
                        .heading(fontSize: 32)
                        .copyWith(color: Colors.white, height: 1.05),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    stay.tagline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'From ${usd(stay.fromPrice)}',
                                style: TextStyles(context)
                                    .heading(fontSize: 22)
                                    .copyWith(color: Colors.white),
                              ),
                              const TextSpan(
                                text: '  per person, all-inclusive',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: LuxColors.gold,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward,
                          color: luxDeep,
                          size: 20,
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
  );
}
