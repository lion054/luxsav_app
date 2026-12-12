import 'package:flutter/material.dart';
import 'package:luxsav_companion/modules/discover/transport_widgets.dart';
import 'package:flutter/services.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';

/// A room chosen in the [RoomSheet]: how many of it (0 takes it off).
class RoomPick {
  const RoomPick(this.count);
  final int count;
}

/// A room read in full before it is chosen: its photographs, who it sleeps,
/// its beds and size, what the night costs, and how many of it to take.
class RoomSheet {
  RoomSheet._();

  static Future<RoomPick?> show(
    BuildContext context, {
    required RoomType room,
    required ServiceItem stay,
    int count = 0,
    int nights = 0,
    int? max,
    String? actionLabel,
  }) => _ChoiceSheet.open<RoomPick>(
    context,
    photos: room.images.isNotEmpty
        ? room.images
        : [if (room.image != null) room.image!],
    sizes: room.imageSizes,
    fallback: stay.image,
    fallbackSizes: stay.imageSizes,
    builder: (ctx, photos) => _RoomBody(
      room: room,
      photos: photos,
      count: count,
      nights: nights,
      max: max,
      actionLabel: actionLabel,
    ),
  );
}

/// A vehicle read in full before it is hired: its photographs, seats, what
/// the hire company says about it and its whole day rate.
class VehicleSheet {
  VehicleSheet._();

  static Future<bool?> show(
    BuildContext context, {
    required Vehicle vehicle,
    required ServiceItem transport,
    bool selected = false,
    int party = 1,
    String? actionLabel,
  }) => _ChoiceSheet.open<bool>(
    context,
    photos: vehicle.photos,
    fallback: transport.image,
    fallbackSizes: transport.imageSizes,
    builder: (ctx, photos) => _VehicleBody(
      vehicle: vehicle,
      transport: transport,
      photos: photos,
      selected: selected,
      party: party,
      actionLabel: actionLabel,
    ),
  );
}

/// The frame both sheets share: photographs to swipe, a close button, the
/// words, and the action pinned at the foot.
class _ChoiceSheet {
  static Future<T?> open<T>(
    BuildContext context, {
    required List<String> photos,
    ImageSizes? sizes,
    String? fallback,
    ImageSizes? fallbackSizes,
    required Widget Function(BuildContext, Widget photos) builder,
  }) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => builder(
        ctx,
        _Photos(
          photos: photos,
          sizes: sizes,
          fallback: fallback,
          fallbackSizes: fallbackSizes,
        ),
      ),
    );
  }
}

class _Photos extends StatefulWidget {
  const _Photos({
    required this.photos,
    this.sizes,
    this.fallback,
    this.fallbackSizes,
  });

  final List<String> photos;
  final ImageSizes? sizes;
  final String? fallback;
  final ImageSizes? fallbackSizes;

  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  int _at = 0;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final own = widget.photos;
    final list = own.isNotEmpty
        ? own
        : [if (widget.fallback != null) widget.fallback!];
    return Stack(
      children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: list.isEmpty
              ? ColoredBox(
                  color: b.fill,
                  child: Icon(
                    Icons.photo_outlined,
                    size: 40,
                    color: b.accentText,
                  ),
                )
              : PageView.builder(
                  itemCount: list.length,
                  onPageChanged: (i) => setState(() => _at = i),
                  itemBuilder: (_, i) => AdaptiveImage(
                    list[i],
                    sizes: i == 0
                        ? (own.isNotEmpty ? widget.sizes : widget.fallbackSizes)
                        : null,
                    errorBuilder: (_) => ColoredBox(color: b.fill),
                  ),
                ),
        ),
        Positioned(
          top: 10,
          right: 10,
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              icon: const Icon(Icons.close_rounded),
              color: b.text,
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        if (list.length > 1)
          Positioned(
            bottom: 10,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < list.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _at ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: i == _at ? 1 : 0.6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        // Photographs from the stay or the hire company when the room or car
        // has none of its own: said, so it is never passed off as this one.
        if (own.isEmpty && list.isNotEmpty)
          Positioned(
            left: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(LuxRadius.small),
              ),
              child: const Text(
                'Photo of the property',
                style: TextStyle(color: Colors.white, fontSize: 11.5),
              ),
            ),
          ),
      ],
    );
  }
}

/// A fact under the name: an icon and a few words.
Widget _fact(BuildContext context, IconData icon, String text) {
  final b = context.brand;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: b.textSecondary),
      const SizedBox(width: 6),
      Text(
        text,
        style: TextStyles(
          context,
        ).regular().copyWith(fontSize: 13.5, color: b.textSecondary),
      ),
    ],
  );
}

Widget _layout(
  BuildContext context, {
  required Widget photos,
  required List<Widget> body,
  required Widget footer,
}) {
  final media = MediaQuery.of(context);
  return ConstrainedBox(
    constraints: BoxConstraints(maxHeight: media.size.height * 0.92),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                photos,
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: body,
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
            child: footer,
          ),
        ),
      ],
    ),
  );
}

Widget _primary(BuildContext context, String label, VoidCallback onTap) {
  final b = context.brand;
  return FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: b.primary,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LuxRadius.small + 4),
      ),
    ),
    onPressed: () {
      HapticFeedback.mediumImpact();
      onTap();
    },
    child: Text(
      label,
      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
    ),
  );
}

class _RoomBody extends StatefulWidget {
  const _RoomBody({
    required this.room,
    required this.photos,
    required this.count,
    required this.nights,
    this.max,
    this.actionLabel,
  });

  final RoomType room;
  final Widget photos;
  final int count;
  final int nights;

  /// Rooms of this kind still free on the dates; null when not known.
  final int? max;
  final String? actionLabel;

  @override
  State<_RoomBody> createState() => _RoomBodyState();
}

class _RoomBodyState extends State<_RoomBody> {
  late final int _max = (widget.max ?? widget.room.maxUnits).clamp(
    1,
    widget.room.maxUnits,
  );
  late int _n = (widget.count < 1 ? 1 : widget.count).clamp(1, _max);

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final r = widget.room;
    final nights = widget.nights;
    final total = r.price * _n * (nights > 0 ? nights : 1);
    final chosen = widget.count > 0;
    return _layout(
      context,
      photos: widget.photos,
      body: [
        Text(
          r.name,
          style: TextStyles(
            context,
          ).bold().copyWith(fontSize: 21, height: 1.2, color: b.text),
        ),
        const SizedBox(height: 6),
        Text(
          '${ServiceLabels.money(r.price)} a night',
          style: TextStyles(context).regular().copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: b.primary,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _fact(
              context,
              Icons.people_outline,
              'Sleeps ${r.adults ?? 2}${(r.children ?? 0) > 0 ? ' + ${r.children} ${r.children == 1 ? 'child' : 'children'}' : ''}',
            ),
            if ((r.beds ?? 0) > 0)
              _fact(
                context,
                Icons.king_bed_outlined,
                '${r.beds} ${r.beds == 1 ? 'bed' : 'beds'}',
              ),
            if ((r.size ?? 0) > 0)
              _fact(context, Icons.square_foot, '${r.size} m²'),
            if ((r.minNights ?? 0) > 1)
              _fact(
                context,
                Icons.nights_stay_outlined,
                'From ${r.minNights} nights',
              ),
          ],
        ),
        if (r.description.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            r.description,
            style: TextStyles(
              context,
            ).regular().copyWith(fontSize: 15, height: 1.55, color: b.text),
          ),
        ],
        if (_max > 1) ...[
          const SizedBox(height: 22),
          _Stepper(
            title: 'How many of this room?',
            subtitle: _n == 1
                ? 'Sleeps ${r.sleeps}'
                : '$_n rooms · sleep ${r.sleeps * _n}',
            value: _n,
            min: 1,
            max: _max,
            onChanged: (v) => setState(() => _n = v),
          ),
        ],
      ],
      footer: Row(
        children: [
          if (chosen) ...[
            TextButton(
              onPressed: () => Navigator.pop(context, const RoomPick(0)),
              child: Text('Remove', style: TextStyle(color: b.textSecondary)),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: _primary(
              context,
              '${widget.actionLabel ?? (chosen ? 'Update' : 'Choose this room')}'
              ' · ${ServiceLabels.money(total)}'
              '${nights > 0 ? '' : ' a night'}',
              () => Navigator.pop(context, RoomPick(_n)),
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleBody extends StatelessWidget {
  const _VehicleBody({
    required this.vehicle,
    required this.transport,
    required this.photos,
    required this.selected,
    required this.party,
    this.actionLabel,
  });

  final Vehicle vehicle;
  final ServiceItem transport;
  final Widget photos;
  final bool selected;
  final int party;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final v = vehicle;
    final perDay = transport.price + v.extra;
    final fits = v.fits(party);
    return _layout(
      context,
      photos: photos,
      body: [
        Text(
          v.name,
          style: TextStyles(
            context,
          ).bold().copyWith(fontSize: 21, height: 1.2, color: b.text),
        ),
        const SizedBox(height: 6),
        Text(
          '${ServiceLabels.money(perDay)} a day · ${transport.name}',
          style: TextStyles(context).regular().copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: b.primary,
          ),
        ),
        const SizedBox(height: 18),
        // What it seats and how it drives, as a showroom card would.
        LayoutBuilder(
          builder: (context, box) {
            final w = (box.maxWidth - 10) / 2;
            final chauffeured = transport.subtype == 'chauffeured_car';
            final specs = [
              (
                chauffeured ? Icons.person_pin_outlined : Icons.key_outlined,
                chauffeured ? 'Your own driver' : 'You drive',
              ),
              ...VehicleShowcaseCard.specs(v),
            ];
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (icon, text) in specs)
                  Container(
                    width: w,
                    padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(LuxRadius.small + 4),
                      border: Border.all(color: b.hairline, width: 0.9),
                    ),
                    child: Row(
                      children: [
                        Icon(icon, size: 18, color: LuxColors.gold),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            text,
                            style: TextStyles(context).regular().copyWith(
                              fontSize: 13.5,
                              height: 1.3,
                              color: b.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        if (!fits) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: b.fill,
              borderRadius: BorderRadius.circular(LuxRadius.small + 4),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: b.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Seats ${v.capacity}: your party is $party.',
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 13.5,
                      color: b.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
      footer: _primary(
        context,
        actionLabel ?? (selected ? 'Keep this one' : 'Choose this vehicle'),
        () => Navigator.pop(context, true),
      ),
    );
  }
}

/// "How many?" with − and + either side of the number.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    Widget step(IconData icon, int to, String label) {
      final on = to >= min && to <= max;
      return Semantics(
        button: true,
        label: label,
        child: InkResponse(
          onTap: on
              ? () {
                  HapticFeedback.selectionClick();
                  onChanged(to);
                }
              : null,
          radius: 24,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: on ? b.primary : b.hairline),
            ),
            child: Icon(icon, size: 20, color: on ? b.primary : b.hairline),
          ),
        ),
      );
    }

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
                  title,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: b.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyles(context).description().copyWith(
                    fontSize: 13,
                    color: b.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          step(Icons.remove_rounded, value - 1, 'One fewer'),
          SizedBox(
            width: 44,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyles(
                context,
              ).bold().copyWith(fontSize: 18, color: b.text),
            ),
          ),
          step(Icons.add_rounded, value + 1, 'One more'),
        ],
      ),
    );
  }
}

/// A card for a room or a vehicle in a list: its photo, name, a line about
/// it and its price; chosen ones carry a tick and how many.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    this.image,
    this.sizes,
    this.count = 0,
    this.dimmed = false,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String price;
  final String? image;
  final ImageSizes? sizes;

  /// 0: not chosen; 1: chosen; more: chosen, that many.
  final int count;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final on = count > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: on ? b.primary.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(LuxRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: Border.all(
                color: on ? b.primary : b.hairline,
                width: on ? 1.5 : 1,
              ),
            ),
            child: Opacity(
              opacity: dimmed ? 0.5 : 1,
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(LuxRadius.small + 2),
                    child: SizedBox(
                      width: 88,
                      height: 70,
                      child: image == null
                          ? ColoredBox(
                              color: b.fill,
                              child: Icon(
                                Icons.photo_outlined,
                                color: b.accentText,
                              ),
                            )
                          : AdaptiveImage(
                              image!,
                              sizes: sizes,
                              width: 88,
                              height: 70,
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
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: b.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles(context).description().copyWith(
                            fontSize: 12.5,
                            color: b.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          price,
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: b.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: on
                        ? Container(
                            key: ValueKey(count),
                            constraints: const BoxConstraints(minWidth: 28),
                            height: 28,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: b.primary,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: count > 1
                                ? Text(
                                    '×$count',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : const Icon(
                                    Icons.check_rounded,
                                    size: 17,
                                    color: Colors.white,
                                  ),
                          )
                        : Icon(
                            Icons.chevron_right_rounded,
                            key: const ValueKey('more'),
                            color: b.textSecondary,
                          ),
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
