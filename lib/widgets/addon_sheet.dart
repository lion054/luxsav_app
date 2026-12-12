import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/addon_tile.dart';

/// What the traveller decided in the [AddonSheet]: take the option (for how
/// many of the party) or leave it.
class AddonPick {
  const AddonPick({required this.take, required this.people});
  final bool take;
  final int people;
}

/// One option of an experience, read in full before it is added: its
/// picture, what it is, its price and, for a per-person option, how many of
/// the party take it (not everyone has to ride the horse).
class AddonSheet extends StatefulWidget {
  const AddonSheet._({
    required this.addon,
    required this.fallback,
    required this.fallbackSizes,
    required this.selected,
    required this.people,
    required this.partySize,
    required this.actionLabel,
  });

  final ServiceAddon addon;
  final String? fallback;
  final ImageSizes? fallbackSizes;
  final bool selected;
  final int people;
  final int partySize;
  final String? actionLabel;

  /// Null when closed without a choice. [actionLabel] replaces "Add" (the
  /// listing says "Book with this").
  static Future<AddonPick?> show(
    BuildContext context, {
    required ServiceAddon addon,
    String? fallback,
    ImageSizes? fallbackSizes,
    bool selected = false,
    int? people,
    required int partySize,
    String? actionLabel,
  }) {
    final size = partySize < 1 ? 1 : partySize;
    return showModalBottomSheet<AddonPick>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => AddonSheet._(
        addon: addon,
        fallback: fallback,
        fallbackSizes: fallbackSizes,
        selected: selected,
        people: (people ?? size).clamp(1, size),
        partySize: size,
        actionLabel: actionLabel,
      ),
    );
  }

  @override
  State<AddonSheet> createState() => _AddonSheetState();
}

class _AddonSheetState extends State<AddonSheet> {
  late int _people = widget.people;

  ServiceAddon get _a => widget.addon;
  bool get _counts => _a.perPerson && widget.partySize > 1;
  double get _total => _a.price * (_a.perPerson ? _people : 1);

  void _set(int n) {
    if (n < 1 || n > widget.partySize) return;
    HapticFeedback.selectionClick();
    setState(() => _people = n);
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final img = _a.image ?? widget.fallback;
    final sizes = _a.image != null ? _a.imageSizes : widget.fallbackSizes;
    final media = MediaQuery.of(context);
    // A free pick-one option is what the price includes, and a required set
    // keeps one: it can't be removed, only swapped.
    final canRemove = widget.selected && !AddonChoice.fixed(_a);
    final action =
        widget.actionLabel ??
        (widget.selected
            ? 'Update'
            : _a.chooseOne
            ? 'Choose this'
            : 'Add');

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      AspectRatio(
                        aspectRatio: 16 / 10,
                        child: img == null || img.isEmpty
                            ? ColoredBox(
                                color: b.fill,
                                child: Icon(
                                  Icons.add_circle_outline_rounded,
                                  size: 40,
                                  color: b.accentText,
                                ),
                              )
                            : AdaptiveImage(
                                img,
                                sizes: sizes,
                                errorBuilder: (_) => ColoredBox(color: b.fill),
                              ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).closeButtonTooltip,
                            icon: const Icon(Icons.close_rounded),
                            color: b.text,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _a.name,
                          style: TextStyles(context).bold().copyWith(
                            fontSize: 21,
                            height: 1.2,
                            color: b.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AddonTile.priceLabel(_a),
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: b.primary,
                          ),
                        ),
                        if (_a.chooseOne) ...[
                          const SizedBox(height: 4),
                          Text(
                            'One of the options: choosing it replaces the other.',
                            style: TextStyles(context).description().copyWith(
                              fontSize: 12.5,
                              color: b.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Text(
                          _a.desc.isEmpty
                              ? 'Added to your booking and confirmed with it.'
                              : _a.desc,
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 15,
                            height: 1.55,
                            color: b.text,
                          ),
                        ),
                        if (_counts) ...[
                          const SizedBox(height: 22),
                          _peopleRow(context),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
              child: Row(
                children: [
                  if (canRemove) ...[
                    TextButton(
                      onPressed: () => Navigator.pop(
                        context,
                        AddonPick(take: false, people: _people),
                      ),
                      child: Text(
                        'Remove',
                        style: TextStyle(color: b.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: b.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            LuxRadius.small + 4,
                          ),
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        Navigator.pop(
                          context,
                          AddonPick(take: true, people: _people),
                        );
                      },
                      child: Text(
                        _total > 0
                            ? '$action · ${ServiceLabels.money(_total)}'
                            : action,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _peopleRow(BuildContext context) {
    final b = context.brand;
    Widget step(IconData icon, int to, String label) => Semantics(
      button: true,
      label: label,
      child: InkResponse(
        onTap: to < 1 || to > widget.partySize ? null : () => _set(to),
        radius: 24,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: to < 1 || to > widget.partySize ? b.hairline : b.primary,
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: to < 1 || to > widget.partySize ? b.hairline : b.primary,
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LuxRadius.small + 4),
        border: Border.all(color: b.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How many are doing it?',
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: b.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _people == widget.partySize
                      ? 'Everyone in your party'
                      : '$_people of ${widget.partySize}',
                  style: TextStyles(context).description().copyWith(
                    fontSize: 13,
                    color: b.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          step(Icons.remove_rounded, _people - 1, 'One fewer'),
          SizedBox(
            width: 44,
            child: Text(
              '$_people',
              textAlign: TextAlign.center,
              style: TextStyles(
                context,
              ).bold().copyWith(fontSize: 18, color: b.text),
            ),
          ),
          step(Icons.add_rounded, _people + 1, 'One more'),
        ],
      ),
    );
  }
}
