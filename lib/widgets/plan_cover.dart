import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/hero_photos.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/lux_logo.dart';

/// The cover of a trip or a built itinerary: the photos of what is in it, one
/// large and two small beside it, with LuxSav's mark in a corner. A photo that
/// fails to load gives its place to the next one, so a single missing file
/// never leaves the cover blank.
class PlanCover extends StatelessWidget {
  const PlanCover({
    super.key,
    required this.photos,
    this.grey = false,
    this.mark = Alignment.topRight,
    this.markSize = 22,
  });

  /// The cover of [plan]: its experiences in the order they happen, then its
  /// stays, then the place's own photo as the last resort.
  factory PlanCover.of(
    TripPlan plan, {
    Key? key,
    bool grey = false,
    Alignment? mark = Alignment.topRight,
    double markSize = 22,
  }) => PlanCover(
    key: key,
    photos: photosOf(plan),
    grey: grey,
    mark: mark,
    markSize: markSize,
  );

  static List<HeroPhoto> photosOf(TripPlan plan) {
    final out = HeroPhotos.ofItems([
      for (final i in plan.allItems)
        if (i.service.isExperience) i.service,
      for (final s in plan.stays) s.service,
    ]);
    final place = plan.destination.image;
    if (place != null && out.every((p) => p.url != place)) {
      out.add(HeroPhoto(url: place, place: plan.destination));
    }
    return out;
  }

  final List<HeroPhoto> photos;

  /// A trip that has ended is shown in grey.
  final bool grey;

  /// Where LuxSav's mark sits; null for none.
  final Alignment? mark;
  final double markSize;

  static const _greyMatrix = ColorFilter.matrix([
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final shown = photos.take(3).toList();
    Widget tile(int i) => _Tile(photos: photos, start: i);

    final Widget mosaic = switch (shown.length) {
      0 => const _Blank(),
      1 => tile(0),
      2 => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: tile(0)),
          const SizedBox(width: 2),
          Expanded(child: tile(1)),
        ],
      ),
      _ => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 2, child: tile(0)),
          const SizedBox(width: 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tile(1)),
                const SizedBox(height: 2),
                Expanded(child: tile(2)),
              ],
            ),
          ),
        ],
      ),
    };

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: LuxColors.green),
        grey ? ColorFiltered(colorFilter: _greyMatrix, child: mosaic) : mosaic,
        if (mark != null)
          Align(
            alignment: mark!,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 14,
                    ),
                  ],
                  shape: BoxShape.circle,
                ),
                child: LuxLogo.mark(height: markSize, onDark: true),
              ),
            ),
          ),
      ],
    );
  }
}

/// One photo of the cover; if it cannot be loaded, the next photo not already
/// on the cover stands in.
class _Tile extends StatelessWidget {
  const _Tile({required this.photos, required this.start});

  final List<HeroPhoto> photos;
  final int start;

  Widget _at(int i) {
    if (i >= photos.length) return const _Blank();
    final p = photos[i];
    return AdaptiveImage(
      p.url,
      sizes: p.sizes,
      colour: p.colour,
      fit: BoxFit.cover,
      // The spares start after the three on show.
      errorBuilder: (_) => _at(i < 3 ? 3 + start : i + 1),
    );
  }

  @override
  Widget build(BuildContext context) => _at(start);
}

class _Blank extends StatelessWidget {
  const _Blank();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [LuxColors.green, LuxColors.greenHover],
      ),
    ),
  );
}
