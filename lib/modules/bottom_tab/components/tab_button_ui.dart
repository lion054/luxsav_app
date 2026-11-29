import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';

class TabButtonUI extends StatelessWidget {
  final IconData icon;
  final Function()? onTap;
  final bool isSelected;
  final String text;

  const TabButtonUI({
    super.key,
    this.onTap,
    required this.icon,
    required this.isSelected,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? AppTheme.primaryColor
        : AppTheme.secondaryTextColor;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          highlightColor: Colors.transparent,
          splashColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap?.call();
          },
          child: Column(
            children: <Widget>[
              const SizedBox(height: 4),
              SizedBox(
                width: 40,
                height: 32,
                child: Icon(icon, size: 26, color: color),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 0),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    style: TextStyles(context).description().copyWith(
                      fontSize: 11.5,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: color,
                    ),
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
