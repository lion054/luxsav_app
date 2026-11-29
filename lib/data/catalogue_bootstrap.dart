import 'dart:async';

import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';

/// Where the catalogue came from at launch.
enum CatalogueSource {
  /// No server configured: the bundled sample data (design builds and tests).
  design,

  /// The copy kept from the last launch; a fresh one is being fetched.
  cache,

  /// Just fetched from the portal (the first launch, or after a reset).
  network,

  /// There is nothing saved and the portal can't be reached.
  unavailable,
}

/// Loads the catalogue when the app starts: from the portal, never from the
/// bundled sample data. The last good copy is kept on the phone, so every
/// launch after the first opens straight away, even with no signal.
class CatalogueBootstrap {
  CatalogueBootstrap._();

  static Future<CatalogueSource> start() async {
    if (!TsokaTripService.isLive) {
      await Catalogue.load();
      return CatalogueSource.design;
    }

    final cached = await PortalCatalogueService.readCache();
    if (cached != null) {
      try {
        Catalogue.usePortal(PortalParser.parse(cached));
        unawaited(refresh(current: cached));
        return CatalogueSource.cache;
      } catch (_) {
        // A saved copy that no longer makes sense: fetch a fresh one below.
      }
    }

    try {
      final fresh = await PortalCatalogueService.fetch();
      Catalogue.usePortal(PortalParser.parse(fresh));
      await PortalCatalogueService.writeCache(fresh);
      return CatalogueSource.network;
    } on PortalUnavailable {
      return CatalogueSource.unavailable;
    } catch (_) {
      return CatalogueSource.unavailable;
    }
  }

  /// Fetches the portal's current catalogue and, if it says something new,
  /// keeps it and swaps it in. Silent on failure: the app keeps what it has.
  /// Returns whether anything changed.
  static Future<bool> refresh({PortalSnapshot? current}) async {
    try {
      final fresh = await PortalCatalogueService.fetch();
      if (current != null && fresh.sameContentAs(current)) return false;
      Catalogue.usePortal(PortalParser.parse(fresh));
      await PortalCatalogueService.writeCache(fresh);
      return true;
    } catch (_) {
      return false;
    }
  }
}
