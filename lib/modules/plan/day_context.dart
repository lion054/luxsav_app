import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/modules/tanova/day/day_map.dart';
import 'package:luxsav_companion/services/weather_service.dart';

/// What the plan editor needs to show a plan as a day out: the weather for
/// rain warnings, where the traveller is, and which stop the map and the list
/// are pointing at. Null for ordinary trips.
class DayContext {
  DayContext({this.weather, this.placeNow, this.me});

  final WeatherSnapshot? weather;

  /// The place's wall-clock time when the day was built.
  final DateTime? placeNow;
  final GeoPoint? me;
  final DayMapFocus focus = DayMapFocus();
}
