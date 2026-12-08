import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What Tanova builds: a trip (one or more days somewhere) or a day (a day
/// trip, or Plan my day).
enum PlanKind { trip, day }

/// The free plans: [perWeek] of each kind in any seven days. Kept on the
/// phone; a plan counts once it has been built.
class PlanQuota {
  PlanQuota._(this._prefs);

  static const perWeek = 7;
  static const window = Duration(days: 7);

  final SharedPreferences _prefs;

  static Future<PlanQuota> load() async =>
      PlanQuota._(await SharedPreferences.getInstance());

  static String _key(PlanKind k) => 'club_plans_${k.name}';

  /// When each plan of [kind] in the last seven days was built, oldest first.
  List<DateTime> uses(PlanKind kind, [DateTime? now]) {
    final since = (now ?? DateTime.now()).subtract(window);
    return [
      for (final s in _prefs.getStringList(_key(kind)) ?? const <String>[])
        if (DateTime.tryParse(s) case final t? when t.isAfter(since)) t,
    ]..sort();
  }

  int left(PlanKind kind, [DateTime? now]) =>
      (perWeek - uses(kind, now).length).clamp(0, perWeek);

  /// When the next free plan comes back, once all of them are used.
  DateTime? nextFree(PlanKind kind, [DateTime? now]) {
    final u = uses(kind, now);
    if (u.length < perWeek) return null;
    return u[u.length - perWeek].add(window);
  }

  Future<void> record(PlanKind kind, [DateTime? now]) async {
    final t = now ?? DateTime.now();
    final kept = [...uses(kind, t), t];
    await _prefs.setStringList(_key(kind), [
      for (final d in kept) d.toIso8601String(),
    ]);
  }
}

/// The subscription as the store offers it: [price] is the store's own text,
/// in the traveller's currency ("US$1.99"); the app never makes one up.
class ClubProduct {
  const ClubProduct({required this.id, required this.price, this.raw});
  final String id;
  final String price;
  final Object? raw;
}

enum ClubPurchaseStatus { pending, purchased, restored, canceled, error }

/// One purchase the store reports.
class ClubPurchase {
  const ClubPurchase({
    required this.status,
    required this.productId,
    this.transactionId,
    this.verification = '',
    this.platform = '',
    this.date,
    this.needsCompleting = false,
    this.error,
    this.raw,
  });

  final ClubPurchaseStatus status;
  final String productId;
  final String? transactionId;

  /// What the store gives the server to check (a purchase token on Google
  /// Play, the receipt on the App Store).
  final String verification;

  /// `google_play` or `app_store`.
  final String platform;
  final DateTime? date;
  final bool needsCompleting;
  final String? error;
  final Object? raw;

  bool get owned =>
      status == ClubPurchaseStatus.purchased ||
      status == ClubPurchaseStatus.restored;

  Map<String, dynamic> toJson() => {
    'platform': platform,
    'product_id': productId,
    if (transactionId != null) 'transaction_id': transactionId,
    'verification': verification,
    if (date != null) 'purchased_at': date!.toUtc().toIso8601String(),
    'restored': status == ClubPurchaseStatus.restored,
  };
}

/// Google Play or the App Store, behind one face so the club can be tested
/// without either.
abstract class ClubStore {
  Future<ClubProduct?> product(String id);
  Stream<List<ClubPurchase>> get purchases;
  Future<bool> buy(ClubProduct product);
  Future<void> restore();
  Future<void> complete(ClubPurchase purchase);
}

/// No store here (the web, a desktop, tests): nothing to buy.
class NoClubStore implements ClubStore {
  @override
  Future<ClubProduct?> product(String id) async => null;
  @override
  Stream<List<ClubPurchase>> get purchases => const Stream.empty();
  @override
  Future<bool> buy(ClubProduct product) async => false;
  @override
  Future<void> restore() async {}
  @override
  Future<void> complete(ClubPurchase purchase) async {}
}

/// The phone's store, through Flutter's in_app_purchase.
class PhoneClubStore implements ClubStore {
  final _iap = InAppPurchase.instance;

  static String get _platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'app_store' : 'google_play';

  @override
  Future<ClubProduct?> product(String id) async {
    if (!await _iap.isAvailable()) return null;
    final r = await _iap.queryProductDetails({id});
    final p = r.productDetails.where((d) => d.id == id).firstOrNull;
    return p == null ? null : ClubProduct(id: p.id, price: p.price, raw: p);
  }

  @override
  Stream<List<ClubPurchase>> get purchases => _iap.purchaseStream.map(
    (list) => [
      for (final p in list)
        ClubPurchase(
          status: switch (p.status) {
            PurchaseStatus.pending => ClubPurchaseStatus.pending,
            PurchaseStatus.purchased => ClubPurchaseStatus.purchased,
            PurchaseStatus.restored => ClubPurchaseStatus.restored,
            PurchaseStatus.canceled => ClubPurchaseStatus.canceled,
            PurchaseStatus.error => ClubPurchaseStatus.error,
          },
          productId: p.productID,
          transactionId: p.purchaseID,
          verification: p.verificationData.serverVerificationData,
          platform: _platform,
          date: switch (int.tryParse(p.transactionDate ?? '')) {
            final ms? => DateTime.fromMillisecondsSinceEpoch(ms),
            null => null,
          },
          needsCompleting: p.pendingCompletePurchase,
          error: p.error?.message,
          raw: p,
        ),
    ],
  );

  @override
  Future<bool> buy(ClubProduct product) {
    final details = product.raw;
    if (details is! ProductDetails) return Future.value(false);
    // A subscription is bought as a non-consumable: it is owned, not used up.
    return _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  @override
  Future<void> complete(ClubPurchase purchase) async {
    final raw = purchase.raw;
    if (raw is PurchaseDetails) await _iap.completePurchase(raw);
  }
}

/// #LuxuryClub: unlimited trip and day plans for a small yearly
/// subscription, bought in Google Play or the App Store. Everyone else gets
/// [PlanQuota.perWeek] of each a week.
///
/// The store says who has paid; the phone remembers it so the club works
/// offline; a signed-in account keeps it with LuxSav, whose answer (checked
/// with the store when LuxSav can) wins.
class LuxuryClubController extends GetxController {
  LuxuryClubController(this.store, this.quota, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const productId = 'luxury_club_yearly';
  static const _untilKey = 'club_member_until';
  static const _pendingKey = 'club_pending_purchase';

  final ClubStore store;
  final PlanQuota quota;
  final DateTime Function() _clock;

  DateTime? memberUntil;
  ClubProduct? product;

  /// A purchase is under way (the store's sheet is open, or it is pending).
  bool busy = false;

  /// What went wrong last, for the sheet to say.
  String? error;

  StreamSubscription<List<ClubPurchase>>? _sub;
  String? _token;

  static LuxuryClubController? get maybe =>
      Get.isRegistered<LuxuryClubController>()
      ? Get.find<LuxuryClubController>()
      : null;

  /// The club on this phone: the real store on Android and iOS.
  static Future<LuxuryClubController> init() =>
      start(_onPhone ? PhoneClubStore() : NoClubStore());

  /// A real Android or iOS phone: not the web, a desktop, or a test run
  /// (which says it is Android but has no Play Store to talk to).
  static bool get _onPhone =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) &&
      !Platform.environment.containsKey('FLUTTER_TEST');

  static Future<LuxuryClubController> start(
    ClubStore store, {
    DateTime Function()? clock,
  }) async {
    final c = LuxuryClubController(store, await PlanQuota.load(), clock: clock);
    c.memberUntil = DateTime.tryParse(
      c.quota._prefs.getString(_untilKey) ?? '',
    );
    c._sub = store.purchases.listen(c._onPurchases);
    unawaited(c.loadProduct());
    if (Get.isRegistered<AccountController>()) {
      final token = Get.find<AccountController>().token;
      if (token != null) unawaited(c.attach(token));
    }
    return c;
  }

  DateTime get now => _clock();

  bool get isMember => memberUntil?.isAfter(now) ?? false;

  bool canPlan(PlanKind kind) => isMember || quota.left(kind, now) > 0;

  int left(PlanKind kind) => quota.left(kind, now);

  DateTime? nextFree(PlanKind kind) => quota.nextFree(kind, now);

  /// Counts a plan just built. Members' plans are not counted.
  Future<void> recordPlan(PlanKind kind) async {
    if (isMember) return;
    await quota.record(kind, now);
    update();
  }

  Future<void> loadProduct() async {
    try {
      product = await store.product(productId);
    } catch (_) {
      product = null;
    }
    update();
  }

  Future<void> join() async {
    error = null;
    final p = product ?? (await _retryProduct());
    if (p == null) {
      error = 'unavailable';
      update();
      return;
    }
    busy = true;
    update();
    try {
      final started = await store.buy(p);
      if (!started) busy = false;
    } catch (e) {
      busy = false;
      error = 'failed';
    }
    update();
  }

  Future<ClubProduct?> _retryProduct() async {
    await loadProduct();
    return product;
  }

  Future<void> restore() async {
    error = null;
    busy = true;
    update();
    try {
      await store.restore();
    } catch (_) {
      error = 'failed';
    }
    busy = false;
    update();
  }

  Future<void> _onPurchases(List<ClubPurchase> list) async {
    for (final p in list) {
      if (p.productId != productId) continue;
      switch (p.status) {
        case ClubPurchaseStatus.pending:
          busy = true;
        case ClubPurchaseStatus.canceled:
          busy = false;
        case ClubPurchaseStatus.error:
          busy = false;
          error = 'failed';
        case ClubPurchaseStatus.purchased:
        case ClubPurchaseStatus.restored:
          busy = false;
          await _grant(p);
      }
      if (p.needsCompleting) {
        try {
          await store.complete(p);
        } catch (_) {}
      }
    }
    update();
  }

  /// A year from the day it was paid. Google Play only restores what is
  /// still active, so a restored Play purchase holds for at least a week
  /// until LuxSav has checked it.
  Future<void> _grant(ClubPurchase p) async {
    final paid = p.date ?? now;
    var until = DateTime(paid.year + 1, paid.month, paid.day, paid.hour);
    if (p.status == ClubPurchaseStatus.restored &&
        p.platform == 'google_play') {
      final week = now.add(const Duration(days: 7));
      if (until.isBefore(week)) until = week;
    }
    await _setUntil(until, keepLater: true);
    final payload = p.toJson();
    if (_token != null) {
      await _send(payload);
    } else {
      await quota._prefs.setString(_pendingKey, jsonEncode(payload));
    }
  }

  Future<void> _setUntil(DateTime? until, {bool keepLater = false}) async {
    if (keepLater &&
        until != null &&
        memberUntil != null &&
        memberUntil!.isAfter(until)) {
      return;
    }
    memberUntil = until;
    if (until == null) {
      await quota._prefs.remove(_untilKey);
    } else {
      await quota._prefs.setString(_untilKey, until.toIso8601String());
    }
    update();
  }

  /// Signed in: the account learns of a purchase made before, and says what
  /// it knows (a club joined on another phone counts here too).
  Future<void> attach(String token) async {
    _token = token;
    final pending = quota._prefs.getString(_pendingKey);
    if (pending != null) {
      final ok = await _send(jsonDecode(pending) as Map<String, dynamic>);
      if (ok) await quota._prefs.remove(_pendingKey);
    }
    try {
      _apply(await CustomerApi.club(token));
    } catch (_) {}
  }

  void detach() => _token = null;

  Future<bool> _send(Map<String, dynamic> payload) async {
    final t = _token;
    if (t == null) return false;
    try {
      _apply(await CustomerApi.clubJoin(t, payload));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// LuxSav's answer. A membership it has checked with the store is the
  /// truth either way; one it could not check only ever adds time.
  void _apply(Map<String, dynamic> club) {
    final until = DateTime.tryParse('${club['expires_at'] ?? ''}')?.toLocal();
    final verified = club['verified'] == true;
    if (verified) {
      unawaited(_setUntil(until));
    } else if (until != null) {
      unawaited(_setUntil(until, keepLater: true));
    }
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}
