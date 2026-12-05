import 'dart:async';

import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Services the traveller has saved ("loved").
///
/// Always kept on the phone, so Saved works before sign-in and offline. Once
/// signed in it is also kept with their LuxSav account: signing in merges
/// what this phone saved into the account's list, every change after that is
/// sent along, and a new phone gets the whole list back.
class SavedController extends GetxController {
  static const _key = 'saved_service_ids';

  final List<String> _ids = [];
  String? _token;
  Timer? _push;

  static Future<SavedController> init() async {
    final c = SavedController();
    final prefs = await SharedPreferences.getInstance();
    c._ids.addAll(prefs.getStringList(_key) ?? const []);
    // Signed in already (an earlier launch): catch up with the account.
    if (Get.isRegistered<AccountController>()) {
      final token = Get.find<AccountController>().token;
      if (token != null) unawaited(c.attach(token, merge: false));
    }
    return c;
  }

  bool isSaved(ServiceItem item) => _ids.contains(item.id);

  int get count => items.length;

  /// Most recently saved first; ids no longer in the catalogue are skipped.
  List<ServiceItem> get items => [
    for (final id in _ids.reversed)
      if (Catalogue.service(id) case final s?) s,
  ];

  Future<void> toggle(ServiceItem item) async {
    if (_ids.contains(item.id)) {
      _ids.remove(item.id);
    } else {
      _ids.add(item.id);
      unawaited(
        AnalyticsService.addToWishlist(item.id, item.name, item.category.name),
      );
    }
    update();
    await _store();
    _schedulePush();
  }

  /// Puts back an item just removed (the "Undo" after un-hearting).
  Future<void> restore(ServiceItem item) async {
    if (_ids.contains(item.id)) return;
    _ids.add(item.id);
    update();
    await _store();
    _schedulePush();
  }

  /// Joins the account signed in with [token]. With [merge] (a fresh
  /// sign-in) what this phone saved is added to the account's list;
  /// otherwise the account's list is the truth.
  Future<void> attach(String token, {bool merge = true}) async {
    _token = token;
    try {
      final ids = merge
          ? await CustomerApi.putSaved(token, List.of(_ids), merge: true)
          : await CustomerApi.saved(token);
      if (_token != token) return; // signed out meanwhile
      _ids
        ..clear()
        ..addAll(ids);
      update();
      await _store();
    } catch (_) {
      // Offline: the phone's list stands, and goes up with the next change.
    }
  }

  /// Leaves the account (signing out): the list goes with it.
  Future<void> detach() async {
    _push?.cancel();
    _token = null;
    await clearAll();
  }

  /// Forgets every saved place (used when an account is deleted).
  Future<void> clearAll() async {
    _ids.clear();
    update();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  Future<void> _store() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _ids);
  }

  /// Several hearts in a row go up as one change.
  void _schedulePush() {
    final token = _token;
    if (token == null) return;
    _push?.cancel();
    _push = Timer(const Duration(milliseconds: 800), () async {
      try {
        await CustomerApi.putSaved(token, List.of(_ids));
      } catch (_) {
        // Sent again with the next change, or merged at the next sign-in.
      }
    });
  }

  @override
  void onClose() {
    _push?.cancel();
    super.onClose();
  }
}
