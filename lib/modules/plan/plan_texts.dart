import 'package:intl/intl.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/service_overlay.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/services/plan_fit.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/services/plan_validator.dart';

/// Words for the plan editor: slot names, problem messages, fit chips.
class PlanTexts {
  PlanTexts._();

  static String slot(DaySlot s) => switch (s) {
    DaySlot.morning => Loc.alized.slot_morning,
    DaySlot.afternoon => Loc.alized.slot_afternoon,
    DaySlot.evening => Loc.alized.slot_evening,
    DaySlot.fullDay => Loc.alized.slot_full_day,
  };

  static String day(int index) => Loc.alized.plan_day_n(index + 1);

  static String date(DateTime d) => DateFormat('EEE d MMM').format(d);

  static String time(int minutes) => ServiceOverlay.clock(minutes);

  static String who(Party party, String? id) => party.label(id);

  static String whoTraveller(Party party, Traveller t) => party.label(t.id);

  /// "Everyone", or "Sam, Tariro", or "3 going".
  static String going(TripPlan plan, PlanItem item) {
    if (item.isEveryone(plan.party)) return Loc.alized.everyone;
    final people = item.participants(plan.party);
    if (people.length <= 2) {
      return people.map((t) => whoTraveller(plan.party, t)).join(', ');
    }
    return Loc.alized.n_going(people.length);
  }

  static String _name(TripPlan plan, String? itemId) =>
      (itemId == null ? null : PlanOps.find(plan, itemId)?.service.name) ?? '';

  /// One problem in plain words.
  static String issue(TripPlan plan, PlanIssue i) {
    final l = Loc.alized;
    final item = _name(plan, i.itemId);
    final who = PlanTexts.who(plan.party, i.travellerId);
    final day = (i.dayIndex ?? 0) + 1;
    return switch (i.code) {
      IssueCode.noParticipants => l.issue_no_participants(item),
      IssueCode.belowMinAge => l.issue_min_age(
        item,
        who,
        (i.limit ?? 0).toInt(),
      ),
      IssueCode.belowMinPax => l.issue_min_pax(
        item,
        (i.limit ?? 0).toInt(),
        (i.actual ?? 0).toInt(),
      ),
      IssueCode.aboveMaxPax => l.issue_max_pax(
        item,
        (i.limit ?? 0).toInt(),
        (i.actual ?? 0).toInt(),
      ),
      IssueCode.vehicleCapacity => l.issue_vehicle(
        item,
        (i.limit ?? 0).toInt(),
        (i.actual ?? 0).toInt(),
      ),
      IssueCode.overlap => l.issue_overlap(
        who,
        item,
        _name(plan, i.otherItemId),
      ),
      IssueCode.overBudget => l.issue_over_budget(
        ServiceLabels.money(((i.actual ?? 0) - (i.limit ?? 0)).toDouble()),
      ),
      IssueCode.longDay => l.issue_long_day(who, (i.actual ?? 0).toInt(), day),
      IssueCode.nothingPlanned => l.issue_nothing_planned(who, day),
      IssueCode.emptyDay => l.issue_empty_day(day),
      IssueCode.stayGap => l.issue_stay_gap((i.actual ?? 0).toInt()),
    };
  }

  /// A chip in the "Add to this day" sheet.
  static String fit(FitTag t) {
    final l = Loc.alized;
    return switch (t.kind) {
      FitKind.fitsSlot => l.fit_fits_slot(
        slot(t.slot ?? DaySlot.morning).toLowerCase(),
      ),
      FitKind.fillsDay => l.fit_fills_day,
      FitKind.alreadyInPlan => l.fit_already,
      FitKind.overBudget => l.fit_over_budget(
        ServiceLabels.money((t.a ?? 0).toDouble()),
      ),
      FitKind.clash => l.fit_clash(t.name ?? ''),
      FitKind.underAge => l.fit_under_age(t.name ?? '', (t.a ?? 0).toInt()),
      FitKind.groupSize => l.fit_group_size(
        (t.a ?? 1).toInt(),
        (t.b ?? 20).toInt(),
      ),
      FitKind.vehicleTooSmall => l.fit_vehicle,
    };
  }
}
