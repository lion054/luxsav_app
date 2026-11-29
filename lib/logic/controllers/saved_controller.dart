import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Services the traveller has saved ("loved"). Stored on the phone, so Saved
/// works before sign-in and offline; syncing to an account comes with accounts.
class SavedController extends GetxController {
  static const _key = 'saved_service_ids';

  final List<String> _ids = [];

  static Future<SavedController> init() async {
    final c = SavedController();
    final prefs = await SharedPreferences.getInstance();
    c._ids.addAll(prefs.getStringList(_key) ?? const []);
    return c;
  }

  bool isSaved(ServiceItem item) => _ids.contains(item.id);

  /// Most recently saved first; ids no longer in the catalogue are skipped.
  List<ServiceItem> get items => [
    for (final id in _ids.reversed)
      if (Catalogue.service(id) case final s?) s,
  ];

  Future<void> toggle(ServiceItem item) async {
    _ids.contains(item.id) ? _ids.remove(item.id) : _ids.add(item.id);
    update();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _ids);
  }

  /// Forgets every saved place (used when an account is deleted).
  Future<void> clearAll() async {
    _ids.clear();
    update();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
