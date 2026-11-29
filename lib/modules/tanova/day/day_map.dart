import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:luxsav_companion/config/app_config.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:url_launcher/url_launcher.dart';

/// Which stop is highlighted, shared by the map and the list so tapping one
/// moves the other.
class DayMapFocus extends ValueNotifier<String?> {
  DayMapFocus() : super(null);
}

/// The day on OpenStreetMap, in black and white to match Tanova: black
/// numbered markers, a dashed route, and a ringed dot for the traveller.
///
/// Tiles come from the public OpenStreetMap server, which is fine for a
/// template but not for launch traffic: see the licences note in the plan.
class DayMap extends StatefulWidget {
  const DayMap({
    super.key,
    required this.stops,
    required this.focus,
    this.me,
    this.centre,
    this.height = 260,
  });

  final List<DayStop> stops;
  final DayMapFocus focus;

  /// The traveller, when their location is known (and only on the phone).
  final GeoPoint? me;

  /// Where to look when no stop has a position: the middle of town.
  final GeoPoint? centre;
  final double height;

  /// Tests turn the tiles off; nothing there can reach the network.
  static bool tilesEnabled = true;

  @override
  State<DayMap> createState() => _DayMapState();
}

class _DayMapState extends State<DayMap> {
  final _map = MapController();

  LatLng _ll(GeoPoint p) => LatLng(p.lat, p.lng);

  /// Stops that have a position, with their number in the whole day.
  List<(int, DayStop, LatLng)> get _located => [
    for (var i = 0; i < widget.stops.length; i++)
      if (widget.stops[i].item.service.location case final p?)
        (i + 1, widget.stops[i], _ll(p)),
  ];

  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(DayMap old) {
    super.didUpdateWidget(old);
    if (old.focus != widget.focus) {
      old.focus.removeListener(_onFocus);
      widget.focus.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.focus.removeListener(_onFocus);
    _map.dispose();
    super.dispose();
  }

  void _onFocus() {
    final id = widget.focus.value;
    for (final (_, s, at) in _located) {
      if (s.item.id == id) {
        try {
          _map.move(at, _map.camera.zoom.clamp(13, 17));
        } catch (_) {
          // The map isn't ready yet: the camera fit will show it.
        }
      }
    }
    if (mounted) setState(() {});
  }

  /// Turns the tiles grey (and inverts them in the dark theme).
  ColorFilter _tone(bool dark) => dark
      ? const ColorFilter.matrix([
          -0.2126, -0.7152, -0.0722, 0, 255, //
          -0.2126, -0.7152, -0.0722, 0, 255,
          -0.2126, -0.7152, -0.0722, 0, 255,
          0, 0, 0, 1, 0,
        ])
      : const ColorFilter.matrix([
          0.2126, 0.7152, 0.0722, 0, 0, //
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0, 0, 0, 1, 0,
        ]);

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final located = _located;
    final points = [for (final (_, _, at) in located) at];
    final me = widget.me;
    final centre = widget.centre ?? me;
    if (points.isEmpty && centre == null) return const SizedBox.shrink();

    final camera = points.length >= 2
        ? CameraFit.coordinates(
            coordinates: [...points, if (me != null) _ll(me)],
            padding: const EdgeInsets.fromLTRB(48, 48, 48, 56),
            maxZoom: 16,
          )
        : null;
    final start = points.isNotEmpty ? points.first : _ll(centre!);

    return Semantics(
      container: true,
      label: Loc.alized.dp_map_label(widget.stops.length),
      child: SizedBox(
        height: widget.height,
        child: ExcludeSemantics(
          child: FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: start,
              initialZoom: 14,
              initialCameraFit: camera,
              // The map's size is only known once it is laid out: fit again
              // then, so every pin is in view.
              onMapReady: () {
                if (camera != null) _map.fitCamera(camera);
              },
              minZoom: 3,
              maxZoom: 18,
              backgroundColor: b.fill,
              interactionOptions: const InteractionOptions(
                flags:
                    InteractiveFlag.drag |
                    InteractiveFlag.pinchZoom |
                    InteractiveFlag.doubleTapZoom,
              ),
            ),
            children: [
              if (DayMap.tilesEnabled)
                ColorFiltered(
                  colorFilter: _tone(dark),
                  child: TileLayer(
                    urlTemplate: AppConfig.mapTiles,
                    userAgentPackageName: 'com.tsoka',
                    maxNativeZoom: 19,
                  ),
                ),
              if (points.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: points,
                      strokeWidth: 3,
                      color: b.text,
                      pattern: StrokePattern.dashed(segments: const [7, 6]),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (me != null)
                    Marker(
                      point: _ll(me),
                      width: 22,
                      height: 22,
                      child: Container(
                        decoration: BoxDecoration(
                          color: b.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: b.text, width: 4),
                        ),
                      ),
                    ),
                  for (final (n, stop, at) in located)
                    Marker(
                      point: at,
                      width: 36,
                      height: 36,
                      child: _Pin(
                        number: n,
                        selected: widget.focus.value == stop.item.id,
                        onTap: () => widget.focus.value = stop.item.id,
                      ),
                    ),
                ],
              ),
              RichAttributionWidget(
                alignment: AttributionAlignment.bottomLeft,
                showFlutterMapAttribution: false,
                attributions: [
                  TextSourceAttribution(
                    AppConfig.mapAttribution,
                    onTap: () => launchUrl(
                      Uri.parse('https://www.openstreetmap.org/copyright'),
                    ).catchError((_) => false),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({
    required this.number,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: b.ink,
          shape: BoxShape.circle,
          border: Border.all(color: b.onInk, width: selected ? 3 : 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          '$number',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: selected ? 15 : 13,
            fontWeight: FontWeight.w600,
            color: b.onInk,
          ),
        ),
      ),
    );
  }
}
