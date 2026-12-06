import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/models/voucher.dart';
import 'package:luxsav_companion/services/wallet_pass_service.dart';

/// Which vouchers are in the phone's wallet, and adding them.
class WalletController extends GetxController {
  Set<String> _added = {};
  bool loaded = false;

  /// The wallets this phone has: Google on Android, Apple on iOS. Anywhere
  /// else (the web, a desktop preview) both show, so the design can be seen.
  /// None until passes really reach a wallet ([WalletPassService.live]).
  /// Tests and screenshots may pretend to be Android or an iPhone.
  static TargetPlatform? platform;

  static List<WalletTarget> get targets => !WalletPassService.current.live
      ? const []
      : [
          for (final t in switch (platform ?? defaultTargetPlatform) {
            TargetPlatform.android => const [WalletTarget.google],
            TargetPlatform.iOS => const [WalletTarget.apple],
            _ => const [WalletTarget.google, WalletTarget.apple],
          })
            if (WalletPassService.current.supports(t)) t,
        ];

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    _added = await WalletPassService.current.added();
    loaded = true;
    update();
  }

  bool isAdded(String reference, WalletTarget t) =>
      _added.contains(WalletPassService.key(t, reference));

  /// True when every voucher of the trip is in this wallet.
  bool allAdded(TripPlan plan, WalletTarget t) =>
      Voucher.of(plan).every((v) => isAdded(v.reference, t));

  Future<WalletResult> add(Voucher v, TripPlan? plan, WalletTarget t) async {
    final r = await WalletPassService.current.add(v, plan, t);
    if (r != WalletResult.failed) {
      _added.add(WalletPassService.key(t, v.reference));
      update();
    }
    return r;
  }

  Future<WalletResult> addAll(TripPlan plan, WalletTarget t) async {
    var result = WalletResult.added;
    for (final v in Voucher.of(plan)) {
      if (isAdded(v.reference, t)) continue;
      final r = await add(v, plan, t);
      if (r == WalletResult.failed) return r;
      if (r == WalletResult.preview) result = r;
    }
    return result;
  }
}
