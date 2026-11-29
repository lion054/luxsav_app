import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/geo.dart';

class ResolvedPlace {
  const ResolvedPlace(this.destination, this.km);

  final Destination destination;

  /// How far the traveller is from its centre.
  final double km;
}

/// Which LuxSav destination the traveller is in, from where they are.
class PlaceResolver {
  PlaceResolver._();

  /// "In" a destination means within this many kilometres of its centre.
  static const radiusKm = 60.0;

  /// The closest LuxSav destination, however far.
  static ResolvedPlace? nearest(GeoPoint p) {
    ResolvedPlace? best;
    for (final d in Catalogue.destinations) {
      final c = d.location;
      if (c == null) continue;
      final km = p.distanceKm(c);
      if (best == null || km < best.km) best = ResolvedPlace(d, km);
    }
    return best;
  }

  /// The destination the traveller is in, or null if they are not in one.
  static Destination? within(GeoPoint p, {double km = radiusKm}) {
    final n = nearest(p);
    return n != null && n.km <= km ? n.destination : null;
  }
}
