import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/addon_sheet.dart';
import 'package:luxsav_companion/widgets/addon_tile.dart';
import 'package:luxsav_companion/widgets/lux_pickers.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/services/plan_fit.dart';
import 'package:luxsav_companion/services/plan_ops.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/traveller_avatar.dart';

const _sheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
);

/// A bottom sheet in the app's usual style.
Future<T?> showPlanSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.brand.surface,
      shape: _sheetShape,
      builder: builder,
    );

/// A small coloured chip. Green for good news, red for a problem, gold for
/// something to know.
class PlanChip extends StatelessWidget {
  const PlanChip(this.label, {super.key, this.tone = PlanChipTone.neutral});

  final String label;
  final PlanChipTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      PlanChipTone.good => (
        context.brand.ink.withValues(alpha: 0.12),
        AppTheme.isLightMode ? context.brand.ink : LuxColors.gold,
      ),
      PlanChipTone.problem => (
        context.brand.error.withValues(alpha: 0.10),
        context.brand.error,
      ),
      PlanChipTone.note => (
        LuxColors.gold.withValues(alpha: 0.25),
        context.brand.accentText,
      ),
      PlanChipTone.neutral => (context.brand.fill, context.brand.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Text(
        label,
        style: TextStyles(context).regular().copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

enum PlanChipTone { good, problem, note, neutral }

/// The fit chips for one service in one place.
class FitChips extends StatelessWidget {
  const FitChips(this.tags, {super.key});

  final List<FitTag> tags;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final t in tags)
        PlanChip(
          PlanTexts.fit(t),
          tone: t.isProblem
              ? PlanChipTone.problem
              : t.isGood
              ? PlanChipTone.good
              : PlanChipTone.note,
        ),
    ],
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Who's going

/// The result of the "Who's going?" sheet. [who] null means everyone; a
/// wrapper is needed because "dismissed" is also null.
class WhoChoice {
  const WhoChoice(this.who);
  final Set<String>? who;
}

/// Tick who is doing an activity. This is how a group splits up: two people
/// zipline while the other three take the walking tour.
class WhoIsGoingSheet extends StatefulWidget {
  const WhoIsGoingSheet({
    super.key,
    required this.party,
    required this.initial,
    this.service,
  });

  final Party party;

  /// Null means everyone.
  final Set<String>? initial;

  /// When given, age and group-size limits are checked as people are ticked.
  final ServiceItem? service;

  static Future<WhoChoice?> show(
    BuildContext context,
    Party party,
    Set<String>? initial, {
    ServiceItem? service,
  }) => showPlanSheet<WhoChoice>(
    context,
    (_) => WhoIsGoingSheet(party: party, initial: initial, service: service),
  );

  @override
  State<WhoIsGoingSheet> createState() => _WhoIsGoingSheetState();
}

class _WhoIsGoingSheetState extends State<WhoIsGoingSheet> {
  late Set<String> _selected = {...(widget.initial ?? widget.party.ids)};

  Party get party => widget.party;

  void _toggle(String id) => setState(() {
    _selected.contains(id) ? _selected.remove(id) : _selected.add(id);
  });

  /// What is wrong with this selection, if anything.
  List<String> get _problems {
    final s = widget.service;
    if (s == null) return const [];
    final out = <String>[];
    for (final t in party.travellers) {
      if (_selected.contains(t.id) &&
          s.minAge != null &&
          t.effectiveAge < s.minAge!) {
        out.add(Loc.alized.fit_under_age(party.label(t.id), s.minAge!));
      }
    }
    if (_selected.isNotEmpty && s.isExperience) {
      if (_selected.length > s.maxPax || _selected.length < s.minPax) {
        out.add(Loc.alized.fit_group_size(s.minPax, s.maxPax));
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final lead = party.travellers.firstWhere(
      (t) => t.isLead,
      orElse: () => party.travellers.first,
    );
    final problems = _problems;
    final everyone = _selected.length == party.size;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 2),
              child: Text(
                Loc.alized.whos_going,
                style: TextStyles(context).heading(fontSize: 28),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                Loc.alized.whos_going_hint,
                style: TextStyles(context).description().copyWith(fontSize: 13),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 6),
              child: Wrap(
                spacing: 8,
                children: [
                  _Choice(
                    label: Loc.alized.everyone,
                    selected: everyone,
                    onTap: () => setState(() => _selected = party.ids.toSet()),
                  ),
                  if (party.size > 1)
                    _Choice(
                      label: Loc.alized.just_me,
                      selected:
                          _selected.length == 1 && _selected.contains(lead.id),
                      onTap: () => setState(() => _selected = {lead.id}),
                    ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
                children: [
                  for (var i = 0; i < party.size; i++)
                    _PersonRow(
                      traveller: party.travellers[i],
                      index: i,
                      label: party.label(party.travellers[i].id),
                      selected: _selected.contains(party.travellers[i].id),
                      tooYoung:
                          widget.service?.minAge != null &&
                          party.travellers[i].effectiveAge <
                              widget.service!.minAge!,
                      onTap: () => _toggle(party.travellers[i].id),
                    ),
                ],
              ),
            ),
            if (problems.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
                child: _ProblemLines(problems),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
              child: CommonButton(
                buttonText: Loc.alized.apply,
                isClickable: _selected.isNotEmpty,
                onTap: _selected.isEmpty
                    ? null
                    : () => Navigator.pop(
                        context,
                        WhoChoice(PlanOps.normalizeWho(_selected, party)),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Problems as red sentences, since they are too long to be chips.
class _ProblemLines extends StatelessWidget {
  const _ProblemLines(this.problems);

  final List<String> problems;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final p in problems)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, size: 16, color: context.brand.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  p,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 12.5,
                    color: context.brand.error,
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.traveller,
    required this.index,
    required this.label,
    required this.selected,
    required this.tooYoung,
    required this.onTap,
  });

  final Traveller traveller;
  final int index;
  final String label;
  final bool selected;
  final bool tooYoung;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final detail = traveller.isChild
        ? '${Loc.alized.kind_child} · ${Loc.alized.age_n(traveller.effectiveAge)}'
        : Loc.alized.kind_adult;
    return Semantics(
      checked: selected,
      label: '$label, $detail',
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.small),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              TravellerAvatar(traveller: traveller, index: index, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyles(context).regular().copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      detail,
                      style: TextStyles(context).description().copyWith(
                        fontSize: 12.5,
                        color: tooYoung && selected
                            ? context.brand.error
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              ExcludeSemantics(
                child: Checkbox(
                  value: selected,
                  onChanged: (_) => onTap(),
                  activeColor: context.brand.primary,
                  checkColor: context.brand.onPrimary,
                  side: BorderSide(color: context.brand.hairline, width: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? context.brand.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? context.brand.primary : context.brand.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Icon(Icons.check, size: 15, color: context.brand.onPrimary),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                style: TextStyles(context).regular().copyWith(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected
                      ? context.brand.onPrimary
                      : context.brand.text,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A selectable chip, shared by the move and add sheets.
class PlanChoiceChip extends StatelessWidget {
  const PlanChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      _Choice(label: label, selected: selected, onTap: onTap);
}

// ─────────────────────────────────────────────────────────────────────────────
// Move

class MoveChoice {
  const MoveChoice(this.day, this.slot);

  /// Null means the unscheduled tray.
  final int? day;
  final DaySlot? slot;
}

/// Pick a day and slot for an activity, or park it in the tray.
class MoveSheet extends StatefulWidget {
  const MoveSheet({
    super.key,
    required this.plan,
    required this.item,
    this.allowUnscheduled = true,
  });

  final TripPlan plan;
  final PlanItem item;
  final bool allowUnscheduled;

  static Future<MoveChoice?> show(
    BuildContext context,
    TripPlan plan,
    PlanItem item, {
    bool allowUnscheduled = true,
  }) => showPlanSheet<MoveChoice>(
    context,
    (_) =>
        MoveSheet(plan: plan, item: item, allowUnscheduled: allowUnscheduled),
  );

  @override
  State<MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<MoveSheet> {
  late int? _day = PlanOps.dayOf(widget.plan, widget.item.id) ?? 0;
  late DaySlot _slot = widget.item.slot;
  bool _tray = false;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final without = PlanOps.removeItem(plan, widget.item.id);
    final tags = _tray || _day == null
        ? const <FitTag>[]
        : PlanFit.tags(
            without,
            widget.item.service,
            day: _day!,
            slot: _slot,
            who: widget.item.who,
            auto: false,
          );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Loc.alized.move_to_title,
              style: TextStyles(context).heading(fontSize: 28),
            ),
            const SizedBox(height: 4),
            Text(
              widget.item.service.name,
              style: TextStyles(context).description().copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: 16),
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
                    selected: !_tray && _day == d,
                    onTap: () => setState(() {
                      _tray = false;
                      _day = d;
                    }),
                  ),
                if (widget.allowUnscheduled)
                  PlanChoiceChip(
                    label: Loc.alized.decide_later,
                    selected: _tray,
                    onTap: () => setState(() => _tray = true),
                  ),
              ],
            ),
            if (!_tray) ...[
              const SizedBox(height: 18),
              Text(
                Loc.alized.when_label,
                style: TextStyles(context).bold().copyWith(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in DaySlot.values)
                    PlanChoiceChip(
                      label: PlanTexts.slot(s),
                      selected: _slot == s,
                      onTap: () => setState(() => _slot = s),
                    ),
                ],
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 14),
                FitChips(tags),
              ],
            ],
            const SizedBox(height: 20),
            CommonButton(
              buttonText: Loc.alized.apply,
              onTap: () => Navigator.pop(
                context,
                _tray ? const MoveChoice(null, null) : MoveChoice(_day, _slot),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Swap

/// Similar things to swap an activity for, cheapest difference first.
class SwapSheet extends StatelessWidget {
  const SwapSheet({super.key, required this.plan, required this.item});

  final TripPlan plan;
  final PlanItem item;

  static Future<ServiceItem?> show(
    BuildContext context,
    TripPlan plan,
    PlanItem item,
  ) => showPlanSheet<ServiceItem>(
    context,
    (_) => SwapSheet(plan: plan, item: item),
  );

  @override
  Widget build(BuildContext context) {
    final current = item.service;
    final day = PlanOps.dayOf(plan, item.id);
    final without = PlanOps.removeItem(plan, item.id);
    final candidates =
        Catalogue.services(
              category: current.category,
              destinationId: current.destinationId,
            )
            .where(
              (s) =>
                  s.id != current.id &&
                  s.subtype == current.subtype &&
                  (current.category != ServiceCategory.activity ||
                      s.isFullDay == current.isFullDay),
            )
            .toList()
          ..sort(
            (a, b) => (a.price - current.price).abs().compareTo(
              (b.price - current.price).abs(),
            ),
          );

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 2),
            child: Text(
              Loc.alized.item_swap,
              style: TextStyles(context).heading(fontSize: 28),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              current.name,
              style: TextStyles(context).description().copyWith(fontSize: 13.5),
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 20),
              itemCount: candidates.length.clamp(0, 12),
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final s = candidates[i];
                final tags = day == null
                    ? const <FitTag>[]
                    : PlanFit.tags(
                        without,
                        s,
                        day: day,
                        slot: item.slot,
                        who: item.who,
                        auto: false,
                      );
                return InkWell(
                  borderRadius: BorderRadius.circular(LuxRadius.card),
                  onTap: () => Navigator.pop(context, s),
                  child: PlanServiceTile(service: s, tags: tags),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A service as a row in a picker: photo, name, price, and fit chips.
class PlanServiceTile extends StatelessWidget {
  const PlanServiceTile({
    super.key,
    required this.service,
    required this.tags,
    this.priceLine,
    this.selected = false,
    this.leading,
  });

  final ServiceItem service;
  final List<FitTag> tags;

  /// Replaces the per-person price, e.g. "US$ 176 for 2".
  final String? priceLine;
  final bool selected;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: context.brand.surface,
      borderRadius: BorderRadius.circular(LuxRadius.card),
      border: selected
          ? Border.all(color: context.brand.primary, width: 1.5)
          : context.brand.hairlineBorder,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 8)],
        ServicePhoto.of(
          service,
          icon: ServiceLabels.iconFor(service),
          width: 64,
          height: 64,
          radius: LuxRadius.small,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                service.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyles(
                  context,
                ).cardName(fontSize: 18).copyWith(height: 1.15),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  if (ServiceLabels.duration(service).isNotEmpty)
                    ServiceLabels.duration(service),
                  priceLine ?? ServiceLabels.price(service),
                ].join(' · '),
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 12.5),
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 6),
                FitChips(tags),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Item actions

enum _Act {
  who,
  move,
  time,
  swap,
  note,
  lock,
  unschedule,
  remove,
  details,
  vehicle,
}

class _ActResult {
  const _ActResult(this.act, {this.vehicle});
  final _Act act;
  final Vehicle? vehicle;
}

/// The actions for one activity in a plan: who's going, move, swap, note,
/// lock, remove. Opens the follow-up sheet for whichever is chosen.
class PlanItemActions {
  PlanItemActions._();

  static Future<void> open(
    BuildContext context,
    PlanController c,
    PlanItem item,
  ) async {
    final result = await showPlanSheet<_ActResult>(
      context,
      (_) => _ItemSheet(
        plan: c.plan,
        item: item,
        editable: c.editable,
        onExtras: (e, qty) => c.setExtras(item.id, e, qty: qty),
      ),
    );
    if (result == null || !context.mounted) return;
    final plan = c.plan;

    switch (result.act) {
      case _Act.who:
        final choice = await WhoIsGoingSheet.show(
          context,
          plan.party,
          item.who,
          service: item.service,
        );
        if (choice != null) c.setWho(item.id, choice.who);
      case _Act.move:
        final choice = await MoveSheet.show(context, plan, item);
        if (choice != null) {
          c.moveItem(item.id, toDay: choice.day, slot: choice.slot);
        }
      case _Act.time:
        final picked = await LuxTimePicker.show(
          context,
          initialMinutes: item.start,
          title: item.service.name,
        );
        if (picked != null) c.setStartTime(item.id, picked);
      case _Act.swap:
        final s = await SwapSheet.show(context, plan, item);
        if (s != null) c.swapItem(item.id, s);
      case _Act.note:
        final text = await askNote(context, item.note);
        if (text != null) c.setNote(item.id, text);
      case _Act.lock:
        c.toggleLock(item.id);
      case _Act.unschedule:
        c.moveItem(item.id);
      case _Act.vehicle:
        c.setVehicle(item.id, result.vehicle);
      case _Act.remove:
        c.removeItem(item.id);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(Loc.alized.removed_item(item.service.name)),
              action: SnackBarAction(label: Loc.alized.undo, onPressed: c.undo),
            ),
          );
      case _Act.details:
        Get.to(() => ServiceDetailScreen(item: item.service));
    }
  }

  /// A small dialog for a free-text note. Null if cancelled.
  static Future<String?> askNote(
    BuildContext context,
    String current, {
    String? title,
  }) {
    final controller = TextEditingController(text: current);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.brand.surface,
        title: Text(
          title ??
              (current.isEmpty
                  ? Loc.alized.item_note_add
                  : Loc.alized.item_note_edit),
          style: TextStyles(ctx).heading(fontSize: 24),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: Loc.alized.day_note_hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(Loc.alized.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(Loc.alized.save),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }
}

class _ItemSheet extends StatelessWidget {
  const _ItemSheet({
    required this.plan,
    required this.item,
    required this.editable,
    this.onExtras,
  });

  final TripPlan plan;
  final PlanItem item;
  final bool editable;

  /// Called as soon as the traveller picks or drops an option, or changes
  /// how many take it.
  final void Function(Set<int> extras, Map<int, int> qty)? onExtras;

  @override
  Widget build(BuildContext context) {
    var chosen = item.extras;
    var qty = {...item.extraQty};
    final s = item.service;
    final people = item.participants(plan.party).length;

    Widget action(
      IconData icon,
      String label,
      _Act act, {
      bool danger = false,
    }) => InkWell(
      onTap: () => Navigator.pop(context, _ActResult(act)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: danger ? context.brand.error : context.brand.primary,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyles(context).regular().copyWith(
                  fontSize: 15.5,
                  color: danger ? context.brand.error : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.name,
              style: TextStyles(
                context,
              ).heading(fontSize: 26).copyWith(height: 1.1),
            ),
            const SizedBox(height: 4),
            Text(
              [
                '${PlanTexts.slot(item.slot)} · ${PlanTexts.time(item.start)}',
                if (ServiceLabels.duration(s).isNotEmpty)
                  ServiceLabels.duration(s),
                PlanTexts.going(plan, item),
              ].join(' · '),
              style: TextStyles(context).description().copyWith(fontSize: 13),
            ),
            const SizedBox(height: 8),
            // The experience's paid add-ons (lunch instead of breakfast, a
            // longer flight…): ticked ones are priced into the trip and booked
            // with it. A free one is what the price includes.
            if (s.addons.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Options',
                style: TextStyles(context).bold().copyWith(fontSize: 14),
              ),
              const SizedBox(height: 8),
              // Choosing applies at once and the sheet stays open, so the
              // traveller can compare boats or meals without starting over.
              StatefulBuilder(
                builder: (context, setLocal) => Column(
                  children: [
                    for (final a in s.addons)
                      AddonTile(
                        addon: a,
                        fallback: s.image,
                        fallbackSizes: s.imageSizes,
                        selected: chosen.contains(a.key),
                        people: a.perPerson && chosen.contains(a.key)
                            ? AddonChoice.takers(a, people, qty)
                            : null,
                        partySize: people,
                        // Opens in full to read, then taken for how many.
                        onTap: editable
                            ? () async {
                                final on = chosen.contains(a.key);
                                final pick = await AddonSheet.show(
                                  context,
                                  addon: a,
                                  fallback: s.image,
                                  fallbackSizes: s.imageSizes,
                                  selected: on,
                                  people: AddonChoice.takers(a, people, qty),
                                  partySize: people,
                                );
                                if (pick == null || !context.mounted) return;
                                final next = pick.take == on
                                    ? chosen
                                    : AddonChoice.toggle(s.addons, chosen, a);
                                final nextQty = {...qty};
                                if (pick.take && pick.people < people) {
                                  nextQty[a.key] = pick.people;
                                } else {
                                  nextQty.remove(a.key);
                                }
                                setLocal(() {
                                  chosen = next;
                                  qty = nextQty;
                                });
                                onExtras?.call(next, nextQty);
                              }
                            : null,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (editable) ...[
              if (plan.party.size > 1 && s.isExperience)
                action(Icons.groups_outlined, Loc.alized.whos_going, _Act.who),
              action(Icons.event_outlined, Loc.alized.item_move, _Act.move),
              if (s.isExperience)
                action(Icons.schedule, Loc.alized.item_start_time, _Act.time),
              if (s.category != ServiceCategory.package)
                action(Icons.swap_horiz, Loc.alized.item_swap, _Act.swap),
              action(
                Icons.sticky_note_2_outlined,
                item.note.isEmpty
                    ? Loc.alized.item_note_add
                    : Loc.alized.item_note_edit,
                _Act.note,
              ),
              action(
                item.locked ? Icons.lock_open : Icons.lock_outline,
                item.locked ? Loc.alized.item_unlock : Loc.alized.item_lock,
                _Act.lock,
              ),
              action(
                Icons.inbox_outlined,
                Loc.alized.item_unschedule,
                _Act.unschedule,
              ),
            ],
            action(Icons.info_outline, Loc.alized.item_details, _Act.details),
            if (editable)
              action(
                Icons.delete_outline,
                Loc.alized.item_remove,
                _Act.remove,
                danger: true,
              ),
            if (editable && s.vehicles.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                Loc.alized.vehicles,
                style: TextStyles(context).bold().copyWith(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Only what seats the party (and the one chosen, if not).
                  for (final v in s.vehicles)
                    if (v == item.vehicle ||
                        v.fits(people) ||
                        !s.vehicles.any((x) => x.fits(people)))
                      PlanChoiceChip(
                        label:
                            '${v.name}${v.capacity != null ? ' · ${Loc.alized.n_seats(v.capacity!)}' : ''}',
                        selected: item.vehicle == v,
                        onTap: () => Navigator.pop(
                          context,
                          _ActResult(_Act.vehicle, vehicle: v),
                        ),
                      ),
                ],
              ),
              if (item.vehicle?.capacity != null &&
                  people > item.vehicle!.capacity!)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: PlanChip(
                    Loc.alized.fit_vehicle,
                    tone: PlanChipTone.problem,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
