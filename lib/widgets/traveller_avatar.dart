import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/models/traveller.dart';

/// A round badge for one traveller: their initial, or their place in the
/// party when they haven't been named. Each position gets its own brand tone
/// so a stack of them stays readable.
class TravellerAvatar extends StatelessWidget {
  const TravellerAvatar({
    super.key,
    required this.traveller,
    required this.index,
    this.size = 34,
    this.ring,
  });

  final Traveller traveller;

  /// Position in the party, starting at 0; picks the tone.
  final int index;
  final double size;

  /// A ring in the surface colour, so overlapping avatars read as separate.
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final tones = context.brand.avatarTones;
    final (background, foreground) = tones[index % tones.length];
    final label = traveller.initial.isEmpty
        ? '${index + 1}'
        : traveller.initial;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: ring == null ? null : Border.all(color: ring!, width: 2),
      ),
      child: Text(
        label,
        style: TextStyles(context).regular().copyWith(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

/// Avatars overlapping in a row, with "+N" when there are more than [max].
class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.travellers,
    required this.party,
    this.size = 28,
    this.max = 5,
    this.ring,
  });

  final List<Traveller> travellers;

  /// The whole party, so a person keeps the same tone wherever they appear.
  final Party party;
  final double size;
  final int max;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final shown = travellers.take(max).toList();
    final extra = travellers.length - shown.length;
    final step = size * 0.7;
    return SizedBox(
      height: size,
      width: step * (shown.length + (extra > 0 ? 1 : 0)) + size * 0.3,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * step,
              child: TravellerAvatar(
                traveller: shown[i],
                index: party.travellers.indexOf(shown[i]).clamp(0, 99),
                size: size,
                ring: ring,
              ),
            ),
          if (extra > 0)
            Positioned(
              left: shown.length * step,
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LuxColors.tint,
                  shape: BoxShape.circle,
                  border: ring == null
                      ? null
                      : Border.all(color: ring!, width: 2),
                ),
                child: Text(
                  '+$extra',
                  style: TextStyles(context).regular().copyWith(
                    fontSize: size * 0.36,
                    fontWeight: FontWeight.w600,
                    color: LuxColors.charcoal,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
