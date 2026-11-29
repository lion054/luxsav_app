import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';

/// A small, quiet action: a soft pill with an icon and a short label. For
/// secondary actions that sit inside a card, where a full-width button would
/// shout. Sentence case, one line, never wider than it needs to be.
class LuxTonalButton extends StatelessWidget {
  const LuxTonalButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    const shape = StadiumBorder();
    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: Material(
          color: b.fill,
          shape: shape.copyWith(side: BorderSide(color: b.hairline)),
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: b.primary),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: b.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of cards that slides sideways, with the next card peeking in so it
/// is obvious there is more. [bleed] lets the row run out to the edges of a
/// card that has its own padding.
class LuxCarousel extends StatelessWidget {
  const LuxCarousel({
    super.key,
    required this.height,
    required this.itemCount,
    required this.itemBuilder,
    this.gap = 12,
    this.bleed = 0,
  });

  final double height;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double gap;

  /// How far past the parent's padding the row reaches, on each side. The
  /// first card still lines up with the content above it.
  final double bleed;

  /// [base] grown for large text: only the [text] part of the card scales.
  static double scaled(BuildContext context, double base, {double text = 90}) {
    final s = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return base + text * (s - 1);
  }

  @override
  Widget build(BuildContext context) {
    Widget list() => ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: bleed),
      itemCount: itemCount,
      separatorBuilder: (_, _) => SizedBox(width: gap),
      itemBuilder: itemBuilder,
    );
    if (bleed <= 0) return SizedBox(height: height, child: list());
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (_, box) => OverflowBox(
          minWidth: box.maxWidth + bleed * 2,
          maxWidth: box.maxWidth + bleed * 2,
          minHeight: height,
          maxHeight: height,
          child: list(),
        ),
      ),
    );
  }
}
