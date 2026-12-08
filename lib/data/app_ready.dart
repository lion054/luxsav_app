import 'package:luxsav_companion/services/payment_sync.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/catalogue_bootstrap.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';

enum AppReadiness { loading, ready, unavailable }

/// Whether the parts of the app that need the catalogue can open yet.
///
/// The welcome screens, sign in and sign up need nothing from the portal, so
/// they open at once. Only the tabs wait, behind a `CatalogueGate`, while this
/// loads the catalogue (the saved copy first, then the portal) and starts the
/// controllers that read it. With nothing saved and no connection the gate
/// shows a retry screen instead of an empty app.
///
/// Until [begin] is called it reads as ready, which is what tests and design
/// builds that set the catalogue up by hand expect.
class AppReady {
  AppReady._();

  static final state = ValueNotifier<AppReadiness>(AppReadiness.ready);

  static Future<void>? _running;
  static bool _controllersStarted = false;

  /// Starts loading. Safe to call again: a load in progress is joined.
  static Future<void> begin() {
    if (_running != null) return _running!;
    state.value = AppReadiness.loading;
    return _running = _load().whenComplete(() => _running = null);
  }

  @visibleForTesting
  static void reset() {
    _running = null;
    _controllersStarted = false;
    state.value = AppReadiness.ready;
  }

  /// Tries again after [AppReadiness.unavailable].
  static Future<void> retry() => begin();

  static Future<void> _load() async {
    final source = await CatalogueBootstrap.start();
    if (source == CatalogueSource.unavailable) {
      state.value = AppReadiness.unavailable;
      return;
    }
    await Catalogue.restoreLiveServices();
    await SampleData.load();
    if (!_controllersStarted) {
      _controllersStarted = true;
      await Get.putAsync<SavedController>(
        SavedController.init,
        permanent: true,
      );
      await Get.putAsync<CurrencyController>(
        CurrencyController.init,
        permanent: true,
      );
      await Get.putAsync<PlansController>(
        PlansController.init,
        permanent: true,
      );
      await Get.putAsync<NotificationsController>(
        NotificationsController.init,
        permanent: true,
      );
      await Get.putAsync<TravellersController>(
        TravellersController.init,
        permanent: true,
      );
      await Get.putAsync<LuxuryClubController>(
        LuxuryClubController.init,
        permanent: true,
      );
    }
    state.value = AppReadiness.ready;
    // Trips waiting for a bank transfer or a later payment catch up.
    PaymentSync.start();
  }
}
