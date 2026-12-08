import 'package:flutter/material.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/plan/plan_sheets.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/services/plan_fit.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';

/// Add one service to a trip from anywhere in the app: an activity page, the
/// Saved list, day-trip results. Pick the trip, the day, the time of day and
/// who is going, or leave it for later.
class AddToPlanSheet extends StatefulWidget {
  const AddToPlanSheet({
    super.key,
    required this.service,
    this.newPlanDate,
    this.party,
  });

  final ServiceItem service;

  /// When set (from day-trip results, which have a date), the sheet can start
  /// a one-day plan if there is no trip yet.
  final DateTime? newPlanDate;
  final Party? party;

  static Future<void> show(
    BuildContext context,
    ServiceItem service, {
    DateTime? newPlanDate,
    Party? party,
  }) => showPlanSheet<void>(
    context,
    (_) => AddToPlanSheet(
      service: service,
      newPlanDate: newPlanDate,
      party: party,
    ),
  );

  @override
  State<AddToPlanSheet> createState() => _AddToPlanSheetState();
}

class _AddToPlanSheetState extends State<AddToPlanSheet> {
  late final List<TripPlan> _plans = [
    for (final p in Get.find<PlansController>().plans)
      if (p.destination.id == widget.service.destinationId && !p.isFinished) p,
  ];
  late TripPlan? _plan = _plans.firstOrNull;

  /// Null means "decide later".
  int? _day;
  late DaySlot _slot = widget.service.slot;
  bool _auto = true;
  Set<String>? _who;

  bool get _isStay => widget.service.category == ServiceCategory.stay;

  @override
  void initState() {
    super.initState();
    _pickDay();
  }

  /// The first day the service fits without a clash.
  void _pickDay() {
    final plan = _plan;
    if (plan == null || _isStay) return;
    _day = 0;
    for (var d = 0; d < plan.days.length; d++) {
      final tags = PlanFit.tags(plan, widget.service, day: d, slot: _slot);
      if (!tags.any((t) => t.isProblem)) {
        _day = d;
        return;
      }
    }
  }

  Future<void> _chooseWho() async {
    final plan = _plan!;
    final choice = await WhoIsGoingSheet.show(
      context,
      plan.party,
      _who,
      service: widget.service,
    );
    if (choice == null) return;
    setState(() {
      _who = choice.who;
      _auto = false;
    });
  }

  Future<void> _confirm() async {
    final plan = _plan;
    if (plan == null) return;
    final store = Get.find<PlansController>();
    final messenger = ScaffoldMessenger.of(context);
    final s = widget.service;

    final TripPlan next;
    final String message;
    if (_isStay) {
      next = PlanOps.setStay(plan, s);
      message = Loc.alized.stay_updated;
    } else {
      final item = PlanFit.itemFor(
        plan,
        s,
        slot: _slot,
        who: _who,
        auto: _auto,
      );
      if (_day == null) {
        next = PlanOps.addUnscheduled(plan, item);
        message = Loc.alized.added_to_unscheduled;
      } else {
        next = PlanOps.addItem(plan, _day!, item);
        message = Loc.alized.added_to_day(_day! + 1);
      }
    }
    await store.save(next);
    if (!mounted) return;
    Navigator.pop(context);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: Loc.alized.view_action,
            onPressed: () => PlanEditorScreen.open(next),
          ),
        ),
      );
  }

  /// A one-day plan around a day trip, for when there is no trip to add to.
  Future<void> _startPlan() async {
    final s = widget.service;
    final date = widget.newPlanDate!;
    final party = AccountController.withAccountLead(
      widget.party ?? Party.adults(1),
    );
    final draft = TripPlan(
      id: PlanIds.next('plan-'),
      title: '1 Day ${s.destination.name} Explorer',
      destination: s.destination,
      startDate: DateTime(date.year, date.month, date.day),
      party: party,
      days: const [PlanDay()],
    );
    final plan = PlanOps.addItem(
      draft,
      0,
      PlanFit.itemFor(draft, s, slot: DaySlot.fullDay),
    );
    await Get.find<PlansController>().save(plan);
    if (!mounted) return;
    Navigator.pop(context);
    PlanEditorScreen.open(plan);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final plan = _plan;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Loc.alized.add_to_trip,
              style: TextStyles(context).heading(fontSize: 28),
            ),
            const SizedBox(height: 2),
            Text(
              s.name,
              style: TextStyles(context).description().copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: 16),
            if (plan == null) ..._noTrip(context) else ..._form(context, plan),
          ],
        ),
      ),
    );
  }

  List<Widget> _noTrip(BuildContext context) => [
    Text(
      Loc.alized.no_trip_here(widget.service.destination.name),
      style: TextStyles(context).regular().copyWith(fontSize: 15),
    ),
    const SizedBox(height: 16),
    if (widget.newPlanDate != null)
      CommonButton(buttonText: Loc.alized.start_day_plan, onTap: _startPlan)
    else
      CommonButton(
        buttonText: Loc.alized.plan_with_tanova,
        onTap: () {
          Navigator.pop(context);
          Get.find<ShellController>().goTo(ShellTab.tanova);
        },
      ),
  ];

  List<Widget> _form(BuildContext context, TripPlan plan) {
    final s = widget.service;
    final tags = _isStay || _day == null
        ? const <FitTag>[]
        : PlanFit.tags(
            plan,
            s,
            day: _day!,
            slot: _slot,
            who: _who,
            auto: _auto,
          );

    return [
      if (_plans.length > 1) ...[
        Text(
          Loc.alized.choose_trip,
          style: TextStyles(context).bold().copyWith(fontSize: 14),
        ),
        const SizedBox(height: 8),
        for (final p in _plans)
          _TripOption(
            plan: p,
            selected: p.id == plan.id,
            onTap: () => setState(() {
              _plan = p;
              _who = null;
              _auto = true;
              _pickDay();
            }),
          ),
        const SizedBox(height: 10),
      ] else
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(
            '${plan.title} · ${PlanTexts.date(plan.startDate)}',
            style: TextStyles(
              context,
            ).regular().copyWith(fontSize: 14.5, fontWeight: FontWeight.w600),
          ),
        ),
      if (!_isStay) ...[
        Text(
          Loc.alized.which_day,
          style: TextStyles(context).bold().copyWith(fontSize: 14),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var d = 0; d < plan.days.length; d++)
              PlanChoiceChip(
                label:
                    '${PlanTexts.day(d)} · ${PlanTexts.date(plan.dateOf(d))}',
                selected: _day == d,
                onTap: () => setState(() => _day = d),
              ),
            PlanChoiceChip(
              label: Loc.alized.decide_later,
              selected: _day == null,
              onTap: () => setState(() => _day = null),
            ),
          ],
        ),
        if (_day != null) ...[
          const SizedBox(height: 16),
          Text(
            Loc.alized.when_label,
            style: TextStyles(context).bold().copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in DaySlot.values)
                PlanChoiceChip(
                  label: PlanTexts.slot(slot),
                  selected: _slot == slot,
                  onTap: () => setState(() => _slot = slot),
                ),
            ],
          ),
        ],
        if (plan.party.size > 1) ...[
          const SizedBox(height: 14),
          ActionChip(
            avatar: Icon(
              Icons.groups_outlined,
              size: 18,
              color: context.brand.primary,
            ),
            label: Text(
              '${Loc.alized.for_who}: ${_auto || _who == null ? Loc.alized.everyone : Loc.alized.x_of_y(_who!.length, plan.party.size)}',
            ),
            onPressed: _chooseWho,
            backgroundColor: context.brand.surface,
            side: BorderSide(color: context.brand.primary),
            labelStyle: TextStyles(
              context,
            ).regular().copyWith(fontSize: 13.5, color: context.brand.primary),
          ),
        ],
        if (tags.isNotEmpty) ...[const SizedBox(height: 14), FitChips(tags)],
      ],
      const SizedBox(height: 20),
      CommonButton(
        buttonText: _isStay
            ? Loc.alized.use_as_stay
            : _day == null
            ? Loc.alized.decide_later
            : Loc.alized.add_to_slot(PlanTexts.day(_day!)),
        onTap: _confirm,
      ),
    ];
  }
}

class _TripOption extends StatelessWidget {
  const _TripOption({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final TripPlan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.brand.surface,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          border: selected
              ? Border.all(color: context.brand.primary, width: 1.5)
              : context.brand.hairlineBorder,
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? context.brand.primary : context.brand.divider,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.title,
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${PlanTexts.date(plan.startDate)} – ${PlanTexts.date(plan.endDate)} · ${partySummary(plan.party)}',
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
