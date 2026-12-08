import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/people_picker.dart';
import 'package:luxsav_companion/widgets/step_button.dart';
import 'package:luxsav_companion/widgets/traveller_avatar.dart';

/// "2 adults · 1 child".
String partySummary(Party party) => [
  if (party.adults > 0) Loc.alized.n_adults(party.adults),
  if (party.children > 0) Loc.alized.n_children(party.children),
].join(' · ');

/// The one place a party is edited: the trip planner, the itinerary and
/// booking all open this, so travellers, children's ages and companions work
/// the same everywhere.
class PartySheet extends StatefulWidget {
  const PartySheet({super.key, required this.initial});

  final Party initial;

  /// Resolves to the edited party when the traveller taps Done, or null if
  /// they dismiss the sheet.
  static Future<Party?> show(BuildContext context, Party party) =>
      showModalBottomSheet<Party>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.brand.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => PartySheet(initial: party),
      );

  @override
  State<PartySheet> createState() => _PartySheetState();
}

class _PartySheetState extends State<PartySheet> {
  // The account holder is traveller one, by name, whenever someone is signed in.
  late Party _party = AccountController.withAccountLead(widget.initial);

  bool get _leadLocked =>
      Get.isRegistered<AccountController>() &&
      Get.find<AccountController>().signedIn &&
      Get.find<AccountController>().name.isNotEmpty;
  final _names = <String, TextEditingController>{};

  static const int _defaultChildAge = 8;
  static const int _maxChildAge = 17;

  @override
  void dispose() {
    for (final c in _names.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _nameFor(Traveller t) =>
      _names.putIfAbsent(t.id, () => TextEditingController(text: t.name));

  void _set(Party party) => setState(() => _party = party);

  void _add(TravellerKind kind) {
    if (_party.isFull) return;
    _set(
      _party.add(
        Traveller(
          id: PlanIds.next('t'),
          name: '',
          kind: kind,
          age: kind == TravellerKind.child ? _defaultChildAge : null,
        ),
      ),
    );
  }

  void _setKind(Traveller t, TravellerKind kind) {
    if (t.kind == kind) return;
    _set(
      _party.replace(
        t.copyWith(
          kind: kind,
          age: kind == TravellerKind.child ? _defaultChildAge : null,
        ),
      ),
    );
  }

  void _setAge(Traveller t, int age) =>
      _set(_party.replace(t.copyWith(age: age.clamp(0, _maxChildAge))));

  @override
  Widget build(BuildContext context) {
    final travellers = Get.isRegistered<TravellersController>()
        ? Get.find<TravellersController>()
        : null;
    final valid = _party.adults > 0;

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
                Loc.alized.party_title,
                style: TextStyles(context).heading(fontSize: 28),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                Loc.alized.party_subtitle(Party.maxSize),
                style: TextStyles(context).description().copyWith(fontSize: 13),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
                children: [
                  // The traveller's own people first, one tap each.
                  if (travellers != null &&
                      (travellers.companions.isNotEmpty ||
                          travellers.groups.isNotEmpty)) ...[
                    Text(
                      Loc.alized.people_yours,
                      style: TextStyles(context).bold().copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    PeoplePicker(
                      party: _party,
                      onChanged: (p) {
                        for (final t in p.travellers) {
                          if (_party.byId(t.id) == null) {
                            _names.remove(t.id)?.dispose();
                          }
                        }
                        _set(p);
                      },
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, color: context.brand.divider),
                    const SizedBox(height: 14),
                  ],
                  for (var i = 0; i < _party.travellers.length; i++)
                    _TravellerRow(
                      key: ValueKey(_party.travellers[i].id),
                      traveller: _party.travellers[i],
                      index: i,
                      controller: _nameFor(_party.travellers[i]),
                      locked: i == 0 && _leadLocked,
                      canRemove: _party.size > 1 && !(i == 0 && _leadLocked),
                      onName: (v) => _set(
                        _party.replace(_party.travellers[i].copyWith(name: v)),
                      ),
                      // The account holder stays an adult.
                      onKind: (k) => i == 0 && _leadLocked
                          ? null
                          : _setKind(_party.travellers[i], k),
                      onAge: (a) => _setAge(_party.travellers[i], a),
                      onRemove: () {
                        _names.remove(_party.travellers[i].id)?.dispose();
                        _set(_party.remove(_party.travellers[i].id));
                      },
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: _AddButton(
                          label: Loc.alized.add_adult,
                          enabled: !_party.isFull,
                          onTap: () => _add(TravellerKind.adult),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _AddButton(
                          label: Loc.alized.add_child,
                          enabled: !_party.isFull,
                          onTap: () => _add(TravellerKind.child),
                        ),
                      ),
                    ],
                  ),
                  if (_party.isFull)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        Loc.alized.party_full(Party.maxSize),
                        style: TextStyles(context).description().copyWith(
                          fontSize: 12.5,
                          color: context.brand.accentText,
                        ),
                      ),
                    ),
                  if (travellers != null && travellers.companions.isEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      Loc.alized.companions_add_hint,
                      style: TextStyles(
                        context,
                      ).description().copyWith(fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    valid ? partySummary(_party) : Loc.alized.adult_required,
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: valid ? context.brand.text : context.brand.error,
                    ),
                  ),
                  const SizedBox(height: 10),
                  CommonButton(
                    buttonText: Loc.alized.done,
                    isClickable: valid,
                    onTap: valid
                        ? () {
                            // The next plan or booking starts with them too.
                            travellers?.travelWith(_party);
                            Navigator.pop(context, _party);
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TravellerRow extends StatelessWidget {
  const _TravellerRow({
    super.key,
    required this.traveller,
    required this.index,
    required this.controller,
    required this.canRemove,
    this.locked = false,
    required this.onName,
    required this.onKind,
    required this.onAge,
    required this.onRemove,
  });

  final Traveller traveller;
  final int index;
  final TextEditingController controller;
  final bool canRemove;

  /// The account holder: named by their account, always an adult, always on.
  final bool locked;
  final ValueChanged<String> onName;
  final ValueChanged<TravellerKind> onKind;
  final ValueChanged<int> onAge;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final fill = context.brand.fill;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TravellerAvatar(traveller: traveller, index: index, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  readOnly: locked,
                  onChanged: locked ? null : onName,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyles(context).regular().copyWith(fontSize: 15.5),
                  decoration: InputDecoration(
                    hintText: Loc.alized.traveller_name_hint,
                    hintStyle: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 15.5),
                    filled: true,
                    fillColor: fill,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    suffixIcon: locked
                        ? Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                'You',
                                style: TextStyles(context).regular().copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: context.brand.primary,
                                ),
                              ),
                            ),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        LuxRadius.control + 2,
                      ),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              if (canRemove)
                IconButton(
                  tooltip: Loc.alized.remove,
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.remove_circle_outline,
                    color: context.brand.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 52),
            child: Row(
              children: [
                _PickChip(
                  label: Loc.alized.kind_adult,
                  selected: !traveller.isChild,
                  onTap: () => onKind(TravellerKind.adult),
                ),
                const SizedBox(width: 8),
                _PickChip(
                  label: Loc.alized.kind_child,
                  selected: traveller.isChild,
                  onTap: () => onKind(TravellerKind.child),
                ),
                const Spacer(),
                if (traveller.isChild) ...[
                  StepButton(
                    icon: Icons.remove,
                    enabled: traveller.effectiveAge > 0,
                    semanticLabel: Loc.alized.age_n(traveller.effectiveAge - 1),
                    onTap: () => onAge(traveller.effectiveAge - 1),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(
                      Loc.alized.age_n(traveller.effectiveAge),
                      textAlign: TextAlign.center,
                      style: TextStyles(context).regular().copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  StepButton(
                    icon: Icons.add,
                    enabled: traveller.effectiveAge < 17,
                    semanticLabel: Loc.alized.age_n(traveller.effectiveAge + 1),
                    onTap: () => onAge(traveller.effectiveAge + 1),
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

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? context.brand.primary : context.brand.divider;
    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.control),
      onTap: enabled ? onTap : null,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LuxRadius.control),
          border: Border.all(color: color),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyles(context).regular().copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickChip extends StatelessWidget {
  const _PickChip({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? context.brand.onPrimary : context.brand.text;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.control),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? context.brand.primary : context.brand.surface,
            borderRadius: BorderRadius.circular(LuxRadius.control),
            border: Border.all(
              color: selected ? context.brand.primary : context.brand.hairline,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyles(
                  context,
                ).regular().copyWith(fontSize: 13.5, color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tappable summary of the party: who, how many, and any problem. Opens the
/// [PartySheet]. [compact] is the half-width version used beside the dates on
/// the planner form.
class PartySummaryCard extends StatelessWidget {
  const PartySummaryCard({
    super.key,
    required this.party,
    required this.onTap,
    this.problem,
    this.compact = false,
  });

  final Party party;
  final VoidCallback onTap;

  /// Something wrong with this party for what's being planned, in words.
  final String? problem;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final label = Loc.alized.travellers_label;
    final summary = partySummary(party);

    return Semantics(
      button: true,
      label: '$label, $summary. ${Loc.alized.change_party_hint}',
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.all(compact ? 14 : 16),
            decoration: BoxDecoration(
              color: context.brand.surface,
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: context.brand.hairlineBorder,
            ),
            child: compact
                ? _compactBody(context, label, summary)
                : _body(context, label, summary),
          ),
        ),
      ),
    );
  }

  Widget _compactBody(
    BuildContext context,
    String label,
    String summary,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyles(context).description().copyWith(fontSize: 13),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Text('${party.size}', style: TextStyles(context).price(fontSize: 26)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyles(context).description().copyWith(fontSize: 12),
            ),
          ),
        ],
      ),
      if (problem != null) _problem(context),
    ],
  );

  Widget _body(BuildContext context, String label, String summary) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          AvatarStack(
            travellers: party.travellers,
            party: party,
            ring: context.brand.surface,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 12.5),
                ),
                Text(
                  summary,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.edit_outlined, size: 20, color: context.brand.primary),
        ],
      ),
      if (problem != null) _problem(context),
    ],
  );

  Widget _problem(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline, size: 16, color: context.brand.error),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            problem!,
            style: TextStyles(
              context,
            ).regular().copyWith(fontSize: 12.5, color: context.brand.error),
          ),
        ),
      ],
    ),
  );
}
