import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart'
    show luxDeep;
import 'package:luxsav_companion/widgets/adaptive_image.dart';

/// The transport section's own look: a deep-green welcome band, transfers
/// drawn as journeys (from, a line, to) and cars shown as a showroom would,
/// photo first, with what they seat and how they drive.

/// The welcome at the top of Transport: what LuxSav offers for getting
/// around, in the brand's deep green and gold.
class TransportBand extends StatelessWidget {
  const TransportBand({super.key, required this.modes});

  /// Each way of getting around on offer, with how many there are.
  final List<({IconData icon, String label, int count})> modes;

  @override
  Widget build(BuildContext context) {
    final rule = BorderSide(
      color: LuxColors.gold.withValues(alpha: 0.4),
      width: 0.8,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        color: luxDeep,
        borderRadius: BorderRadius.circular(LuxRadius.card + 4),
        border: Border(top: rule, bottom: rule, left: rule, right: rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LUXSAV · GETTING AROUND',
            style: TextStyle(
              color: LuxColors.gold,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              'Arrive the way you travel',
              style: TextStyles(context)
                  .heading(fontSize: 26)
                  .copyWith(color: Colors.white, height: 1.15),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Private transfers at a set fare, a car with your own driver, '
            'or the keys to explore on your own.',
            style: TextStyles(context).description().copyWith(
              fontSize: 14,
              height: 1.45,
              color: Colors.white70,
            ),
          ),
          if (modes.isNotEmpty) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in modes)
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
                    decoration: ShapeDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: LuxColors.gold.withValues(alpha: 0.45),
                          width: 0.8,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(m.icon, size: 15, color: LuxColors.gold),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            '${m.label} · ${m.count}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A heading for one way of getting around: a gold-ringed icon, the name,
/// and how many there are.
class TransportGroupHeader extends StatelessWidget {
  const TransportGroupHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.count,
  });

  final IconData icon;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: luxDeep,
            shape: BoxShape.circle,
            border: Border.all(color: LuxColors.gold, width: 1),
          ),
          child: Icon(icon, size: 18, color: LuxColors.gold),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(title, style: TextStyles(context).heading(fontSize: 22)),
        ),
        Text(
          count == 1 ? '1 option' : '$count options',
          style: TextStyle(
            color: b.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

/// A transfer route as a journey: where it starts, a line, where it ends,
/// and the fare a person, one way. Tapping it books it (or picks it).
class JourneyCard extends StatelessWidget {
  const JourneyCard({
    super.key,
    required this.route,
    required this.onTap,
    this.selected = false,
  });

  final TransferRoute route;
  final VoidCallback onTap;

  /// Ringed in green with a tick, when it is the one chosen.
  final bool selected;

  /// "Victoria Falls → Gwango Heritage Resort" as its two ends.
  static (String, String?) ends(String name) {
    for (final sep in const [' → ', ' -> ', ' – ', ' to ']) {
      final i = name.indexOf(sep);
      if (i > 0) {
        return (
          name.substring(0, i).trim(),
          name.substring(i + sep.length).trim(),
        );
      }
    }
    return (name, null);
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final (from, to) = ends(route.name);
    final notes = [
      if (route.childPrice != null)
        'Children ${ServiceLabels.money(route.childPrice!)}',
      if (route.note.isNotEmpty) route.note,
    ];
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${route.name}, ${ServiceLabels.money(route.price)} a person, one way',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: b.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            side: BorderSide(
              color: selected ? LuxColors.green : b.hairline,
              width: selected ? 1.6 : 0.9,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _ends(context, from, to)),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            ServiceLabels.money(route.price),
                            style: TextStyles(context).price(fontSize: 22),
                          ),
                          Text(
                            'a person · one way',
                            style: TextStyle(
                              color: b.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, thickness: 0.8, color: b.divider),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          size: 15,
                          color: LuxColors.gold,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            notes.isEmpty
                                ? 'Private transfer at a set fare'
                                : notes.join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: b.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        selected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                size: 22,
                                color: LuxColors.green,
                              )
                            : Icon(
                                Icons.arrow_forward_rounded,
                                size: 18,
                                color: b.textSecondary,
                              ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The two ends on a dotted line: a green dot, then a gold ring.
  Widget _ends(BuildContext context, String from, String? to) {
    final b = context.brand;
    final style = TextStyles(context).regular().copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: b.text,
      height: 1.25,
    );
    if (to == null) {
      return Row(
        children: [
          const Icon(Icons.route_outlined, size: 18, color: LuxColors.green),
          const SizedBox(width: 10),
          Expanded(child: Text(from, style: style)),
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 14,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: LuxColors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: CustomPaint(
                      painter: _Dots(b.textSecondary.withValues(alpha: 0.5)),
                      child: const SizedBox(width: 2),
                    ),
                  ),
                ),
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: LuxColors.gold, width: 2.2),
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(from, style: style),
                const SizedBox(height: 14),
                Text(to, style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends CustomPainter {
  _Dots(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = colour
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final x = size.width / 2;
    for (var y = 0.0; y < size.height; y += 5) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, (y + 1.5).clamp(0, size.height)),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Dots old) => old.colour != colour;
}

/// A car as a showroom shows it: its photo large, its name on it, the day
/// rate in gold, then what it seats and how it drives.
class VehicleShowcaseCard extends StatelessWidget {
  const VehicleShowcaseCard({
    super.key,
    required this.vehicle,
    required this.perDay,
    required this.onTap,
    this.fallbackImage,
    this.selected = false,
    this.dimmed = false,
    this.action = 'View and hire',
    this.compact = false,
  });

  /// A shorter photo, for choosing among cars while booking.
  final bool compact;

  final Vehicle vehicle;

  /// The whole day rate: the transport's own and the car's extra.
  final double perDay;
  final VoidCallback onTap;

  /// The transport's photo, when the car has none of its own.
  final String? fallbackImage;
  final bool selected;

  /// Too few seats for the party: shown, but faded.
  final bool dimmed;

  /// What the footer link says.
  final String action;

  /// "4 passengers + driver · automatic · diesel" as icon and text.
  static List<(IconData, String)> specs(Vehicle v) {
    final parts = v.details
        .split('·')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty && v.capacity != null) parts.add('${v.capacity} seats');
    return [for (final p in parts) (_iconFor(p.toLowerCase()), _cap(p))];
  }

  static String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static IconData _iconFor(String p) {
    if (p.contains('passenger') || p.contains('seat')) {
      return Icons.person_outline_rounded;
    }
    if (p.contains('automatic') || p.contains('manual')) {
      return Icons.settings_outlined;
    }
    if (p.contains('diesel') ||
        p.contains('petrol') ||
        p.contains('electric')) {
      return Icons.local_gas_station_outlined;
    }
    if (p.contains('door')) return Icons.sensor_door_outlined;
    if (p.contains('bag') || p.contains('luggage')) {
      return Icons.luggage_outlined;
    }
    if (p.contains('4x4') || p.contains('4wd')) return Icons.terrain_outlined;
    return Icons.check_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final photo = vehicle.photos.firstOrNull ?? fallbackImage;
    final specs = VehicleShowcaseCard.specs(vehicle);
    return Semantics(
      button: true,
      selected: selected,
      label: '${vehicle.name}, ${ServiceLabels.money(perDay)} a day',
      excludeSemantics: true,
      child: Opacity(
        opacity: dimmed ? 0.5 : 1,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Material(
            color: b.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(LuxRadius.card),
              side: BorderSide(
                color: selected ? LuxColors.green : b.hairline,
                width: selected ? 1.6 : 0.9,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: compact ? 2.4 : 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (photo != null)
                          AdaptiveImage(photo)
                        else
                          Container(
                            color: luxDeep,
                            child: const Icon(
                              Icons.directions_car_outlined,
                              size: 48,
                              color: LuxColors.gold,
                            ),
                          ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0.45, 1],
                              colors: [Colors.transparent, Color(0xC0000000)],
                            ),
                          ),
                        ),
                        if (selected)
                          Positioned(
                            left: 12,
                            top: 12,
                            child: _badge(
                              'Chosen',
                              Icons.check_rounded,
                              filled: true,
                            ),
                          ),
                        if (vehicle.photos.length > 1)
                          Positioned(
                            right: 12,
                            top: 12,
                            child: _badge(
                              '${vehicle.photos.length}',
                              Icons.photo_library_outlined,
                            ),
                          ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 14,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text(
                                  vehicle.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyles(context)
                                      .heading(fontSize: 22)
                                      .copyWith(
                                        color: Colors.white,
                                        height: 1.1,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: const ShapeDecoration(
                                  color: LuxColors.gold,
                                  shape: StadiumBorder(),
                                ),
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: ServiceLabels.money(perDay),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const TextSpan(
                                        text: ' / day',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                  style: const TextStyle(color: luxDeep),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (specs.isNotEmpty)
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final (icon, text) in specs)
                                Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    5,
                                    10,
                                    5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: b.fill,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(icon, size: 14, color: b.text),
                                      const SizedBox(width: 5),
                                      Text(
                                        text,
                                        style: TextStyle(
                                          color: b.text,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (dimmed)
                              Expanded(
                                child: Text(
                                  'Too few seats for your party',
                                  style: TextStyle(
                                    color: b.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              )
                            else
                              const Spacer(),
                            Text(
                              action,
                              style: const TextStyle(
                                color: LuxColors.green,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.arrow_forward_rounded,
                              size: selected ? 18 : 16,
                              color: LuxColors.green,
                            ),
                          ],
                        ),
                      ],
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

  static Widget _badge(String text, IconData icon, {bool filled = false}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: ShapeDecoration(
          color: filled ? LuxColors.green : Colors.black54,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}
