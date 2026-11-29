import 'dart:convert';

import 'package:get/get.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The people the traveller usually travels with. They fill a trip's party in
/// one tap and carry the children's ages that rates depend on.
///
/// Stored on the phone. The first launch starts from the dummy companions in
/// `sample_travellers.json`; edits are kept from then on.
class TravellersController extends GetxController {
  static const _key = 'luxsav_companions_v1';

  List<Traveller> _companions = [];

  static Future<TravellersController> init() async {
    final c = TravellersController();
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_key);
    if (saved == null) {
      c._companions = List.of(SampleData.companions);
    } else {
      c._companions = [
        for (final raw in saved)
          Traveller.fromJson(jsonDecode(raw) as Map<String, dynamic>),
      ];
    }
    return c;
  }

  /// The account holder.
  Traveller get me => SampleData.me;

  List<Traveller> get companions => List.unmodifiable(_companions);

  /// Saved groups ("Family of four") built from the current companions, so an
  /// edited or removed person is never stale in a group.
  List<({String name, List<Traveller> people})> get groups => [
    for (final g in SampleData.groups)
      (
        name: g.name,
        people: [
          for (final t in g.people)
            if (t.id == me.id) t else ..._companions.where((c) => c.id == t.id),
        ],
      ),
  ];

  Future<void> save(Traveller t) async {
    final i = _companions.indexWhere((c) => c.id == t.id);
    i < 0 ? _companions.add(t) : _companions[i] = t;
    update();
    await _persist();
  }

  Future<void> remove(String id) async {
    _companions.removeWhere((c) => c.id == id);
    update();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [
      for (final c in _companions) jsonEncode(c.toJson()),
    ]);
  }

  /// Forgets the traveller's edits and starts from the sample circle again, as
  /// after a fresh install (used when an account is deleted).
  Future<void> clearAll() async {
    _companions = List.of(SampleData.companions);
    update();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
