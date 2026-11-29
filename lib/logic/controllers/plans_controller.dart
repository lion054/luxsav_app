import 'package:get/get.dart';
import 'package:luxsav_companion/data/plan_repository.dart';
import 'package:luxsav_companion/models/trip_plan.dart';

/// Every trip plan the traveller has: drafts, booked trips and finished trips.
/// Screens read plans from here and never touch storage themselves.
class PlansController extends GetxController {
  PlansController(this._repository);

  final PlanRepository _repository;
  List<TripPlan> _plans = [];

  static Future<PlansController> init([PlanRepository? repository]) async {
    final c = PlansController(repository ?? LocalPlanRepository());
    c._plans = await c._repository.load();
    c._sort();
    return c;
  }

  /// Soonest first.
  List<TripPlan> get plans => List.unmodifiable(_plans);

  List<TripPlan> get upcoming => [
    for (final p in _plans)
      if (!p.isFinished) p,
  ];

  /// Most recent first.
  List<TripPlan> get finished => [
    for (final p in _plans.reversed)
      if (p.isFinished) p,
  ];

  /// Plans not booked yet. They live in Saved, not in Trips.
  List<TripPlan> get drafts => [
    for (final p in _plans)
      if (p.isDraft) p,
  ];

  /// Booked and finished trips: what Trips shows. A draft is not a trip yet.
  List<TripPlan> get trips => [
    for (final p in _plans)
      if (!p.isDraft) p,
  ];

  /// Booked trips still to come, soonest first.
  List<TripPlan> get upcomingTrips => [
    for (final p in trips)
      if (!p.isFinished) p,
  ];

  TripPlan? byId(String id) {
    for (final p in _plans) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> save(TripPlan plan) async {
    final i = _plans.indexWhere((p) => p.id == plan.id);
    i < 0 ? _plans.add(plan) : _plans[i] = plan;
    _sort();
    update();
    await _repository.save(plan);
  }

  Future<void> delete(String id) async {
    _plans.removeWhere((p) => p.id == id);
    update();
    await _repository.delete(id);
  }

  void _sort() => _plans.sort((a, b) => a.startDate.compareTo(b.startDate));

  /// Deletes the traveller's own trips and edits, back to the sample plans
  /// (used when an account is deleted).
  Future<void> clearAll() async {
    await _repository.clear();
    _plans = await _repository.load();
    _sort();
    update();
  }
}
