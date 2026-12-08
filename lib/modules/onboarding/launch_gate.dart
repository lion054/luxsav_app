import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/localfiles.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/modules/startup/catalogue_gate.dart';
import 'package:luxsav_companion/modules/onboarding/luxsav_intro_screen.dart';

/// The first thing after the native splash: the LuxSav mark rises into
/// place and a gold line draws out beneath it, then straight into the app
/// for anyone who has been here before, or to the welcome screen on a first
/// run. It never waits for a tap.
class LaunchGate extends StatefulWidget {
  const LaunchGate({super.key});

  /// How long the mark takes to settle.
  static const reveal = Duration(milliseconds: 1000);

  /// How long the mark shows before the app opens.
  static const hold = Duration(milliseconds: 1300);

  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final _reveal = AnimationController(
    vsync: this,
    duration: LaunchGate.reveal,
  );

  /// The mark fades up and settles; the line follows it.
  late final _mark = CurvedAnimation(
    parent: _reveal,
    curve: const Interval(0, 0.62, curve: Curves.easeOutCubic),
  );
  late final _line = CurvedAnimation(
    parent: _reveal,
    curve: const Interval(0.42, 1, curve: Curves.easeInOutCubic),
  );

  @override
  void initState() {
    super.initState();
    _timer = Timer(LaunchGate.hold, _go);
    _reveal.forward();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _mark.dispose();
    _line.dispose();
    _reveal.dispose();
    super.dispose();
  }

  void _go() {
    if (!mounted) return;
    final done = Get.find<AccountController>().onboardingDone;
    Get.offAll(
      () => done ? const CatalogueGate() : const LuxSavIntroScreen(),
      transition: Transition.fadeIn,
    );
  }

  @override
  Widget build(BuildContext context) {
    // With motion turned down on the phone, the mark is simply there.
    final still = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: LuxColors.green,
      body: Center(
        child: AnimatedBuilder(
          animation: _reveal,
          builder: (_, logo) {
            final m = still ? 1.0 : _mark.value;
            final l = still ? 1.0 : _line.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: m,
                  child: Transform.translate(
                    offset: Offset(0, 16 * (1 - m)),
                    child: Transform.scale(scale: 0.94 + 0.06 * m, child: logo),
                  ),
                ),
                const SizedBox(height: 20),
                // Drawn out from the centre.
                SizedBox(
                  width: 96 * l,
                  height: 1,
                  child: const ColoredBox(color: LuxColors.gold),
                ),
              ],
            );
          },
          child: Image.asset(
            Localfiles.logoWhite,
            width: 220,
            semanticLabel: 'LuxSav',
          ),
        ),
      ),
    );
  }
}
