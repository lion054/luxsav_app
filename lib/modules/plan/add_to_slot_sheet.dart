import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/plan_sheets.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/services/plan_fit.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

enum _Tab { all, activities, dayTrips, transport, saved }

/// Add things to one day of a plan. Pick a slot, tick what you want, choose
/// who is doing it, and every row says up front whether it fits: "Fits
/// afternoon", "Clashes with the zipline", "Not for Leo (12+)", "Over budget by
/// US$40".
class AddToSlotSheet extends StatefulWidget {
  const AddToSlotSheet({
    super.key,
    required this.controller,
    required this.day,
    required this.slot,
    this.who,
  });

  final PlanController controller;
  final int day;
  final DaySlot slot;

  /// Start with these people chosen (e.g. someone with nothing to do while the
  /// others zipline). Null means everyone who can do each thing.
  final Set<String>? who;

  static Future<void> show(
    BuildContext context,
    PlanController controller,
    int day,
    DaySlot slot, {
    Set<String>? who,
  }) => showPlanSheet<void>(
    context,
    (_) => SizedBox(
      height: MediaQuery.of(context).size.height * 0.92,
      child: AddToSlotSheet(
        controller: controller,
        day: day,
        slot: slot,
        who: who,
      ),
    ),
  );

  @override
  State<AddToSlotSheet> createState() => _AddToSlotSheetState();
}

class _AddToSlotSheetState extends State<AddToSlotSheet> {
  late DaySlot _slot = widget.slot;
  _Tab _tab = _Tab.all;
  String _query = '';

  /// Chosen services, in the order they were ticked.
  final List<ServiceItem> _picked = [];

  /// Who the new items are for. With [_auto], each goes to everyone who can do
  /// it; otherwise to [_who] (null = everyone).
  late bool _auto = widget.who == null;
  late Set<String>? _who = widget.who;

  final _tagCache = <String, List<FitTag>>{};

  TripPlan get plan => widget.controller.plan;

  void _resetTags() => _tagCache.clear();

  List<ServiceItem> get _candidates {
    final all = Catalogue.services(destinationId: plan.destination.id)
        .where(
          (s) =>
              s.category == ServiceCategory.activity ||
              (s.category == ServiceCategory.transport &&
                  s.subtype != 'route_transfers'),
        )
        .toList();
    Iterable<ServiceItem> list = switch (_tab) {
      _Tab.all => all,
      _Tab.activities => all.where(
        (s) =>
            s.category == ServiceCategory.activity && s.subtype != 'day_trip',
      ),
      _Tab.dayTrips => all.where((s) => s.subtype == 'day_trip'),
      _Tab.transport => all.where(
        (s) => s.category == ServiceCategory.transport,
      ),
      _Tab.saved =>
        Get.isRegistered<SavedController>()
            ? Get.find<SavedController>().items.where(
                (s) =>
                    s.destinationId == plan.destination.id &&
                    (s.category == ServiceCategory.activity ||
                        s.category == ServiceCategory.transport),
              )
            : const <ServiceItem>[],
    };
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where(
        (s) =>
            s.name.toLowerCase().contains(q) ||
            s.type.toLowerCase().contains(q),
      );
    }
    // Things that usually run in this slot come first.
    final sorted = list.toList()
      ..sort((a, b) {
        final fa = a.slot == _slot || (a.isFullDay && _slot == DaySlot.fullDay);
        final fb = b.slot == _slot || (b.isFullDay && _slot == DaySlot.fullDay);
        if (fa != fb) return fa ? -1 : 1;
        return a.name.compareTo(b.name);
      });
    return sorted;
  }

  List<FitTag> _tags(ServiceItem s) => _tagCache.putIfAbsent(
    s.id,
    () => PlanFit.tags(
      plan,
      s,
      day: widget.day,
      slot: _slot,
      who: _who,
      auto: _auto,
    ),
  );

  String _priceLine(ServiceItem s) {
    final item = PlanFit.itemFor(plan, s, slot: _slot, who: _who, auto: _auto);
    final people = item.participants(plan.party).length;
    if (s.subtype == 'restaurant') return ServiceLabels.price(s);
    if (s.price <= 0) return Loc.alized.no_charge;
    return '${ServiceLabels.money(PricingService.current.itemPrice(item, plan.party))} · ${Loc.alized.n_going(people)}';
  }

  double get _pickedTotal => _picked.fold(0.0, (sum, s) {
    final item = PlanFit.itemFor(plan, s, slot: _slot, who: _who, auto: _auto);
    return sum + PricingService.current.itemPrice(item, plan.party);
  });

  Future<void> _chooseWho() async {
    final choice = await WhoIsGoingSheet.show(context, plan.party, _who);
    if (choice == null) return;
    setState(() {
      _who = choice.who;
      _auto = false;
      _resetTags();
    });
  }

  String get _whoLabel => _auto
      ? Loc.alized.everyone
      : _who == null
      ? Loc.alized.everyone
      : Loc.alized.x_of_y(_who!.length, plan.party.size);

  void _add() {
    widget.controller.addItems(
      widget.day,
      _slot,
      _picked,
      who: _who,
      auto: _auto,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final items = _candidates;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    Loc.alized.add_sheet_title(
                      widget.day + 1,
                      PlanTexts.slot(_slot),
                    ),
                    style: TextStyles(context).heading(fontSize: 26),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: TextStyles(context).regular().copyWith(fontSize: 15),
              decoration: InputDecoration(
                hintText: Loc.alized.search_activities,
                hintStyle: TextStyles(
                  context,
                ).description().copyWith(fontSize: 15),
                prefixIcon: Icon(
                  Icons.search,
                  color: context.brand.textSecondary,
                ),
                filled: true,
                fillColor: AppTheme.isLightMode
                    ? LuxColors.tint
                    : LuxColors.darkSurface,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(LuxRadius.control + 2),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              children: [
                for (final t in _Tab.values) ...[
                  PlanChoiceChip(
                    label: switch (t) {
                      _Tab.all => Loc.alized.tab_all,
                      _Tab.activities => ServiceLabels.category(
                        ServiceCategory.activity,
                      ),
                      _Tab.dayTrips => Loc.alized.day_trip,
                      _Tab.transport => ServiceLabels.category(
                        ServiceCategory.transport,
                      ),
                      _Tab.saved => Loc.alized.saved_tab,
                    },
                    selected: _tab == t,
                    onTap: () => setState(() => _tab = t),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              children: [
                for (final s in DaySlot.values) ...[
                  PlanChoiceChip(
                    label: PlanTexts.slot(s),
                    selected: _slot == s,
                    onTap: () => setState(() {
                      _slot = s;
                      _resetTags();
                    }),
                  ),
                  const SizedBox(width: 8),
                ],
                if (plan.party.size > 1)
                  ActionChip(
                    avatar: Icon(
                      Icons.groups_outlined,
                      size: 18,
                      color: context.brand.primary,
                    ),
                    label: Text('${Loc.alized.for_who}: $_whoLabel'),
                    onPressed: _chooseWho,
                    backgroundColor: context.brand.surface,
                    side: BorderSide(color: context.brand.primary),
                    labelStyle: TextStyles(context).regular().copyWith(
                      fontSize: 13.5,
                      color: context.brand.primary,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.search_off,
                    title: _tab == _Tab.saved
                        ? Loc.alized.saved_empty_title
                        : Loc.alized.nothing_to_add,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final s = items[i];
                      final on = _picked.any((p) => p.id == s.id);
                      return InkWell(
                        borderRadius: BorderRadius.circular(LuxRadius.card),
                        onTap: () => setState(() {
                          on
                              ? _picked.removeWhere((p) => p.id == s.id)
                              : _picked.add(s);
                        }),
                        child: PlanServiceTile(
                          service: s,
                          tags: _tags(s),
                          priceLine: _priceLine(s),
                          selected: on,
                          leading: Padding(
                            padding: const EdgeInsets.only(top: 18),
                            child: Icon(
                              on ? Icons.check_circle : Icons.circle_outlined,
                              color: on
                                  ? context.brand.primary
                                  : context.brand.divider,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
            decoration: BoxDecoration(
              color: context.brand.surface,
              border: Border(top: BorderSide(color: context.brand.hairline)),
            ),
            child: Row(
              children: [
                if (_picked.isNotEmpty)
                  Expanded(
                    child: Text(
                      ServiceLabels.money(_pickedTotal),
                      style: TextStyles(context).price(fontSize: 22),
                    ),
                  )
                else
                  const Spacer(),
                SizedBox(
                  width: 170,
                  child: Opacity(
                    opacity: _picked.isEmpty ? 0.45 : 1,
                    child: CommonButton(
                      buttonText: Loc.alized.add_n(_picked.length),
                      isClickable: _picked.isNotEmpty,
                      onTap: _picked.isEmpty ? null : _add,
                    ),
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
