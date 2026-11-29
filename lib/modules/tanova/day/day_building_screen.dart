import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/modules/tanova/day/day_options_screen.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/tsoka_planner_service.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';

/// The pause while Tanova builds the day: the brush stroke draws itself and one
/// line says what is happening. Short: it is only as long as it needs to be to
/// read, and skipped almost entirely when the phone asks for less motion.
class DayBuildingScreen extends StatelessWidget {
  const DayBuildingScreen({
    super.key,
    required this.request,
    this.whiteLabel = false,
  });

  final DayRequest request;
  final bool whiteLabel;

  @override
  Widget build(BuildContext context) => whiteLabel
      ? _DayBuilding(request: request, whiteLabel: true)
      : TanovaScope(child: _DayBuilding(request: request, whiteLabel: false));
}

class _DayBuilding extends StatefulWidget {
  const _DayBuilding({required this.request, required this.whiteLabel});

  final DayRequest request;
  final bool whiteLabel;

  @override
  State<_DayBuilding> createState() => _DayBuildingState();
}

class _DayBuildingState extends State<_DayBuilding> {
  int _line = 0;
  Timer? _lines;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final still = MediaQuery.disableAnimationsOf(context);
    final total = still ? 250 : 1500;
    if (!still) {
      _lines = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (mounted) setState(() => _line = (_line + 1) % 3);
      });
    }
    _build(Duration(milliseconds: total));
  }

  Future<void> _build(Duration wait) async {
    final near = Get.find<NearYouController>();
    final weather = near.weather;
    // Against the portal the portal plans the day; without one (design
    // builds and tests) it is planned here. The pause is at least [wait], so
    // a quick answer still reads as Tanova working.
    final planned = TsokaTripService.isLive
        ? TsokaPlannerService.dayPlan(widget.request, weather, near.placeNow)
        : Future<List<DayOption>?>.value(
            weather == null
                ? const <DayOption>[]
                : DayPlanner.build(widget.request, weather, near.placeNow),
          );
    final results = await Future.wait([planned, Future<void>.delayed(wait)]);
    final options = results.first as List<DayOption>?;
    if (!mounted) return;
    Get.off(
      () => DayOptionsScreen(
        request: widget.request,
        options: options ?? const [],
        failed: options == null,
        whiteLabel: widget.whiteLabel,
      ),
    );
  }

  @override
  void dispose() {
    _lines?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final city = widget.request.destination.name;
    final label = switch (_line) {
      0 => Loc.alized.dp_building_1(city),
      1 => Loc.alized.dp_building_2,
      _ => Loc.alized.dp_building_3,
    };
    return Scaffold(
      backgroundColor: context.brand.scaffold,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.whiteLabel) ...[
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: context.brand.primary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 22),
                  const PoweredByTanova(),
                ] else ...[
                  TanovaStrokeLoader(size: 96, label: label),
                  const SizedBox(height: 4),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
