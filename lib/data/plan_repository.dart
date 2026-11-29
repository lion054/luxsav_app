import 'dart:convert';

import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where trip plans are kept. The template stores them on the phone; live data
/// swaps in an API-backed implementation and nothing else changes.
abstract class PlanRepository {
  Future<List<TripPlan>> load();
  Future<void> save(TripPlan plan);
  Future<void> delete(String id);

  /// Removes everything the traveller saved, back to the sample plans.
  Future<void> clear();
}

/// Plans saved on the phone, plus the dummy sample plans.
///
/// Sample plans are built fresh from `sample_plans.json` on every launch
/// (dated from today, so they never go stale) until the traveller edits one;
/// from then on their saved copy wins.
class LocalPlanRepository implements PlanRepository {
  static const _savedKey = 'luxsav_plans_v1';
  static const _deletedKey = 'luxsav_deleted_sample_plans_v1';

  @override
  Future<List<TripPlan>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final known = SampleData.travellers;

    final saved = <TripPlan>[];
    for (final raw in prefs.getStringList(_savedKey) ?? const <String>[]) {
      try {
        saved.add(
          TripPlan.fromJson(
            jsonDecode(raw) as Map<String, dynamic>,
            known: known,
          ),
        );
      } catch (_) {
        // A plan saved by an older build that no longer reads: skip it rather
        // than fail to open the app.
      }
    }

    final hidden = {
      ...saved.map((p) => p.id),
      ...prefs.getStringList(_deletedKey) ?? const <String>[],
    };
    // The sample trips are dummy content that points at the bundled sample
    // catalogue: with the portal's catalogue they would refer to places and
    // services that don't exist, so they are never shown.
    final samples = Catalogue.usesPortal
        ? const <TripPlan>[]
        : [
            for (final j in SampleData.planJson)
              if (!hidden.contains(j['id'])) TripPlan.fromJson(j, known: known),
          ];
    return [...saved, ...samples];
  }

  @override
  Future<void> save(TripPlan plan) async {
    final prefs = await SharedPreferences.getInstance();
    final all = [
      for (final raw in prefs.getStringList(_savedKey) ?? const <String>[]) raw,
    ];
    final encoded = jsonEncode(plan.toJson());
    final index = all.indexWhere(
      (raw) => (jsonDecode(raw) as Map<String, dynamic>)['id'] == plan.id,
    );
    index < 0 ? all.add(encoded) : all[index] = encoded;
    await prefs.setStringList(_savedKey, all);
  }

  @override
  Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final all = [
      for (final raw in prefs.getStringList(_savedKey) ?? const <String>[])
        if ((jsonDecode(raw) as Map<String, dynamic>)['id'] != id) raw,
    ];
    await prefs.setStringList(_savedKey, all);
    if (SampleData.planJson.any((j) => j['id'] == id)) {
      final hidden = prefs.getStringList(_deletedKey) ?? <String>[];
      if (!hidden.contains(id)) {
        await prefs.setStringList(_deletedKey, [...hidden, id]);
      }
    }
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedKey);
    await prefs.remove(_deletedKey);
  }
}
