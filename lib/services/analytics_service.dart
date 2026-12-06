import 'package:luxsav_companion/services/customer_api.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';

/// Google Analytics for the app (Firebase project "luxsavcom", app id com.tsoka), in the same
/// Analytics property as luxsav.com.
///
/// It records which screens are opened and the moments that matter to LuxSav, with Google's
/// recommended event names so Analytics' own reports (funnels, monetisation) work: signing up and in,
/// searching, viewing and saving a listing, sharing, starting to pay, and paying. Never anything
/// typed except a search, and never a guest's name, email, phone or booking reference: a paid booking
/// is reported by its value and an anonymous id. If Firebase cannot start (no network, a build without
/// the config files) the app carries on without analytics, and every call here does nothing.
class AnalyticsService {
  AnalyticsService._();

  static FirebaseAnalytics? _fa;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      _fa = FirebaseAnalytics.instance;
      await _fa!.setAnalyticsCollectionEnabled(true);
    } catch (e) {
      _fa = null;
      debugPrint('analytics: $e');
    }
  }

  static Future<void> _log(
    Future<void> Function(FirebaseAnalytics fa) send,
  ) async {
    final fa = _fa;
    if (fa == null) return;
    try {
      await send(fa);
    } catch (e) {
      debugPrint('analytics: $e');
    }
  }

  /// A new account. [method]: email · phone · google · apple.
  static Future<void> signUp(String method) =>
      _log((fa) => fa.logSignUp(signUpMethod: method));

  /// Signed in to an existing account (or a new one by Google/Apple/phone).
  static Future<void> login(String method) =>
      _log((fa) => fa.logLogin(loginMethod: method));

  static Future<void> search(String term) {
    final t = term.trim();
    if (t.length < 2) return Future.value();
    return _log(
      (fa) =>
          fa.logSearch(searchTerm: t.length > 100 ? t.substring(0, 100) : t),
    );
  }

  static AnalyticsEventItem _item(
    String id,
    String name,
    String category, {
    double? price,
  }) => AnalyticsEventItem(
    itemId: id,
    itemName: name,
    itemCategory: category,
    price: price,
  );

  /// A listing was opened.
  static Future<void> viewItem(
    String id,
    String name,
    String category, {
    double? price,
    String? currency,
  }) => _log(
    (fa) => fa.logViewItem(
      currency: price == null ? null : currency,
      value: price,
      items: [_item(id, name, category, price: price)],
    ),
  );

  /// A listing was hearted.
  static Future<void> addToWishlist(String id, String name, String category) =>
      _log((fa) => fa.logAddToWishlist(items: [_item(id, name, category)]));

  /// A trip or a listing was shared. [method]: link · pdf · text · code.
  static Future<void> share(String contentType, String id, String method) =>
      _log(
        (fa) =>
            fa.logShare(contentType: contentType, itemId: id, method: method),
      );

  /// [bookings] as Analytics items (the listing, never the booking code).
  static List<
    ({String id, String name, String category, double total, String currency})
  >
  itemsOf(List<PortalBooking> bookings) => [
    for (final b in bookings)
      (
        id: '${b.serviceType}-${b.serviceId}',
        name: b.title,
        category: b.serviceType,
        total: b.total,
        currency: b.currency,
      ),
  ];

  /// The same id for the same bookings every time (so a purchase reported twice counts once), from
  /// which the booking codes cannot be read back.
  static String anonymousId(Iterable<String> codes) {
    // Built from 32-bit halves so the web build compiles; on a phone these
    // are exactly 0xcbf29ce484222325 and 0x7fffffffffffffff.
    const mask = (0x7fffffff << 32) | 0xffffffff;
    var h = (0xcbf29ce4 << 32) | 0x84222325;
    for (final c in (codes.toList()..sort()).join(',').codeUnits) {
      h = ((h ^ c) * 0x100000001b3) & mask;
    }
    return 'lx${h.toRadixString(36)}';
  }

  /// Bookings made on Tanova and the payment page opened for them.
  static Future<void> beginCheckout(
    List<
      ({String id, String name, String category, double total, String currency})
    >
    items,
  ) {
    if (items.isEmpty) return Future.value();
    return _log(
      (fa) => fa.logBeginCheckout(
        currency: items.first.currency,
        value: items.fold<double>(0, (v, i) => v + i.total),
        items: [
          for (final i in items)
            _item(i.id, i.name, i.category, price: i.total),
        ],
      ),
    );
  }

  /// Tanova confirmed the payment. [transactionId] is anonymous (never the booking code).
  static Future<void> purchase(
    String transactionId,
    List<
      ({String id, String name, String category, double total, String currency})
    >
    items,
  ) {
    if (items.isEmpty) return Future.value();
    return _log(
      (fa) => fa.logPurchase(
        transactionId: transactionId,
        currency: items.first.currency,
        value: items.fold<double>(0, (v, i) => v + i.total),
        items: [
          for (final i in items)
            _item(i.id, i.name, i.category, price: i.total),
        ],
      ),
    );
  }

  /// Sends a screen view each time a screen is opened. Empty when analytics did not start.
  static List<NavigatorObserver> get observers {
    final fa = _fa;
    return fa == null ? const [] : [FirebaseAnalyticsObserver(analytics: fa)];
  }
}
