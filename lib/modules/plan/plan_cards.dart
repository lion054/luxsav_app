import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/pill_button.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/add_to_slot_sheet.dart';
import 'package:luxsav_companion/modules/plan/plan_sheets.dart';
import 'package:luxsav_companion/services/plan_validator.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/widgets/step_button.dart';
import 'package:luxsav_companion/widgets/traveller_avatar.dart';

BoxDecoration _card(BuildContext context, {Color? border}) => BoxDecoration(
  color: context.brand.surface,
  borderRadius: BorderRadius.circular(LuxRadius.card),
  border: border != null
      ? Border.all(color: border)
      : context.brand.hairlineBorder,
);

/// The plan's price against its budget, with where the money goes and who pays
/// what.
class PlanBudgetCard extends StatefulWidget {
  const PlanBudgetCard({super.key, required this.controller});

  final PlanController controller;

  @override
  State<PlanBudgetCard> createState() => _PlanBudgetCardState();
}

class _PlanBudgetCardState extends State<PlanBudgetCard> {
  bool _breakdown = false;
  bool _split = false;

  PlanController get c => widget.controller;

  Future<void> _editBudget() async {
    final currency = Get.find<CurrencyController>();
    final budget = c.plan.budget;
    final text = TextEditingController(
      text: budget == null ? '' : currency.number(budget).replaceAll(',', ''),
    );
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.brand.surface,
        title: Text(
          Loc.alized.edit_budget,
          style: TextStyles(ctx).heading(fontSize: 24),
        ),
        content: TextField(
          controller: text,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            prefixText: '${currency.symbol} ',
            hintText: Loc.alized.budget_optional_hint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(Loc.alized.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, text.text),
            child: Text(Loc.alized.save),
          ),
        ],
      ),
    );
    text.dispose();
    if (result == null) return;
    final local = double.tryParse(result);
    c.setBudget(local == null || local <= 0 ? null : currency.toUsd(local));
  }

  @override
  Widget build(BuildContext context) {
    final plan = c.plan;
    final q = c.quote;
    final viewAs = c.viewAs;
    final total = viewAs == null ? q.total : q.forTraveller(viewAs);
    final budget = plan.budget;
    final over = budget != null && q.total > budget;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(
        context,
        border: over ? context.brand.error.withValues(alpha: 0.6) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  viewAs != null
                      ? Loc.alized.share_of_total(plan.party.label(viewAs))
                      : budget != null
                      ? Loc.alized.budget_label
                      : Loc.alized.total_label,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 12.5),
                ),
              ),
              if (c.editable && viewAs == null)
                InkWell(
                  onTap: _editBudget,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: context.brand.primary,
                      semanticLabel: Loc.alized.edit_budget,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: ServiceLabels.money(total),
                  style: TextStyles(context).price(fontSize: 30),
                ),
                if (budget != null && viewAs == null)
                  TextSpan(
                    text: '  /  ${ServiceLabels.money(budget)}',
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 15),
                  ),
              ],
            ),
          ),
          if (budget != null && viewAs == null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (q.total / budget).clamp(0.0, 1.0),
                minHeight: 8,
                color: over ? context.brand.error : context.brand.ink,
                backgroundColor: AppTheme.isLightMode
                    ? LuxColors.tint
                    : LuxColors.darkSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              over
                  ? Loc.alized.budget_over(
                      ServiceLabels.money(q.total - budget),
                    )
                  : Loc.alized.budget_left(
                      ServiceLabels.money(budget - q.total),
                    ),
              style: TextStyles(context).regular().copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: over ? context.brand.error : context.brand.text,
              ),
            ),
          ],
          if (viewAs == null) ...[
            const SizedBox(height: 4),
            Text(
              '${ServiceLabels.money(q.perPerson)} ${Loc.alized.unit_per_person}',
              style: TextStyles(context).description().copyWith(fontSize: 13),
            ),
          ],
          const SizedBox(height: 10),
          _Toggle(
            label: Loc.alized.where_it_goes,
            open: _breakdown,
            onTap: () => setState(() => _breakdown = !_breakdown),
          ),
          if (_breakdown)
            for (final (kind, label) in [
              (
                QuoteKind.activity,
                ServiceLabels.category(ServiceCategory.activity),
              ),
              (
                QuoteKind.transport,
                ServiceLabels.category(ServiceCategory.transport),
              ),
              (QuoteKind.stay, ServiceLabels.category(ServiceCategory.stay)),
            ])
              if (q.byKind(kind) > 0)
                _AmountRow(
                  label: label,
                  amount: q.byKind(kind),
                  share: q.total == 0 ? 0 : q.byKind(kind) / q.total,
                ),
          if (plan.party.size > 1) ...[
            _Toggle(
              label: Loc.alized.cost_split,
              open: _split,
              onTap: () => setState(() => _split = !_split),
            ),
            if (_split) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  Loc.alized.cost_split_hint,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 12.5),
                ),
              ),
              for (var i = 0; i < plan.party.size; i++)
                _AmountRow(
                  label: plan.party.label(plan.party.travellers[i].id),
                  amount: q.forTraveller(plan.party.travellers[i].id),
                  share: q.total == 0
                      ? 0
                      : q.forTraveller(plan.party.travellers[i].id) / q.total,
                  leading: TravellerAvatar(
                    traveller: plan.party.travellers[i],
                    index: i,
                    size: 24,
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.label, required this.open, required this.onTap});

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyles(context).regular().copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.brand.primary,
              ),
            ),
          ),
          Icon(
            open ? Icons.expand_less : Icons.expand_more,
            color: context.brand.primary,
          ),
        ],
      ),
    ),
  );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.amount,
    required this.share,
    this.leading,
  });

  final String label;
  final double amount;
  final double share;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Column(
      children: [
        Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 10)],
            Expanded(
              child: Text(
                label,
                style: TextStyles(context).regular().copyWith(fontSize: 14),
              ),
            ),
            Text(
              ServiceLabels.money(amount),
              style: TextStyles(
                context,
              ).regular().copyWith(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: share.clamp(0.0, 1.0),
            minHeight: 4,
            color: LuxColors.gold,
            backgroundColor: context.brand.fill,
          ),
        ),
      ],
    ),
  );
}

/// What needs fixing (red) or a look (gold).
class PlanIssuesCard extends StatelessWidget {
  const PlanIssuesCard({super.key, required this.controller});

  final PlanController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final issues = [...c.issues]
      ..sort((a, b) => (a.isError ? 0 : 1).compareTo(b.isError ? 0 : 1));
    if (issues.isEmpty) return const SizedBox.shrink();
    final errors = issues.where((i) => i.isError).length;
    final tone = errors > 0 ? context.brand.error : context.brand.accentText;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(LuxRadius.card),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: tone, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  Loc.alized.needs_attention,
                  style: TextStyles(context).cardName(fontSize: 20),
                ),
              ),
              if (errors > 0)
                PlanChip(
                  Loc.alized.n_to_fix(errors),
                  tone: PlanChipTone.problem,
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final i in issues.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 8),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i.isError
                            ? context.brand.error
                            : context.brand.accentText,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      PlanTexts.issue(c.plan, i),
                      style: TextStyles(
                        context,
                      ).regular().copyWith(fontSize: 13.5),
                    ),
                  ),
                  if (c.editable && i.code == IssueCode.overBudget)
                    _IssueAction(
                      label: Loc.alized.trim_to_budget,
                      onTap: c.trimToBudget,
                    ),
                  if (c.editable && i.code == IssueCode.nothingPlanned)
                    _IssueAction(
                      label: Loc.alized.suggest_something,
                      onTap: () => AddToSlotSheet.show(
                        context,
                        c,
                        i.dayIndex ?? 0,
                        _idleSlot(c.plan, i.dayIndex ?? 0, i.travellerId),
                        who: {if (i.travellerId != null) i.travellerId!},
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _IssueAction extends StatelessWidget {
  const _IssueAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(0, 28),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      foregroundColor: context.brand.primary,
    ),
    onPressed: onTap,
    child: Text(label),
  );
}

/// The time of day when the others are busy and this traveller isn't, so a
/// suggestion for them lands beside what everyone else is doing.
DaySlot _idleSlot(TripPlan plan, int day, String? travellerId) {
  for (final item in plan.days[day].sorted) {
    if (!item.service.isExperience) continue;
    final busy = item.participants(plan.party).any((t) => t.id == travellerId);
    if (!busy) {
      return item.slot == DaySlot.fullDay ? DaySlot.morning : item.slot;
    }
  }
  return DaySlot.morning;
}

/// Everyone, or one traveller: show the plan from their point of view.
class PlanViewAsBar extends StatelessWidget {
  const PlanViewAsBar({super.key, required this.controller});

  final PlanController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final party = c.plan.party;
    if (party.size < 2) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Loc.alized.view_as,
          style: TextStyles(context).description().copyWith(fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              PlanChoiceChip(
                label: Loc.alized.everyone,
                selected: c.viewAs == null,
                onTap: () => c.setViewAs(null),
              ),
              for (var i = 0; i < party.size; i++) ...[
                const SizedBox(width: 8),
                _PersonChip(
                  label: party.label(party.travellers[i].id),
                  selected: c.viewAs == party.travellers[i].id,
                  avatar: TravellerAvatar(
                    traveller: party.travellers[i],
                    index: i,
                    size: 22,
                  ),
                  onTap: () => c.setViewAs(party.travellers[i].id),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PersonChip extends StatelessWidget {
  const _PersonChip({
    required this.label,
    required this.selected,
    required this.avatar,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Widget avatar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: ExcludeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.control),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
          decoration: BoxDecoration(
            color: selected ? context.brand.primary : context.brand.surface,
            borderRadius: BorderRadius.circular(LuxRadius.control),
            border: Border.all(
              color: selected ? context.brand.primary : context.brand.hairline,
            ),
          ),
          child: Row(
            children: [
              avatar,
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyles(context).regular().copyWith(
                  fontSize: 13.5,
                  color: selected
                      ? context.brand.onPrimary
                      : context.brand.text,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Where the traveller sleeps: the stay, its room type and how many rooms.
class PlanStaySection extends StatelessWidget {
  const PlanStaySection({super.key, required this.controller});

  final PlanController controller;

  Future<void> _choose(BuildContext context) async {
    final plan = controller.plan;
    final stays = Catalogue.services(
      category: ServiceCategory.stay,
      destinationId: plan.destination.id,
    );
    final picked = await showPlanSheet<ServiceItem>(
      context,
      (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Text(
                Loc.alized.choose_stay,
                style: TextStyles(ctx).heading(fontSize: 28),
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 20),
                itemCount: stays.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => InkWell(
                  borderRadius: BorderRadius.circular(LuxRadius.card),
                  onTap: () => Navigator.pop(ctx, stays[i]),
                  child: PlanServiceTile(service: stays[i], tags: const []),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null) controller.setStay(picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final plan = c.plan;
    if (plan.nights == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: ServiceLabels.category(ServiceCategory.stay),
          padding: const EdgeInsets.only(bottom: 10),
        ),
        if (plan.stays.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _card(context),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    Loc.alized.no_stay,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 14),
                  ),
                ),
                if (c.editable)
                  TextButton(
                    onPressed: () => _choose(context),
                    child: Text(Loc.alized.choose_stay),
                  ),
              ],
            ),
          )
        else
          for (var i = 0; i < plan.stays.length; i++) ...[
            _StayCard(
              controller: c,
              index: i,
              onChange: () => _choose(context),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _StayCard extends StatelessWidget {
  const _StayCard({
    required this.controller,
    required this.index,
    required this.onChange,
  });

  final PlanController controller;
  final int index;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final stay = c.plan.stays[index];
    final s = stay.service;
    final cost = stay.nightly * stay.rooms * stay.nights;
    final b = context.brand;

    return Container(
      decoration: _card(context),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The photo fills the top of the card; the name sits on it.
          SizedBox(
            height: 132,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ServicePhoto.of(s, icon: ServiceLabels.iconFor(s)),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.3, 1],
                      colors: [Color(0x00000000), Color(0xD9000000)],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 12,
                  child: Text(
                    s.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles(context)
                        .cardName(fontSize: 22)
                        .copyWith(color: Colors.white, height: 1.1),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      ServiceLabels.money(cost),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: LuxColors.charcoal,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Loc.alized.n_nights(stay.nights)} · ${Loc.alized.n_rooms(stay.rooms)}',
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 13),
                ),
                if (c.editable) ...[
                  if (s.rooms.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final r in s.rooms)
                          PlanChoiceChip(
                            label:
                                '${r.name} · ${ServiceLabels.money(r.price)}',
                            selected: stay.room == r,
                            onTap: () => c.updateStay(
                              index,
                              (x) => x.copyWith(room: x.room == r ? null : r),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(height: 1, color: b.divider),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 8,
                    spacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StepButton(
                            icon: Icons.remove,
                            enabled: stay.rooms > 1,
                            semanticLabel: Loc.alized.n_rooms(stay.rooms - 1),
                            onTap: () => c.updateStay(
                              index,
                              (x) => x.copyWith(rooms: x.rooms - 1),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              Loc.alized.n_rooms(stay.rooms),
                              style: TextStyles(context).regular().copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          StepButton(
                            icon: Icons.add,
                            enabled: stay.rooms < c.plan.party.size,
                            semanticLabel: Loc.alized.n_rooms(stay.rooms + 1),
                            onTap: () => c.updateStay(
                              index,
                              (x) => x.copyWith(rooms: x.rooms + 1),
                            ),
                          ),
                        ],
                      ),
                      PillButton(
                        label: Loc.alized.change_stay,
                        onTap: onChange,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How the traveller gets about: simple transfers, a car with a driver, or a
/// car to drive. One choice for the trip, set the way the stay is.
class PlanTransportSection extends StatelessWidget {
  const PlanTransportSection({super.key, required this.controller});

  final PlanController controller;

  static const modes = [
    TransportMode.transfer,
    TransportMode.withDriver,
    TransportMode.selfDrive,
  ];

  /// The service that stands for [mode] at a destination: the hire car rather
  /// than "own transport", which isn't a booking.
  static ServiceItem? serviceFor(int destinationId, TransportMode mode) {
    final all = Catalogue.services(
      category: ServiceCategory.transport,
      destinationId: destinationId,
    ).where((s) => s.transportMode == mode && s.subtype != 'own_transport');
    return all.firstOrNull;
  }

  static String modeLabel(TransportMode m) => switch (m) {
    TransportMode.transfer => Loc.alized.transport_mode_transfer,
    TransportMode.withDriver => Loc.alized.transport_mode_driver,
    TransportMode.selfDrive => Loc.alized.transport_mode_self,
    TransportMode.pass => Loc.alized.transport_pass,
  };

  /// The same, short enough for three chips to share a line.
  static String shortLabel(TransportMode m) => switch (m) {
    TransportMode.transfer => Loc.alized.transport_short_transfer,
    TransportMode.withDriver => Loc.alized.transport_short_driver,
    TransportMode.selfDrive => Loc.alized.transport_short_self,
    TransportMode.pass => Loc.alized.transport_pass,
  };

  static String modeHint(TransportMode m) => switch (m) {
    TransportMode.transfer => Loc.alized.transport_mode_transfer_sub,
    TransportMode.withDriver => Loc.alized.transport_mode_driver_sub,
    TransportMode.selfDrive => Loc.alized.transport_mode_self_sub,
    TransportMode.pass => Loc.alized.cat_transport_sub,
  };

  static IconData modeIcon(TransportMode m) => switch (m) {
    TransportMode.transfer => Icons.airport_shuttle_outlined,
    TransportMode.withDriver => Icons.badge_outlined,
    TransportMode.selfDrive => Icons.directions_car_outlined,
    TransportMode.pass => Icons.confirmation_number_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final plan = c.plan;
    final options = [
      for (final m in modes)
        if (serviceFor(plan.destination.id, m) case final s?) (m, s),
    ];
    if (options.isEmpty && plan.transports.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: Loc.alized.plan_transport_title,
          subtitle: Loc.alized.plan_transport_sub,
          padding: const EdgeInsets.only(bottom: 10),
        ),
        if (plan.transports.isEmpty)
          for (final (mode, service) in options) ...[
            _ModeTile(
              mode: mode,
              service: service,
              enabled: c.editable,
              onTap: () => c.setTransport(service),
            ),
            const SizedBox(height: 10),
          ]
        else
          for (var i = 0; i < plan.transports.length; i++) ...[
            _TransportCard(controller: c, index: i, options: options),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.mode,
    required this.service,
    required this.enabled,
    required this.onTap,
  });

  final TransportMode mode;
  final ServiceItem service;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final perTrip = mode == TransportMode.transfer;
    final from = perTrip
        ? (service.pricePerTrip ?? service.price)
        : service.price;
    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _card(context),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: b.fill,
                borderRadius: BorderRadius.circular(LuxRadius.small + 2),
              ),
              child: Icon(
                PlanTransportSection.modeIcon(mode),
                color: b.accentText,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    PlanTransportSection.modeLabel(mode),
                    style: TextStyles(context).cardName(fontSize: 19),
                  ),
                  Text(
                    PlanTransportSection.modeHint(mode),
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Loc.alized.transport_from_price(ServiceLabels.money(from)),
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  perTrip ? Loc.alized.unit_per_trip : Loc.alized.unit_per_day,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TransportCard extends StatelessWidget {
  const _TransportCard({
    required this.controller,
    required this.index,
    required this.options,
  });

  final PlanController controller;
  final int index;
  final List<(TransportMode, ServiceItem)> options;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final plan = c.plan;
    final t = plan.transports[index];
    final b = context.brand;
    final people = plan.party.size;
    final tooSmall =
        t.vehicle?.capacity != null && people > t.vehicle!.capacity!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _card(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: b.fill,
                  borderRadius: BorderRadius.circular(LuxRadius.small + 2),
                ),
                child: Icon(
                  PlanTransportSection.modeIcon(t.mode),
                  color: b.accentText,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      PlanTransportSection.modeLabel(t.mode),
                      style: TextStyles(context).cardName(fontSize: 20),
                    ),
                    Text(
                      t.perTrip
                          ? Loc.alized.n_transfers(t.trips)
                          : '${Loc.alized.n_days(t.days)}'
                                '${t.vehicle != null ? ' · ${t.vehicle!.name}' : ''}',
                      style: TextStyles(
                        context,
                      ).description().copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              Text(
                ServiceLabels.money(t.cost),
                style: TextStyles(context).price(fontSize: 22),
              ),
            ],
          ),
          if (c.editable && options.length > 1) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (mode, service) in options)
                  PlanChoiceChip(
                    label: PlanTransportSection.shortLabel(mode),
                    selected: t.mode == mode,
                    onTap: () =>
                        c.setTransport(service, days: t.days, trips: t.trips),
                  ),
              ],
            ),
          ],
          if (c.editable && !t.perTrip && t.service.vehicles.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                // Only what seats the party (and the one chosen, if not).
                for (final v in t.service.vehicles)
                  if (v == t.vehicle ||
                      v.fits(people) ||
                      !t.service.vehicles.any((x) => x.fits(people)))
                    PlanChoiceChip(
                      label: v.capacity == null
                          ? v.name
                          : '${v.name} · ${Loc.alized.n_seats(v.capacity!)}',
                      selected: t.vehicle == v,
                      onTap: () => c.updateTransport(
                        index,
                        (x) => x.copyWith(vehicle: v),
                      ),
                    ),
              ],
            ),
          ],
          if (tooSmall) ...[
            const SizedBox(height: 10),
            Text(
              Loc.alized.fit_vehicle,
              style: TextStyles(context).regular().copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: b.error,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(height: 1, color: b.divider),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            spacing: 8,
            children: [
              if (c.editable)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StepButton(
                      icon: Icons.remove,
                      enabled: (t.perTrip ? t.trips : t.days) > 1,
                      semanticLabel: t.perTrip
                          ? Loc.alized.n_transfers(t.trips - 1)
                          : Loc.alized.n_days(t.days - 1),
                      onTap: () => c.updateTransport(
                        index,
                        (x) => x.perTrip
                            ? x.copyWith(trips: x.trips - 1)
                            : x.copyWith(days: x.days - 1),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        t.perTrip
                            ? Loc.alized.n_transfers(t.trips)
                            : Loc.alized.n_days(t.days),
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    StepButton(
                      icon: Icons.add,
                      enabled: t.perTrip
                          ? t.trips < 12
                          : t.days < plan.dayCount,
                      semanticLabel: t.perTrip
                          ? Loc.alized.n_transfers(t.trips + 1)
                          : Loc.alized.n_days(t.days + 1),
                      onTap: () => c.updateTransport(
                        index,
                        (x) => x.perTrip
                            ? x.copyWith(trips: x.trips + 1)
                            : x.copyWith(days: x.days + 1),
                      ),
                    ),
                  ],
                ),
              if (c.editable)
                PillButton(
                  label: Loc.alized.remove_transport,
                  onTap: () => c.removeTransport(index),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Things added to the trip but not yet put on a day.
class PlanTray extends StatelessWidget {
  const PlanTray({super.key, required this.controller});

  final PlanController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final plan = c.plan;
    if (plan.unscheduled.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: Loc.alized.unscheduled,
          subtitle: Loc.alized.unscheduled_hint,
          padding: const EdgeInsets.only(bottom: 10),
        ),
        for (final item in plan.unscheduled) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: _card(context),
            child: Row(
              children: [
                ServicePhoto.of(
                  item.service,
                  icon: ServiceLabels.iconFor(item.service),
                  width: 52,
                  height: 52,
                  radius: LuxRadius.small,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.service.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles(
                          context,
                        ).cardName(fontSize: 17).copyWith(height: 1.15),
                      ),
                      Text(
                        ServiceLabels.price(item.service),
                        style: TextStyles(
                          context,
                        ).description().copyWith(fontSize: 12.5),
                      ),
                      if (c.editable)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: PillButton(
                            label: Loc.alized.place_on_day,
                            onTap: () async {
                              final choice = await MoveSheet.show(
                                context,
                                c.plan,
                                item,
                                allowUnscheduled: false,
                              );
                              if (choice?.day != null) {
                                c.moveItem(
                                  item.id,
                                  toDay: choice!.day,
                                  slot: choice.slot,
                                );
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                if (c.editable)
                  IconButton(
                    tooltip: Loc.alized.item_remove,
                    icon: Icon(Icons.close, color: context.brand.textSecondary),
                    onPressed: () => c.removeItem(item.id),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
