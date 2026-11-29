import 'package:get/get.dart';
import 'package:luxsav_companion/data/plan_repository.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/customer_api.dart';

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

  /// Trips waiting for their money (a bank transfer, or paid later): asks the
  /// portal how their bookings stand, and marks each one booked once all of it
  /// is paid, or a draft again if LuxSav cancelled it. Quiet on any failure;
  /// the next call tries again. Returns how many trips changed.
  Future<int> syncPayments(String token) async {
    final waiting = [
      for (final p in _plans)
        if (p.awaitingPayment && p.bookingCodes.isNotEmpty) p,
    ];
    if (waiting.isEmpty) return 0;
    final List<PortalBooking> mine;
    try {
      mine = await CustomerApi.bookings(token);
    } on CustomerApiException {
      return 0;
    }
    final byCode = {for (final b in mine) b.code: b};
    var changed = 0;
    for (final plan in waiting) {
      final bookings = [
        for (final c in plan.bookingCodes)
          if (byCode[c] case final b?) b,
      ];
      if (bookings.length != plan.bookingCodes.length) continue;
      final live = [
        for (final b in bookings)
          if (b.status != BookingStatus.cancelled) b,
      ];
      if (live.isEmpty) {
        await save(
          plan.copyWith(
            status: PlanStatus.draft,
            bookingRef: null,
            bookingCodes: const [],
          ),
        );
        changed++;
      } else if (live.every((b) => b.status.isPaid)) {
        final booked = plan.copyWith(status: PlanStatus.booked);
        await save(booked);
        if (Get.isRegistered<NotificationsController>()) {
          await NotificationsController.find().bookingConfirmed(
            booked,
            booked.bookingRef ?? live.first.reference,
          );
        }
        changed++;
      }
    }
    return changed;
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
