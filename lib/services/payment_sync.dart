import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';

/// Keeps trips that wait for their money (a bank transfer, or "pay later") in
/// step with the portal: checked once the app is ready, whenever it comes back
/// to the front, when a notification from LuxSav arrives, and when Trips opens.
/// A trip turns booked by itself once LuxSav has the payment.
class PaymentSync with WidgetsBindingObserver {
  PaymentSync._();

  static final PaymentSync _instance = PaymentSync._();
  static bool _started = false;
  static Future<int>? _running;

  /// Listens for the app coming back to the front. Safe to call again.
  static void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(_instance);
    unawaited(now());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(now());
  }

  /// Checks now (joins a check already under way). How many trips changed.
  static Future<int> now() {
    if (!Get.isRegistered<PlansController>() ||
        !Get.isRegistered<AccountController>()) {
      return Future.value(0);
    }
    final token = Get.find<AccountController>().token;
    if (token == null) return Future.value(0);
    return _running ??= Get.find<PlansController>()
        .syncPayments(token)
        .whenComplete(() => _running = null);
  }
}
