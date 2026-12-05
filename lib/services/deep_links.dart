import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/config/app_config.dart';
import 'package:luxsav_companion/data/app_ready.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';
import 'package:luxsav_companion/modules/trips/trip_import_screen.dart';
import 'package:luxsav_companion/services/payment_page.dart';

/// Every link that opens the app, wherever it came from:
/// * `luxsav://booking?…`: the payment page handing the traveller back;
/// * `https://luxsav.com/t#…` or `luxsav://trip/…`: a shared trip;
/// * `https://luxsav.com/s/<place>/<id>` or `luxsav://service/<place>/<id>`:
///   a shared listing.
///
/// A link that arrives before the app can show it (a cold start, still on the
/// welcome screens or loading the catalogue) waits, and opens as soon as the
/// tabs are up ([ready]).
class DeepLinks {
  DeepLinks._();

  static StreamSubscription<Uri>? _sub;
  static Uri? _pending;
  static bool _shellUp = false;

  /// Starts listening. Called once at start-up.
  static Future<void> start() async {
    final links = AppLinks();
    _sub ??= links.uriLinkStream.listen(handle, onError: (_) {});
  }

  /// The tabs are on screen: anything waiting opens now.
  static void ready() {
    _shellUp = true;
    final uri = _pending;
    _pending = null;
    if (uri != null) handle(uri);
  }

  /// Opens [uri]. Public so tests can hand one in.
  static void handle(Uri uri) {
    // Payment returns have their own listener and need no screen.
    if (uri.scheme == 'luxsav' && uri.host == 'booking') {
      PaymentPage.handle(uri);
      return;
    }
    final target = parse(uri);
    if (target == null) return;
    if (!_shellUp || AppReady.state.value != AppReadiness.ready) {
      _pending = uri;
      return;
    }
    switch (target) {
      case TripLink(:final code):
        TripImportScreen.openCode(code);
      case ServiceLink(:final id):
        final item = Catalogue.service(id);
        if (item != null) Get.to(() => ServiceDetailScreen(item: item));
    }
  }

  /// What [uri] points at, or null when it is not one of the app's links.
  @visibleForTesting
  static AppLink? parse(Uri uri) {
    final web =
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        (uri.host == AppConfig.linkHost ||
            uri.host == 'www.${AppConfig.linkHost}');
    final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (web &&
        segs.length == 1 &&
        segs.first == 't' &&
        uri.fragment.isNotEmpty) {
      return TripLink('https://${AppConfig.linkHost}/t#${uri.fragment}');
    }
    if (uri.scheme == 'luxsav' && uri.host == 'trip') {
      return TripLink(uri.toString());
    }
    final service = web && segs.length == 3 && segs.first == 's'
        ? segs.sublist(1)
        : uri.scheme == 'luxsav' && uri.host == 'service' && segs.length == 2
        ? segs
        : null;
    if (service != null && int.tryParse(service[0]) != null) {
      return ServiceLink(int.parse(service[0]), service[1]);
    }
    return null;
  }

  @visibleForTesting
  static void reset() {
    _pending = null;
    _shellUp = false;
  }
}

sealed class AppLink {
  const AppLink();
}

class TripLink extends AppLink {
  const TripLink(this.code);

  /// The link or code, as [TripShare.decode] reads it.
  final String code;
}

class ServiceLink extends AppLink {
  const ServiceLink(this.destinationId, this.id);

  final int destinationId;
  final String id;
}
