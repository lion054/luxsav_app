import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/themes.dart';

/// The shape of what is loading, gently pulsing: the page looks ready at once
/// and fills in, instead of a spinner on an empty screen.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.count = 3, this.height = 112});

  final int count;
  final double height;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _bar(double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppTheme.isLightMode ? LuxColors.border : LuxColors.darkBorder,
      borderRadius: BorderRadius.circular(6),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: FadeTransition(
        opacity: Tween(begin: 0.45, end: 1.0).animate(_pulse),
        child: Column(
          children: [
            for (var i = 0; i < widget.count; i++)
              Container(
                height: widget.height,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.isLightMode
                      ? LuxColors.tint
                      : LuxColors.darkSurface,
                  borderRadius: BorderRadius.circular(LuxRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(90, 10),
                    const SizedBox(height: 12),
                    _bar(200, 16),
                    const Spacer(),
                    _bar(140, 12),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
