import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';

/// The app's small button: a pill with an optional icon. Outlined for an
/// option ("Add to trip", "Change stay"), filled for the one thing to do. The
/// big full-width button stays [CommonButton]. Pass a null [onTap] for the look
/// alone, to sit inside something else that is tappable (a menu, say).
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.filled = false,
    this.dense = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool filled;

  /// 34 px tall, for inside cards; otherwise 44.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final fg = filled ? b.onPrimary : b.primary;
    final pill = Container(
      height: dense ? 34 : 44,
      padding: EdgeInsets.symmetric(horizontal: dense ? 14 : 20),
      decoration: BoxDecoration(
        color: filled ? b.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        border: filled ? null : Border.all(color: b.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 16 : 18, color: fg),
            const SizedBox(width: 6),
          ],
          // A long label shrinks to fit rather than being cut off midway.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyles(context).regular().copyWith(
                  fontSize: dense ? 13.5 : 14.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () {
              HapticFeedback.selectionClick();
              onTap!();
            },
            child: pill,
          ),
        ),
      ),
    );
  }
}
