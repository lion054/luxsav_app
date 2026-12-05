import 'dart:math';

import 'package:luxsav_companion/data/catalogue.dart';

/// A photograph to lead a screen with: a real listing's photo (with the
/// listing, so the screen can say what it is and open it), or a place's own.
class HeroPhoto {
  const HeroPhoto({
    required this.url,
    this.sizes,
    this.colour,
    this.item,
    this.place,
  });

  final String url;
  final ImageSizes? sizes;
  final int? colour;

  /// The listing it shows, when it is one.
  final ServiceItem? item;

  /// The destination it is in (or shows).
  final Destination? place;

  factory HeroPhoto.ofItem(ServiceItem s) => HeroPhoto(
    url: s.image!,
    sizes: s.imageSizes,
    colour: s.imageColour,
    item: s,
    place: s.destination,
  );
}

/// Picks the photographs screens open with. A different one each time a
/// screen asks, never the one it showed last, drawn from the experiences the
/// catalogue has photographed: the home banner changes every visit, and a
/// day's header shows something to do in that city.
class HeroPhotos {
  HeroPhotos._();

  static final _random = Random();

  /// What each screen showed last, so the next visit shows something else.
  static final Map<String, String> _last = {};

  /// Experiences (activities, day trips, packages) that have their own photo.
  static List<ServiceItem> pool({int? destinationId}) => [
    for (final s in Catalogue.services(destinationId: destinationId))
      if ((s.image ?? '').isNotEmpty &&
          s.subtype != 'restaurant' &&
          (s.category == ServiceCategory.activity ||
              s.category == ServiceCategory.package))
        s,
  ];

  /// A photo for [screen], unlike the one it showed last. Within
  /// [destinationId] when it has photographed experiences, else anywhere;
  /// with none at all, a destination's own photograph; null when the
  /// catalogue has no photo yet.
  static HeroPhoto? next(String screen, {int? destinationId}) {
    var items = destinationId == null
        ? const <ServiceItem>[]
        : pool(destinationId: destinationId);
    if (items.isEmpty) items = pool();
    final choices = <HeroPhoto>[
      for (final s in items) HeroPhoto.ofItem(s),
      if (items.isEmpty)
        for (final d in Catalogue.destinations)
          if ((d.image ?? '').isNotEmpty &&
              (destinationId == null || d.id == destinationId))
            HeroPhoto(url: d.image!, place: d),
    ];
    // The same photo can be on two listings: choose among distinct photos.
    final byUrl = <String, HeroPhoto>{for (final c in choices) c.url: c};
    if (byUrl.isEmpty) return null;
    final fresh = byUrl.keys.where((u) => u != _last[screen]).toList();
    final urls = fresh.isEmpty ? byUrl.keys.toList() : fresh;
    final url = urls[_random.nextInt(urls.length)];
    _last[screen] = url;
    return byUrl[url];
  }

  /// The photos of a plan or a package, in order: its experiences' own
  /// photos first (each once), for a cover that shows what is in it.
  static List<HeroPhoto> ofItems(Iterable<ServiceItem?> items) {
    final seen = <String>{};
    return [
      for (final s in items)
        if (s != null &&
            (s.image ?? '').isNotEmpty &&
            s.subtype != 'restaurant' &&
            seen.add(s.image!))
          HeroPhoto.ofItem(s),
    ];
  }
}

/// The cover of a package that has no photograph of its own: a photo of what
/// is in it, never the destination's general one. Its itinerary's experiences
/// first; then the destination's experiences its name speaks of ("3 Day
/// Vicfalls - Chobe" → the Chobe trip); else one of the destination's
/// experiences, the same one for the same package every time and different
/// from package to package.
class PackageCovers {
  PackageCovers._();

  static final Map<String, HeroPhoto?> _cache = {};
  static int _revision = -1;

  /// Words in a package's name that say nothing about what is in it.
  static const _generic = {
    'day',
    'days',
    'night',
    'nights',
    'package',
    'packages',
    'trip',
    'tour',
    'tours',
    'route',
    'stay',
    'with',
    'and',
    'the',
    'from',
    'full',
    'half',
    'group',
    'departure',
    'private',
    'luxury',
    'classic',
    'best',
    'ultimate',
    'experience',
    'adventure',
    'safari',
    'vicfalls',
    'victoria',
    'falls',
  };

  static HeroPhoto? of(ServiceItem pkg) {
    if (pkg.category != ServiceCategory.package ||
        (pkg.image ?? '').isNotEmpty) {
      return null;
    }
    if (_revision != Catalogue.revision.value) {
      _cache.clear();
      _revision = Catalogue.revision.value;
    }
    return _cache.putIfAbsent(pkg.id, () => _find(pkg));
  }

  static HeroPhoto? _find(ServiceItem pkg) {
    // 1. What its itinerary links to.
    final linked = HeroPhotos.ofItems([
      for (final d in pkg.itinerary)
        for (final s in d.stops)
          if (s.serviceId != null) Catalogue.service(s.serviceId!),
    ]);
    if (linked.isNotEmpty) return linked.first;

    final here = [
      for (final s in Catalogue.services(
        category: ServiceCategory.activity,
        destinationId: pkg.destinationId,
      ))
        if ((s.image ?? '').isNotEmpty && s.subtype != 'restaurant') s,
    ]..sort((a, b) => a.id.compareTo(b.id));
    if (here.isEmpty) return null;

    // 2. What its name speaks of.
    final words = [
      for (final w in pkg.name.toLowerCase().split(RegExp(r'[^a-z]+')))
        if (w.length >= 4 && !_generic.contains(w)) w,
    ];
    for (final w in words) {
      final hit = here.where((s) => s.name.toLowerCase().contains(w));
      if (hit.isNotEmpty) return HeroPhoto.ofItem(hit.first);
    }

    // 3. One of the place's experiences, fixed for this package.
    var h = 0;
    for (final c in pkg.id.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return HeroPhoto.ofItem(here[h % here.length]);
  }
}
