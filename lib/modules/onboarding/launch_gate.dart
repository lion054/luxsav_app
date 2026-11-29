import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/localfiles.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/modules/startup/catalogue_gate.dart';
import 'package:luxsav_companion/modules/onboarding/luxsav_intro_screen.dart';

/// The first thing after the native splash: the LuxSav mark for a moment, then
/// straight into the app for anyone who has been here before, or to the
/// welcome screen on a first run. It never waits for a tap.
class LaunchGate extends StatefulWidget {
  const LaunchGate({super.key});

  /// How long the mark shows.
  static const hold = Duration(milliseconds: 700);

  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(LaunchGate.hold, _go);
  }

  @override
  void dispose() {
    _timer?.cancel();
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: LuxColors.green,
    body: Center(
      child: Image.asset(
        Localfiles.logoWhite,
        width: 220,
        semanticLabel: 'LuxSav',
      ),
    ),
  );
}
