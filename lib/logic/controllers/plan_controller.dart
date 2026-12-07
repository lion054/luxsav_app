import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/plan_fit.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/services/plan_validator.dart';
import 'package:luxsav_companion/services/pricing_service.dart';

/// Edits one trip plan, with undo and redo. Every change goes through
/// [PlanOps]; this keeps the price and the problems up to date and, once the
/// plan is saved, saves each edit.
class PlanController extends GetxController {
  PlanController(TripPlan initial, {bool? saved})
    : plan = initial,
      original = initial,
      isSaved = saved ?? _inStore(initial.id) {
    _recompute();
    if (Get.isRegistered<PlansController>()) {
      _store = Get.find<PlansController>()..addListener(_sync);
    }
  }

  PlansController? _store;

  @override
  void onClose() {
    _store?.removeListener(_sync);
    super.onClose();
  }

  /// Picks up a change made elsewhere (something added from an activity page
  /// while this plan is open), so the next edit doesn't overwrite it. It joins
  /// the undo history.
  void _sync() {
    if (!isSaved) return;
    final stored = _store?.byId(plan.id);
    if (stored == null || identical(stored, plan)) return;
    _undo.add(plan);
    _redo.clear();
    plan = stored;
    if (viewAs != null && plan.party.byId(viewAs!) == null) viewAs = null;
    _recompute();
    update();
  }

  static const int _maxHistory = 50;

  static bool _inStore(String id) =>
      Get.isRegistered<PlansController>() &&
      Get.find<PlansController>().byId(id) != null;

  TripPlan plan;

  /// The plan as it was first opened (Tanova's version), for Reset.
  final TripPlan original;

  /// True once the plan is in the traveller's trips; from then on every edit
  /// is saved.
  bool isSaved;

  late PlanQuote quote;
  late List<PlanIssue> issues;

  /// Show the plan from one traveller's point of view (their activities and
  /// their share of the cost). Null shows everyone.
  String? viewAs;

  final List<TripPlan> _undo = [];
  final List<TripPlan> _redo = [];

  bool get editable => !plan.isFinished;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  bool get hasErrors => PlanValidator.hasErrors(issues);
  bool get changed => !identical(plan, original);

  List<PlanIssue> issuesForItem(String id) => [
    for (final i in issues)
      if (i.itemId == id || i.otherItemId == id) i,
  ];

  void _recompute() {
    quote = PricingService.current.quote(plan);
    issues = PlanValidator.validate(plan, quote: quote);
  }

  void _apply(TripPlan next) {
    if (!editable || identical(next, plan)) return;
    _undo.add(plan);
    if (_undo.length > _maxHistory) _undo.removeAt(0);
    _redo.clear();
    _set(next);
  }

  void _set(TripPlan next) {
    plan = next;
    if (viewAs != null && plan.party.byId(viewAs!) == null) viewAs = null;
    _recompute();
    update();
    if (isSaved) Get.find<PlansController>().save(plan);
  }

  void undo() {
    if (!canUndo) return;
    _redo.add(plan);
    _set(_undo.removeLast());
  }

  void redo() {
    if (!canRedo) return;
    _undo.add(plan);
    _set(_redo.removeLast());
  }

  /// Back to the plan as it was first opened.
  void reset() => _apply(original);

  /// Puts the plan in the traveller's trips.
  Future<void> save() async {
    isSaved = true;
    update();
    await Get.find<PlansController>().save(plan);
  }

  void setViewAs(String? travellerId) {
    viewAs = viewAs == travellerId ? null : travellerId;
    update();
  }

  // Items

  /// Adds [services] to [day] in [slot] as one undoable step. With [auto], each
  /// goes to everyone who can do it (under-age travellers are left off);
  /// otherwise all go to [who] (null = everyone).
  void addItems(
    int day,
    DaySlot slot,
    List<ServiceItem> services, {
    Set<String>? who,
    bool auto = true,
  }) {
    var next = plan;
    for (final s in services) {
      next = PlanOps.addItem(
        next,
        day,
        PlanFit.itemFor(next, s, slot: slot, who: who, auto: auto),
      );
    }
    _apply(next);
  }

  /// Adds [services] to the unscheduled tray.
  void addUnscheduled(List<ServiceItem> services) {
    var next = plan;
    for (final s in services) {
      next = PlanOps.addUnscheduled(
        next,
        PlanFit.itemFor(next, s, slot: s.slot),
      );
    }
    _apply(next);
  }

  void removeItem(String id) => _apply(PlanOps.removeItem(plan, id));

  void moveItem(String id, {int? toDay, DaySlot? slot}) =>
      _apply(PlanOps.moveItem(plan, id, toDay: toDay, slot: slot));

  void setWho(String id, Set<String>? who) => _apply(
    PlanOps.updateItem(
      plan,
      id,
      (i) => i.copyWith(who: PlanOps.normalizeWho(who, plan.party)),
    ),
  );

  void setStartTime(String id, int? minutes) => _apply(
    PlanOps.updateItem(plan, id, (i) => i.copyWith(startMinutes: minutes)),
  );

  void setNote(String id, String note) =>
      _apply(PlanOps.updateItem(plan, id, (i) => i.copyWith(note: note)));

  void toggleLock(String id) => _apply(
    PlanOps.updateItem(plan, id, (i) => i.copyWith(locked: !i.locked)),
  );

  void setVehicle(String id, Vehicle? vehicle) =>
      _apply(PlanOps.updateItem(plan, id, (i) => i.copyWith(vehicle: vehicle)));

  /// The add-ons taken with an activity (by Tanova's keys).
  /// The options taken on an item and, for a per-person one, how many take
  /// it when not everyone does.
  void setExtras(String id, Set<int> extras, {Map<int, int>? qty}) => _apply(
    PlanOps.updateItem(
      plan,
      id,
      (i) => i.copyWith(extras: extras, extraQty: qty ?? i.extraQty),
    ),
  );

  /// Swaps the service, keeping its day, slot and who is going.
  void swapItem(String id, ServiceItem service, {bool keepTime = false}) =>
      _apply(
        PlanOps.updateItem(
          plan,
          id,
          (i) => PlanItem(
            id: i.id,
            service: service,
            slot: service.isFullDay ? DaySlot.fullDay : i.slot,
            who: i.who,
            startMinutes: keepTime ? i.startMinutes : null,
            note: i.note,
            locked: i.locked,
            vehicle: service.category == ServiceCategory.transport
                ? PlanFit.defaultVehicle(
                    service,
                    i.participants(plan.party).length,
                  )
                : null,
          ),
        ),
      );

  // People

  void setParty(Party party) => _apply(PlanOps.setParty(plan, party));

  // Days

  void addDay({int? after}) => _apply(PlanOps.addDay(plan, after: after));
  void removeDay(int index) => _apply(PlanOps.removeDay(plan, index));
  void clearDay(int index) => _apply(PlanOps.clearDay(plan, index));
  void copyDay(int index) => _apply(PlanOps.copyDay(plan, index));
  void setDayNote(int index, String note) =>
      _apply(PlanOps.setDayNote(plan, index, note));
  void shiftStart(DateTime start) => _apply(PlanOps.shiftStart(plan, start));

  // Stay

  void setStay(ServiceItem service, {RoomType? room, int? rooms}) =>
      _apply(PlanOps.setStay(plan, service, room: room, rooms: rooms));

  void updateStay(int index, PlanStay Function(PlanStay) change) =>
      _apply(PlanOps.updateStay(plan, index, change));

  void removeStay(int index) => _apply(PlanOps.removeStay(plan, index));

  // Transport

  void setTransport(
    ServiceItem service, {
    Vehicle? vehicle,
    int? days,
    int? trips,
  }) => _apply(
    PlanOps.setTransport(
      plan,
      service,
      vehicle: vehicle,
      days: days,
      trips: trips,
    ),
  );

  void updateTransport(
    int index,
    PlanTransport Function(PlanTransport) change,
  ) => _apply(PlanOps.updateTransport(plan, index, change));

  void removeTransport(int index) =>
      _apply(PlanOps.removeTransport(plan, index));

  // Smart edits

  int _replans = 0;

  /// Drops the dearest unlocked activities until the plan fits its budget.
  void trimToBudget() => _apply(PlanOps.trimToBudget(plan));

  /// Re-plans everything that isn't locked, keeping the plan's style. Each
  /// call gives something different.
  void replan() => _apply(TanovaPlanner.replan(plan, variation: ++_replans));

  bool get hasLocked => plan.allItems.any((i) => i.locked);

  void setBudget(double? budget) => _apply(plan.copyWith(budget: budget));

  void rename(String title) => _apply(plan.copyWith(title: title));
}
