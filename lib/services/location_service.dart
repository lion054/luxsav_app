import 'package:geolocator/geolocator.dart';
import 'package:luxsav_companion/models/geo.dart';

enum LocationStatus {
  /// Permission given and location on.
  granted,

  /// Not asked yet, or asked and refused this time.
  denied,

  /// Refused for good: only the phone's settings can change it.
  deniedForever,

  /// The phone's location switch is off.
  serviceOff,
}

class LocationFix {
  const LocationFix(this.status, [this.point]);

  final LocationStatus status;
  final GeoPoint? point;
}

/// Where the traveller is. Only approximate location is needed (a city), and it
/// is used on the phone: only coordinates rounded to about 1 km ever leave it.
abstract class LocationService {
  static LocationService current = GeolocatorLocationService();

  /// The permission as it stands, without asking.
  Future<LocationStatus> status();

  /// The current position. With [ask], shows the system permission prompt if
  /// it has not been answered yet.
  Future<LocationFix> locate({bool ask = false});
}

class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationStatus> status() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationStatus.serviceOff;
    }
    return _map(await Geolocator.checkPermission());
  }

  LocationStatus _map(LocationPermission p) => switch (p) {
    LocationPermission.always ||
    LocationPermission.whileInUse => LocationStatus.granted,
    LocationPermission.deniedForever => LocationStatus.deniedForever,
    _ => LocationStatus.denied,
  };

  @override
  Future<LocationFix> locate({bool ask = false}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationFix(LocationStatus.serviceOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && ask) {
        permission = await Geolocator.requestPermission();
      }
      final status = _map(permission);
      if (status != LocationStatus.granted) return LocationFix(status);

      // Low accuracy is plenty for a city and is quick and kind to the battery.
      Position? position = await Geolocator.getLastKnownPosition();
      position ??= await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return LocationFix(
        LocationStatus.granted,
        GeoPoint(position.latitude, position.longitude),
      );
    } catch (_) {
      // A timeout or a platform hiccup: treat as "no fix", not as a crash.
      return const LocationFix(LocationStatus.denied);
    }
  }
}
