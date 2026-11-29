import 'dart:math' as math;

/// A place on the map.
class GeoPoint {
  const GeoPoint(this.lat, this.lng);

  final double lat;
  final double lng;

  static const _earthKm = 6371.0088;

  /// Straight-line distance, in kilometres (haversine).
  double distanceKm(GeoPoint other) {
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(other.lat - lat);
    final dLng = rad(other.lng - lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat)) *
            math.cos(rad(other.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * _earthKm * math.asin(math.min(1, math.sqrt(a)));
  }

  /// Rounded to [places] decimals: two is about 1 km, which is all a weather
  /// or nearby lookup needs, and is what leaves the phone.
  GeoPoint rounded([int places = 2]) {
    final f = math.pow(10, places);
    return GeoPoint((lat * f).round() / f, (lng * f).round() / f);
  }

  /// A point [km] away along [bearingDegrees].
  GeoPoint offset(double km, double bearingDegrees) {
    double rad(double d) => d * math.pi / 180;
    double deg(double r) => r * 180 / math.pi;
    final b = rad(bearingDegrees);
    final d = km / _earthKm;
    final lat1 = rad(lat);
    final lng1 = rad(lng);
    final lat2 = math.asin(
      math.sin(lat1) * math.cos(d) + math.cos(lat1) * math.sin(d) * math.cos(b),
    );
    final lng2 =
        lng1 +
        math.atan2(
          math.sin(b) * math.sin(d) * math.cos(lat1),
          math.cos(d) - math.sin(lat1) * math.sin(lat2),
        );
    return GeoPoint(deg(lat2), deg(lng2));
  }

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng};

  factory GeoPoint.fromJson(Map<String, dynamic> j) =>
      GeoPoint((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble());

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}

/// One hop between two stops.
class TravelLeg {
  const TravelLeg({
    required this.km,
    required this.minutes,
    required this.walking,
    this.known = true,
  });

  final double km;
  final int minutes;
  final bool walking;

  /// Both stops have a position. When false, [minutes] is only a margin to
  /// allow, and screens say so instead of quoting a time.
  final bool known;
}

/// Rough travel times between stops, from the straight-line distance. Roads
/// wander, so the distance is stretched by a detour factor; short hops are
/// walked and longer ones driven. Real routing replaces this later.
class Travel {
  Travel._();

  static const detour = 1.3;
  static const walkKmh = 4.8;
  static const cityKmh = 32.0;
  static const roadKmh = 55.0;

  /// Up to this far by road, a hop is walked.
  static const walkUpToKm = 1.2;

  /// The margin to allow when a stop has no position.
  static const unknownMinutes = 20;

  /// Like [between], for stops that may not have a position.
  static TravelLeg betweenStops(GeoPoint? a, GeoPoint? b) =>
      a == null || b == null
      ? const TravelLeg(
          km: 0,
          minutes: unknownMinutes,
          walking: false,
          known: false,
        )
      : between(a, b);

  static TravelLeg between(GeoPoint a, GeoPoint b) {
    final km = a.distanceKm(b) * detour;
    final walking = km <= walkUpToKm;
    final speed = walking
        ? walkKmh
        : km <= 15
        ? cityKmh
        : roadKmh;
    return TravelLeg(
      km: km,
      minutes: (km / speed * 60).ceil().clamp(5, 24 * 60),
      walking: walking,
    );
  }
}
