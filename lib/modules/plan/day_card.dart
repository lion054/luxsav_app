import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/widgets/meal_suggestion.dart';
import 'package:luxsav_companion/modules/plan/add_to_slot_sheet.dart';
import 'package:luxsav_companion/modules/plan/day_context.dart';
import 'package:luxsav_companion/modules/plan/plan_sheets.dart';
import 'package:luxsav_companion/modules/tanova/day/day_extras.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/widgets/pill_button.dart';
import 'package:luxsav_companion/widgets/traveller_avatar.dart';

enum _DayAction { addAfter, copy, note, clear, remove }

/// One day of a plan, as a cover photo with the date and price. Tap it to open
/// the day: a plain list of stops with photos, times and who is going, and one
/// Add button. Days you are not working on stay closed, so the whole trip can
/// be seen at a glance.
class PlanDayCard extends StatefulWidget {
  const PlanDayCard({
    super.key,
    required this.controller,
    required this.index,
    this.day,
  });

  final PlanController controller;
  final int index;

  /// Set when the plan is a day out: stops are numbered to match the map, with
  /// travel between them and a warning for any that rain would spoil.
  final DayContext? day;

  @override
  State<PlanDayCard> createState() => _PlanDayCardState();
}

class _PlanDayCardState extends State<PlanDayCard> {
  /// The first day starts open (so does a day out, which has only one).
  late bool _open = widget.index == 0 || widget.day != null;

  PlanController get controller => widget.controller;
  int get index => widget.index;

  /// A photo for the cover: the first stop that has one, else the place.
  String? _coverImage(TripPlan plan, List<PlanItem> items) {
    for (final i in items) {
      if (i.service.image != null) return i.service.image;
    }
    return plan.destination.image;
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final plan = c.plan;
    final planDay = plan.days[index];
    final viewAs = c.viewAs;

    bool visible(PlanItem i) =>
        viewAs == null || i.participants(plan.party).any((t) => t.id == viewAs);

    final items = [
      for (final i in planDay.sorted)
        if (visible(i)) i,
    ];
    final total = viewAs == null
        ? c.quote.forDay(index)
        : c.quote.forDayTraveller(index, viewAs);
    final dayOut = widget.day != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (dayOut)
          _slimHeader(context, plan, total, items.length)
        else
          _cover(context, plan, planDay, items, total),
        if (planDay.note.isNotEmpty && (_open || dayOut))
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
            child: InkWell(
              onTap: c.editable ? () => _editNote(context) : null,
              child: Text(
                planDay.note,
                style: TextStyles(context).description().copyWith(
                  fontSize: 13.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          alignment: Alignment.topCenter,
          child: (_open || dayOut)
              ? _stops(context, items)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  /// The photo header. Tapping it opens or closes the day.
  Widget _cover(
    BuildContext context,
    TripPlan plan,
    PlanDay planDay,
    List<PlanItem> items,
    double total,
  ) {
    final b = context.brand;
    final image = _coverImage(plan, items);
    final count = items.length;
    return Semantics(
      button: true,
      expanded: _open,
      label:
          '${PlanTexts.day(index)}, ${PlanTexts.date(plan.dateOf(index))}, ${Loc.alized.day_n_things(count)}',
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => setState(() => _open = !_open),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: _open ? 132 : 112,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: b.ink),
                  if (image != null) AdaptiveImage(image, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.1, 0.95],
                        colors: [Color(0x26000000), Color(0xD9000000)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                PlanTexts.date(
                                  plan.dateOf(index),
                                ).toUpperCase(),
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xE6FFFFFF),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                PlanTexts.day(index),
                                style: TextStyles(context)
                                    .heading(fontSize: 28)
                                    .copyWith(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                        _pill(Loc.alized.day_n_things(count)),
                        if (total > 0) ...[
                          const SizedBox(width: 6),
                          _pill(ServiceLabels.money(total)),
                        ],
                      ],
                    ),
                  ),
                  if (controller.editable)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: _dayMenu(context, plan),
                    ),
                  Positioned(
                    top: 14,
                    left: 16,
                    child: AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: LuxColors.charcoal,
      ),
    ),
  );

  /// The day's actions, on the cover.
  Widget _dayMenu(
    BuildContext context,
    TripPlan plan,
  ) => PopupMenuButton<_DayAction>(
    tooltip: '',
    color: context.brand.surface,
    onSelected: (a) => _onAction(context, a),
    child: Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.more_horiz, size: 20, color: LuxColors.charcoal),
    ),
    itemBuilder: (_) => [
      _menu(context, _DayAction.addAfter, Loc.alized.day_add_after),
      _menu(context, _DayAction.copy, Loc.alized.day_copy),
      _menu(context, _DayAction.note, Loc.alized.day_note),
      _menu(context, _DayAction.clear, Loc.alized.day_clear),
      if (plan.dayCount > 1)
        _menu(context, _DayAction.remove, Loc.alized.day_remove, danger: true),
    ],
  );

  /// A day out has its map above, so its header is only the count and price.
  Widget _slimHeader(
    BuildContext context,
    TripPlan plan,
    double total,
    int count,
  ) => Row(
    children: [
      Expanded(
        child: Text(
          Loc.alized.day_n_things(count),
          style: TextStyles(context).heading(fontSize: 24),
        ),
      ),
      if (total > 0)
        Text(
          ServiceLabels.money(total),
          style: TextStyles(context).regular().copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: context.brand.primary,
          ),
        ),
      if (controller.editable) ...[
        const SizedBox(width: 4),
        PopupMenuButton<_DayAction>(
          tooltip: '',
          icon: Icon(Icons.more_horiz, color: context.brand.textSecondary),
          color: context.brand.surface,
          onSelected: (a) => _onAction(context, a),
          itemBuilder: (_) => [
            _menu(context, _DayAction.copy, Loc.alized.day_copy),
            _menu(context, _DayAction.note, Loc.alized.day_note),
            _menu(context, _DayAction.clear, Loc.alized.day_clear),
          ],
        ),
      ],
    ],
  );

  /// The stops, in order, as a plain list.
  Widget _stops(BuildContext context, List<PlanItem> items) {
    final c = controller;
    final b = context.brand;
    final dayOut = widget.day != null;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
              child: Text(
                Loc.alized.issue_empty_day(index + 1),
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 13.5),
              ),
            ),
          for (var i = 0; i < items.length; i++) ...[
            if (dayOut)
              if (_before(items, i) case final prev?)
                TravelGap(from: prev, to: items[i]),
            PlanItemRow(
              controller: c,
              item: items[i],
              dayIndex: index,
              number: dayOut ? i + 1 : null,
              day: widget.day,
            ),
            if (dayOut)
              RainNotice(controller: c, item: items[i], day: widget.day!),
            if (i < items.length - 1)
              Divider(height: 1, thickness: 1, color: b.divider),
          ],
          if (c.editable) _addButton(context),
        ],
      ),
    );
  }

  /// The stop just before [i], when it ends before this one starts: two things
  /// at once (a split group) have no travel between them.
  static PlanItem? _before(List<PlanItem> items, int i) {
    if (i == 0) return null;
    final prev = items[i - 1];
    return prev.start + prev.service.hours * 60 <= items[i].start ? prev : null;
  }

  /// One Add button; it asks which part of the day.
  Widget _addButton(BuildContext context) {
    final b = context.brand;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: PopupMenuButton<DaySlot>(
        tooltip: Loc.alized.day_add,
        color: b.surface,
        onSelected: (s) => AddToSlotSheet.show(context, controller, index, s),
        itemBuilder: (_) => [
          for (final s in [
            DaySlot.morning,
            DaySlot.afternoon,
            DaySlot.evening,
            DaySlot.fullDay,
          ])
            PopupMenuItem(value: s, child: Text(PlanTexts.slot(s))),
        ],
        child: PillButton(label: Loc.alized.day_add, icon: Icons.add),
      ),
    );
  }

  PopupMenuItem<_DayAction> _menu(
    BuildContext context,
    _DayAction a,
    String label, {
    bool danger = false,
  }) => PopupMenuItem(
    value: a,
    child: Text(
      label,
      style: TextStyle(color: danger ? context.brand.error : null),
    ),
  );

  Future<void> _editNote(BuildContext context) async {
    final text = await PlanItemActions.askNote(
      context,
      controller.plan.days[index].note,
      title: Loc.alized.day_note,
    );
    if (text != null) controller.setDayNote(index, text);
  }

  void _onAction(BuildContext context, _DayAction a) {
    switch (a) {
      case _DayAction.addAfter:
        controller.addDay(after: index);
      case _DayAction.copy:
        controller.copyDay(index);
      case _DayAction.note:
        _editNote(context);
      case _DayAction.clear:
        controller.clearDay(index);
      case _DayAction.remove:
        controller.removeDay(index);
    }
  }
}

/// One stop: time, a photo, the name, how long, who is going, and the price.
/// Tap it for everything you can do to it.
class PlanItemRow extends StatelessWidget {
  const PlanItemRow({
    super.key,
    required this.controller,
    required this.item,
    required this.dayIndex,
    this.number,
    this.day,
  });

  final PlanController controller;
  final PlanItem item;
  final int dayIndex;

  /// The stop's number on the map, for a day out.
  final int? number;
  final DayContext? day;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final plan = c.plan;
    final s = item.service;
    final b = context.brand;
    final people = item.participants(plan.party);
    final everyone = item.isEveryone(plan.party);
    final issues = c.issuesForItem(item.id);
    final shown = issues.where((i) => i.isError).firstOrNull;
    final price = c.viewAs == null
        ? c.quote.forItem(item.id)
        : c.quote.forItemTraveller(item.id, c.viewAs!);
    final duration = ServiceLabels.duration(s);
    final small = TextStyles(context).description().copyWith(fontSize: 12.5);

    return Semantics(
      button: true,
      label:
          '${s.name}, ${PlanTexts.time(item.start)}, ${PlanTexts.going(plan, item)}',
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          onTap: () => PlanItemActions.open(context, c, item),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            decoration: shown == null
                ? null
                : BoxDecoration(
                    borderRadius: BorderRadius.circular(LuxRadius.card),
                    border: Border.all(color: b.error.withValues(alpha: 0.6)),
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 46,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (number != null && day != null) ...[
                            StopNumber(
                              number: number!,
                              day: day!,
                              itemId: item.id,
                            ),
                            const SizedBox(height: 6),
                          ],
                          Text(
                            PlanTexts.time(item.start),
                            style: TextStyles(context).regular().copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: b.accentText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (MealSuggestion.isMeal(s))
                      Expanded(
                        child: MealSuggestion(
                          service: s,
                          startMinutes: item.start,
                        ),
                      )
                    else ...[
                      ServicePhoto.of(
                        s,
                        icon: ServiceLabels.iconFor(s),
                        width: 60,
                        height: 60,
                        radius: 14,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyles(context)
                                        .cardName(fontSize: 17)
                                        .copyWith(height: 1.15),
                                  ),
                                ),
                                if (item.locked)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: Icon(
                                      Icons.lock_outline,
                                      size: 15,
                                      color: b.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                if (everyone ||
                                    people.length == plan.party.size)
                                  Icon(
                                    Icons.groups_outlined,
                                    size: 16,
                                    color: b.textSecondary,
                                  )
                                else
                                  AvatarStack(
                                    travellers: people,
                                    party: plan.party,
                                    size: 20,
                                    max: 4,
                                    ring: b.surface,
                                  ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    [
                                      if (duration.isNotEmpty) duration,
                                      if (item.vehicle != null)
                                        item.vehicle!.name,
                                      if (!everyone &&
                                          people.length != plan.party.size)
                                        PlanTexts.going(plan, item),
                                    ].join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: small,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 108),
                        child: Text(
                          s.subtype == 'restaurant'
                              ? ServiceLabels.price(s)
                              : s.price <= 0
                              ? Loc.alized.no_charge
                              : ServiceLabels.money(price),
                          textAlign: TextAlign.end,
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: b.text,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (item.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 46),
                    child: Text(
                      item.note,
                      style: small.copyWith(fontStyle: FontStyle.italic),
                    ),
                  ),
                if (shown != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 46),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.error_outline, size: 16, color: b.error),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            PlanTexts.issue(plan, shown),
                            style: TextStyles(context).regular().copyWith(
                              fontSize: 12.5,
                              color: b.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
