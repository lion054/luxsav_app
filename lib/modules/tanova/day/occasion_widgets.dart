import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/tanova/day/day_text.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// What an occasion is called, said, and drawn as. A null occasion is
/// "Anything": no occasion, just a good day.
class OccasionText {
  OccasionText._();

  static String name(DayTheme? t) =>
      t == null ? Loc.alized.dp_th_any : DayText.occasion(t);

  static String sub(DayTheme? t) =>
      t == null ? Loc.alized.dp_th_any_sub : DayText.occasionSub(t);

  static IconData icon(DayTheme? t) =>
      t == null ? PhosphorIconsLight.sparkle : DayText.occasionIcon(t);
}

/// The occasions, "Anything" first, as cards: an icon, a name, and a line on
/// what it means. Two to a row.
class OccasionGrid extends StatelessWidget {
  const OccasionGrid({super.key, required this.selected, required this.onPick});

  final DayTheme? selected;

  /// Called with the occasion, or null for "Anything".
  final ValueChanged<DayTheme?> onPick;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 10.0;
      final width = (box.maxWidth - gap) / 2;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final t in <DayTheme?>[null, ...DayTheme.values])
            SizedBox(
              width: width,
              child: OccasionCard(
                theme: t,
                selected: selected == t,
                onTap: () => onPick(t),
              ),
            ),
        ],
      );
    },
  );
}

class OccasionCard extends StatelessWidget {
  const OccasionCard({
    super.key,
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final DayTheme? theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final fg = selected ? b.onPrimary : b.text;
    final sub = selected ? b.onPrimary.withValues(alpha: 0.8) : b.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: '${OccasionText.name(theme)}. ${OccasionText.sub(theme)}',
      child: ExcludeSemantics(
        child: Material(
          color: selected ? b.primary : b.surface,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          child: InkWell(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 108),
              padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(LuxRadius.card),
                border: Border.all(color: selected ? b.primary : b.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    OccasionText.icon(theme),
                    size: 24,
                    color: selected ? b.onPrimary : b.accentText,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    OccasionText.name(theme),
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    OccasionText.sub(theme),
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 12.5, color: sub),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The occasions as compact chips that wrap, for forms that are already long.
class OccasionChips extends StatelessWidget {
  const OccasionChips({
    super.key,
    required this.selected,
    required this.onPick,
  });

  final DayTheme? selected;
  final ValueChanged<DayTheme?> onPick;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    Widget chip(DayTheme? t) {
      final on = selected == t;
      return Semantics(
        button: true,
        selected: on,
        label: OccasionText.name(t),
        child: ExcludeSemantics(
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => onPick(t),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: on ? b.primary : b.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: on ? b.primary : b.hairline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    OccasionText.icon(t),
                    size: 17,
                    color: on ? b.onPrimary : b.accentText,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    OccasionText.name(t),
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 14,
                      color: on ? b.onPrimary : b.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final t in <DayTheme?>[null, ...DayTheme.values]) chip(t),
      ],
    );
  }
}
