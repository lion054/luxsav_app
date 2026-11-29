import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:luxsav_companion/models/geo.dart';

enum PlaceKind { restaurant, cafe }

/// A restaurant or café close by, from OpenStreetMap.
class NearbyPlace {
  const NearbyPlace({
    required this.id,
    required this.name,
    required this.kind,
    required this.location,
    required this.distanceKm,
    this.cuisine,
  });

  final String id;
  final String name;
  final PlaceKind kind;
  final GeoPoint location;

  /// From where the traveller is, in a straight line.
  final double distanceKm;

  /// "Italian", "Seafood": from OpenStreetMap's `cuisine` tag, tidied.
  final String? cuisine;

  /// "450 m" or "1.2 km".
  String get distanceLabel => distanceKm < 1
      ? '${(distanceKm * 1000 / 10).round() * 10} m'
      : '${distanceKm.toStringAsFixed(1)} km';
}

/// Restaurants and cafés around a point.
abstract class NearbyPlacesService {
  static NearbyPlacesService current = CachedNearbyPlacesService(
    OverpassNearbyPlacesService(),
  );

  Future<List<NearbyPlace>> food(GeoPoint around);
}

/// OpenStreetMap through the Overpass API. Only a position rounded to about a
/// kilometre is sent; distances are worked out on the phone from the real one.
///
/// The public Overpass servers are shared and ask for light use: fine for a
/// template, but check their fair-use policy (or self-host) before launch. The
/// data is © OpenStreetMap contributors (ODbL), so the screen credits it.
class OverpassNearbyPlacesService implements NearbyPlacesService {
  OverpassNearbyPlacesService({http.Client? client, this.radiusMetres = 2000})
    : _client = client ?? http.Client();

  final http.Client _client;
  final int radiusMetres;

  static const endpoint = 'https://overpass-api.de/api/interpreter';

  @override
  Future<List<NearbyPlace>> food(GeoPoint around) async {
    final c = around.rounded(2);
    final query =
        '[out:json][timeout:12];'
        '('
        'node["amenity"~"^(restaurant|cafe)\$"]["name"](around:$radiusMetres,${c.lat},${c.lng});'
        'way["amenity"~"^(restaurant|cafe)\$"]["name"](around:$radiusMetres,${c.lat},${c.lng});'
        ');out center 80;';
    final res = await _client
        .post(
          Uri.parse(endpoint),
          headers: {'User-Agent': 'LuxSavCompanion/1.0'},
          body: {'data': query},
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw http.ClientException('Overpass answered ${res.statusCode}');
    }
    return parse(jsonDecode(utf8.decode(res.bodyBytes)), around);
  }

  /// Turns an Overpass answer into places, nearest first, at most [limit].
  static List<NearbyPlace> parse(
    Map<String, dynamic> json,
    GeoPoint from, {
    int limit = 12,
  }) {
    final seen = <String>{};
    final out = <NearbyPlace>[];
    for (final e in (json['elements'] as List? ?? const [])) {
      final m = e as Map<String, dynamic>;
      final tags = (m['tags'] as Map?)?.cast<String, dynamic>() ?? const {};
      final name = (tags['name'] as String?)?.trim();
      if (name == null || name.isEmpty) continue;
      final lat = (m['lat'] ?? (m['center'] as Map?)?['lat']) as num?;
      final lng = (m['lon'] ?? (m['center'] as Map?)?['lon']) as num?;
      if (lat == null || lng == null) continue;
      // One entry per name and street corner: OSM often maps a place twice.
      if (!seen.add('${name.toLowerCase()}|${lat.toStringAsFixed(3)}')) {
        continue;
      }
      final at = GeoPoint(lat.toDouble(), lng.toDouble());
      out.add(
        NearbyPlace(
          id: '${m['type']}/${m['id']}',
          name: name,
          kind: tags['amenity'] == 'cafe'
              ? PlaceKind.cafe
              : PlaceKind.restaurant,
          location: at,
          distanceKm: from.distanceKm(at),
          cuisine: _cuisine(tags['cuisine'] as String?),
        ),
      );
    }
    out.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return out.take(limit).toList();
  }

  /// "italian;pizza" becomes "Italian".
  static String? _cuisine(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final first = raw.split(RegExp(r'[;,]')).first.trim().replaceAll('_', ' ');
    if (first.isEmpty) return null;
    return first[0].toUpperCase() + first.substring(1);
  }
}

/// Remembers an answer for 30 minutes, and falls back to an older one (up to
/// a day) when the network fails.
class CachedNearbyPlacesService implements NearbyPlacesService {
  CachedNearbyPlacesService(
    this._inner, {
    this.fresh = const Duration(minutes: 30),
    this.stale = const Duration(hours: 24),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final NearbyPlacesService _inner;
  final Duration fresh;
  final Duration stale;
  final DateTime Function() _clock;
  final _memory = <String, (DateTime, List<NearbyPlace>)>{};

  @override
  Future<List<NearbyPlace>> food(GeoPoint around) async {
    final c = around.rounded(2);
    final key = '${c.lat},${c.lng}';
    final hit = _memory[key];
    final now = _clock();
    if (hit != null && now.difference(hit.$1) < fresh) return hit.$2;
    try {
      final places = await _inner.food(around);
      _memory[key] = (now, places);
      return places;
    } catch (_) {
      if (hit != null && now.difference(hit.$1) < stale) return hit.$2;
      rethrow;
    }
  }
}
