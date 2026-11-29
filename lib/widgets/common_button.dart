import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/tap_effect.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';

class CommonButton extends StatelessWidget {
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final String? buttonText;
  final Widget? buttonTextWidget;
  final Color? textColor, backgroundColor;
  final bool? isClickable;

  /// Secondary style: transparent with a green outline (`.tsoka-btn--outline`).
  final bool isOutlined;
  final double radius;

  /// 48 for one line of text; taller for two.
  final double height;
  const CommonButton({
    super.key,
    this.onTap,
    this.buttonText,
    this.buttonTextWidget,
    this.textColor,
    this.backgroundColor,
    this.padding,
    this.isClickable = true,
    this.radius = LuxRadius.control,
    this.isOutlined = false,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    // Tanova's buttons are sentence case with rounder corners; LuxSav's follow
    // luxsav.com: uppercase, tracked out, 6px.
    final tanova = context.brand.isTanova;
    final corner = tanova && radius == LuxRadius.control ? 14.0 : radius;
    return Padding(
      padding: padding ?? const EdgeInsets.only(),
      child: TapEffect(
        isClickable: isClickable!,
        onClick: onTap ?? () {},
        child: SizedBox(
          height: height,
          child: Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(corner),
              side: isOutlined
                  ? BorderSide(color: Theme.of(context).primaryColor)
                  : BorderSide.none,
            ),
            color: isOutlined
                ? Colors.transparent
                : backgroundColor ?? Theme.of(context).primaryColor,
            child: Center(child: buttonTextWidget ?? _label(context, tanova)),
          ),
        ),
      ),
    );
  }

  /// The label. On a tall (two-line) button it shrinks to fit rather than
  /// spilling out at large text sizes.
  Widget _label(BuildContext context, bool tanova) {
    final text = Text(
      textAlign: TextAlign.center,
      // luxsav.com buttons: uppercase, medium weight, 0.15em tracking.
      tanova ? (buttonText ?? '') : (buttonText ?? '').toUpperCase(),
      style: TextStyles(context).regular().copyWith(
        // Default follows the theme: white on green (light), charcoal on gold
        // (dark): white on gold fails contrast.
        color:
            textColor ??
            (isOutlined
                ? Theme.of(context).primaryColor
                : Theme.of(context).colorScheme.onPrimary),
        fontSize: tanova ? 15.5 : 14,
        fontWeight: tanova ? FontWeight.w600 : FontWeight.w500,
        letterSpacing: tanova ? 0 : 2.1,
      ),
    );
    return height > 56
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: FittedBox(fit: BoxFit.scaleDown, child: text),
          )
        : text;
  }
}
