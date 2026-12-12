import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';

/// One add-on or option of an experience (a boat, a meal, a longer flight),
/// with its picture and what it is, so the guest knows what they pick.
///
/// With [onTap] it is a choice ([selected] ticks it; a pick-one option shows
/// a round mark, a plain add-on a square one); without, it only shows it.
/// An add-on with no picture of its own shows the experience's [fallback].
class AddonTile extends StatelessWidget {
  const AddonTile({
    super.key,
    required this.addon,
    this.fallback,
    this.fallbackSizes,
    this.selected = false,
    this.people,
    this.partySize,
    this.onTap,
  });

  final ServiceAddon addon;
  final String? fallback;
  final ImageSizes? fallbackSizes;
  final bool selected;

  /// How many of the [partySize] take it, shown when not everyone does.
  final int? people;
  final int? partySize;
  final VoidCallback? onTap;

  static String priceLabel(ServiceAddon a) => a.price == 0
      ? 'Included'
      : '+${ServiceLabels.money(a.price)}${a.perPerson ? ' pp' : ''}';

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final img = addon.image ?? fallback;
    final sizes = addon.image != null ? addon.imageSizes : fallbackSizes;
    final on = selected;
    return Semantics(
      button: onTap != null,
      selected: on,
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.small + 4),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: on ? b.fill : b.surface,
            borderRadius: BorderRadius.circular(LuxRadius.small + 4),
            border: Border.all(color: on ? b.primary : b.hairline),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(LuxRadius.small),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: img == null || img.isEmpty
                      ? ColoredBox(
                          color: b.fill,
                          child: Icon(
                            Icons.add_circle_outline_rounded,
                            color: b.accentText,
                          ),
                        )
                      : AdaptiveImage(
                          img,
                          width: 64,
                          height: 64,
                          sizes: sizes,
                          errorBuilder: (_) => ColoredBox(color: b.fill),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      addon.name,
                      style: TextStyles(context).regular().copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: b.text,
                      ),
                    ),
                    if (addon.desc.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        addon.desc,
                        // The sheet behind a tap has it all.
                        maxLines: onTap == null ? null : 2,
                        overflow: onTap == null ? null : TextOverflow.ellipsis,
                        style: TextStyles(context).description().copyWith(
                          fontSize: 12.5,
                          height: 1.35,
                          color: b.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      people != null &&
                              partySize != null &&
                              people! < partySize!
                          ? '${priceLabel(addon)} · for $people of $partySize'
                          : priceLabel(addon),
                      style: TextStyles(context).regular().copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: b.primary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                Icon(
                  addon.chooseOne
                      ? (selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked)
                      : (selected
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded),
                  color: selected ? b.primary : b.hairline,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// How options are chosen, the same in the plan and when booking.
class AddonChoice {
  AddonChoice._();

  /// What is chosen before the guest touches anything: the free pick-one
  /// option, which is what the base price includes, or else the first option
  /// of a required set (park entry by residency).
  static Set<int> defaults(List<ServiceAddon> addons) {
    for (final a in addons) {
      if (a.chooseOne && a.price == 0) return {a.key};
    }
    for (final a in addons) {
      if (a.chooseOne && a.required) return {a.key};
    }
    return {};
  }

  /// A chosen option that can't be taken off, only swapped for another of
  /// its set: the free pick-one option, or one of a required set.
  static bool fixed(ServiceAddon a) =>
      a.chooseOne && (a.price == 0 || a.required);

  /// The options after tapping [a]: a pick-one option replaces the other
  /// pick-one options (breakfast, lunch or high tea); any other toggles.
  static Set<int> toggle(
    List<ServiceAddon> addons,
    Set<int> chosen,
    ServiceAddon a,
  ) {
    if (chosen.contains(a.key)) {
      // A free pick-one option is what the price includes, and a required
      // set always keeps one: it stays.
      if (fixed(a)) return chosen;
      return {...chosen}..remove(a.key);
    }
    if (!a.chooseOne) return {...chosen, a.key};
    final others = {
      for (final o in addons)
        if (o.chooseOne) o.key,
    };
    return {...chosen.difference(others), a.key};
  }

  /// What the chosen options add for [guests] people; a per-person option
  /// named in [qty] is for that many of them only.
  static double cost(
    List<ServiceAddon> addons,
    Set<int> chosen,
    int guests, {
    Map<int, int> qty = const {},
  }) {
    var sum = 0.0;
    for (final a in addons) {
      if (chosen.contains(a.key)) {
        sum += a.price * (a.perPerson ? takers(a, guests, qty) : 1);
      }
    }
    return sum;
  }

  /// How many of [guests] take the per-person option [a].
  static int takers(ServiceAddon a, int guests, Map<int, int> qty) {
    final all = guests < 1 ? 1 : guests;
    final n = qty[a.key];
    return n == null || n < 1 || n > all ? all : n;
  }

  /// [qty] without counts that are everyone (the default) or for options no
  /// longer chosen, as sent to the portal.
  static Map<int, int> qtyToSend(
    List<ServiceAddon> addons,
    Set<int> chosen,
    int guests,
    Map<int, int> qty,
  ) => {
    for (final a in addons)
      if (a.perPerson &&
          chosen.contains(a.key) &&
          takers(a, guests, qty) < (guests < 1 ? 1 : guests))
        a.key: takers(a, guests, qty),
  };
}
