import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/widgets/lux_pickers.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:luxsav_companion/widgets/people_picker.dart';
import 'package:luxsav_companion/widgets/step_button.dart';
import 'package:luxsav_companion/widgets/traveller_avatar.dart';

/// The people you travel with, as a quick way to say who is coming: tap the
/// faces of whoever is travelling with you next and every plan and booking
/// starts with them; keep a set of them as a quick fill to pick in one tap
/// next time. Children's ages are saved here because rates and age limits
/// depend on them.
class TravelCompanionsScreen extends StatefulWidget {
  const TravelCompanionsScreen({super.key});

  @override
  State<TravelCompanionsScreen> createState() => _TravelCompanionsScreenState();
}

class _TravelCompanionsScreenState extends State<TravelCompanionsScreen> {
  late Party _party;

  TravellersController get _c => Get.find<TravellersController>();

  @override
  void initState() {
    super.initState();
    _party = _c.travellingWith ?? Party([_c.me]);
  }

  /// "You, Sarah and Tom".
  String _who(Party p) {
    final names = [
      for (final t in p.travellers)
        t.id == TravellersController.meId || t.isLead
            ? Loc.alized.people_you
            : (t.firstName.isEmpty
                  ? '#${p.travellers.indexOf(t) + 1}'
                  : t.firstName),
    ];
    if (names.length <= 1) return names.join();
    return '${names.sublist(0, names.length - 1).join(', ')} & ${names.last}';
  }

  Future<void> _choose(Party p) async {
    setState(() => _party = p);
    await _c.travelWith(p);
    if (Get.isRegistered<TanovaController>()) {
      Get.find<TanovaController>().setParty(p);
    }
  }

  void _planWithThem() {
    _choose(_party);
    Get.until((r) => r.isFirst);
    Get.find<ShellController>().select(ShellTab.tanova);
  }

  Future<void> _saveGroup() async {
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(Loc.alized.companions_group_name),
        content: TextField(
          controller: name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: Loc.alized.companions_group_hint,
          ),
          onSubmitted: (_) => Navigator.pop(ctx, true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(Loc.alized.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(Loc.alized.save),
          ),
        ],
      ),
    );
    final text = name.text.trim();
    name.dispose();
    if (ok != true || text.isEmpty) return;
    await _c.saveGroup(text, [
      for (final t in _party.travellers)
        t.isLead ? TravellersController.meId : t.id,
    ]);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(Loc.alized.companions_group_saved)));
  }

  Future<void> _deleteGroup(String id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name),
        content: Text(Loc.alized.companions_group_delete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(Loc.alized.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(Loc.alized.remove),
          ),
        ],
      ),
    );
    if (ok == true) await _c.removeGroup(id);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<TravellersController>(
      builder: (c) {
        // Someone removed since stays out of the party shown.
        final people = {
          c.me.id,
          TravellersController.meId,
          for (final t in c.companions) t.id,
        };
        final shown = Party([
          for (final t in _party.travellers)
            if (people.contains(t.id) || t.isLead) t,
        ]);
        final party = shown.size == 0 ? Party([c.me]) : shown;
        return LuxPage(
          title: Loc.alized.travel_companions,
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
          children: [
            // Who is coming next.
            Container(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              decoration: BoxDecoration(
                color: AppTheme.isLightMode
                    ? LuxColors.tint
                    : LuxColors.darkSurface,
                borderRadius: BorderRadius.circular(LuxRadius.card + 6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Loc.alized.companions_whos_next,
                    style: TextStyles(context).heading(fontSize: 24),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Loc.alized.companions_whos_next_sub,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  PeoplePicker(
                    party: party,
                    showGroups: false,
                    onChanged: _choose,
                    onAddPerson: () => _CompanionSheet.show(context, null),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_who(party)} · ${partySummary(party)}',
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CommonButton(
                    buttonText: Loc.alized.companions_plan_with,
                    onTap: _planWithThem,
                  ),
                  if (party.size > 1) ...[
                    const SizedBox(height: 10),
                    CommonButton(
                      isOutlined: true,
                      buttonText: Loc.alized.companions_save_group,
                      onTap: _saveGroup,
                    ),
                  ],
                ],
              ),
            ),
            if (c.groups.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text(
                Loc.alized.quick_fill,
                style: TextStyles(context).heading(fontSize: 24),
              ),
              const SizedBox(height: 2),
              Text(
                Loc.alized.companions_quick_fill_sub,
                style: TextStyles(context).description().copyWith(fontSize: 13),
              ),
              const SizedBox(height: 12),
              for (final g in c.groups)
                _GroupRow(
                  group: g,
                  selected:
                      g.people.isNotEmpty &&
                      g.people.length == party.size &&
                      g.people.every((t) => PeoplePicker.has(party, t)),
                  onTap: g.people.isEmpty
                      ? null
                      : () => _choose(PeoplePicker.group(g.people)),
                  onDelete: () => _deleteGroup(g.id, g.name),
                ),
            ],
            const SizedBox(height: 28),
            Text(
              Loc.alized.travel_companions,
              style: TextStyles(context).heading(fontSize: 24),
            ),
            const SizedBox(height: 2),
            Text(
              Loc.alized.companions_intro,
              style: TextStyles(context).description().copyWith(fontSize: 13),
            ),
            const SizedBox(height: 12),
            if (c.companions.isEmpty)
              EmptyState(
                icon: Icons.groups_outlined,
                title: Loc.alized.companions_empty,
              )
            else
              for (var i = 0; i < c.companions.length; i++) ...[
                _CompanionCard(
                  traveller: c.companions[i],
                  index: i + 1,
                  onTap: () => _CompanionSheet.show(context, c.companions[i]),
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 8),
            CommonButton(
              buttonText: Loc.alized.add_companion,
              isOutlined: true,
              onTap: () => _CompanionSheet.show(context, null),
            ),
          ],
        );
      },
    );
  }
}

class _CompanionCard extends StatelessWidget {
  const _CompanionCard({
    required this.traveller,
    required this.index,
    required this.onTap,
  });

  final Traveller traveller;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final detail = [
      if (traveller.relation.isNotEmpty) traveller.relation,
      if (traveller.isChild) Loc.alized.age_n(traveller.effectiveAge),
    ].join(' · ');
    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          border: AppTheme.hairlineBorder,
        ),
        child: Row(
          children: [
            TravellerAvatar(traveller: traveller, index: index, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    traveller.name,
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (detail.isNotEmpty)
                    Text(
                      detail,
                      style: TextStyles(
                        context,
                      ).description().copyWith(fontSize: 13),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.edit_outlined,
              size: 20,
              color: AppTheme.secondaryTextColor,
            ),
          ],
        ),
      ),
    );
  }
}

/// A quick fill: its people, its name, and how many; tapping it makes it the
/// party. Ticked when it is the party now.
class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.group,
    required this.selected,
    required this.onTap,
    required this.onDelete,
  });

  final ({String id, String name, List<Traveller> people}) group;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final party = Party(group.people);
    final b = context.brand;
    final surface = selected
        ? b.primary
        : (AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(LuxRadius.card),
            ),
            child: Row(
              children: [
                AvatarStack(
                  travellers: group.people,
                  party: party,
                  ring: surface,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : null,
                        ),
                      ),
                      Text(
                        partySummary(party),
                        style: TextStyles(context).description().copyWith(
                          fontSize: 12.5,
                          color: selected
                              ? Colors.white.withValues(alpha: 0.85)
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: Colors.white, size: 22),
                IconButton(
                  tooltip: Loc.alized.remove,
                  icon: Icon(
                    Icons.more_horiz,
                    color: selected
                        ? Colors.white
                        : AppTheme.secondaryTextColor,
                  ),
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Add or edit one companion. Editing also offers Remove.
class _CompanionSheet extends StatefulWidget {
  const _CompanionSheet({this.existing});

  final Traveller? existing;

  static Future<void> show(BuildContext context, Traveller? existing) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppTheme.backgroundColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => _CompanionSheet(existing: existing),
      );

  @override
  State<_CompanionSheet> createState() => _CompanionSheetState();
}

class _CompanionSheetState extends State<_CompanionSheet> {
  /// Labels stored with a companion. Not translated: they're the traveller's
  /// own description of the person.
  static const _relations = ['Partner', 'Child', 'Friend', 'Family'];

  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late TravellerKind _kind = widget.existing?.kind ?? TravellerKind.adult;
  late int _age = widget.existing?.age ?? 8;
  late String _relation = widget.existing?.relation ?? '';
  late String? _birthday = widget.existing?.birthday;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _valid => _name.text.trim().isNotEmpty;

  void _save() {
    final t = Traveller(
      id: widget.existing?.id ?? PlanIds.next('t'),
      name: _name.text.trim(),
      kind: _kind,
      age: _kind == TravellerKind.child ? _age : null,
      relation: _relation,
      birthday: _birthday,
    );
    Get.find<TravellersController>().save(t);
    Navigator.pop(context);
  }

  /// A neutral year, since only the month and day are kept.
  static final _birthdayYear = DateTime(2000);

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// "14 Nov" from "11-14".
  static String _birthdayDisplay(String birthday) {
    final parts = birthday.split('-');
    final month = int.parse(parts[0]);
    final day = int.parse(parts[1]);
    return '$day ${_months[month - 1]}';
  }

  Future<void> _pickBirthday() async {
    final current = _birthday;
    final initial = current == null
        ? null
        : DateTime(
            2000,
            int.parse(current.split('-')[0]),
            int.parse(current.split('-')[1]),
          );
    final picked = await LuxDatePicker.pickDay(
      context,
      first: _birthdayYear,
      last: DateTime(2000, 12, 31),
      initial: initial,
      title: Loc.alized.birthday_label,
    );
    if (picked != null) {
      setState(
        () => _birthday =
            '${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final fill = AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                editing ? Loc.alized.edit_companion : Loc.alized.add_companion,
                style: TextStyles(context).heading(fontSize: 28),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                autofocus: !editing,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                style: TextStyles(context).regular().copyWith(fontSize: 16),
                decoration: InputDecoration(
                  hintText: Loc.alized.name_label,
                  hintStyle: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 16),
                  filled: true,
                  fillColor: fill,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(LuxRadius.control + 4),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _Pick(
                    label: Loc.alized.kind_adult,
                    selected: _kind == TravellerKind.adult,
                    onTap: () => setState(() => _kind = TravellerKind.adult),
                  ),
                  const SizedBox(width: 8),
                  _Pick(
                    label: Loc.alized.kind_child,
                    selected: _kind == TravellerKind.child,
                    onTap: () => setState(() => _kind = TravellerKind.child),
                  ),
                  const Spacer(),
                  if (_kind == TravellerKind.child) ...[
                    StepButton(
                      icon: Icons.remove,
                      enabled: _age > 0,
                      semanticLabel: Loc.alized.age_n(_age - 1),
                      onTap: () => setState(() => _age--),
                    ),
                    SizedBox(
                      width: 68,
                      child: Text(
                        Loc.alized.age_n(_age),
                        textAlign: TextAlign.center,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    StepButton(
                      icon: Icons.add,
                      enabled: _age < 17,
                      semanticLabel: Loc.alized.age_n(_age + 1),
                      onTap: () => setState(() => _age++),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              Text(
                Loc.alized.relation_label,
                style: TextStyles(context).bold().copyWith(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in _relations)
                    _Pick(
                      label: r,
                      selected: _relation == r,
                      onTap: () =>
                          setState(() => _relation = _relation == r ? '' : r),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                Loc.alized.birthday_label,
                style: TextStyles(context).bold().copyWith(fontSize: 14),
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(LuxRadius.control),
                onTap: _pickBirthday,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(LuxRadius.control),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.cake_outlined,
                        size: 20,
                        color: AppTheme.accentTextColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _birthday == null
                              ? Loc.alized.add_birthday
                              : _birthdayDisplay(_birthday!),
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 15,
                            fontWeight: _birthday == null
                                ? FontWeight.w400
                                : FontWeight.w600,
                            color: _birthday == null
                                ? AppTheme.secondaryTextColor
                                : AppTheme.primaryTextColor,
                          ),
                        ),
                      ),
                      if (_birthday != null)
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setState(() => _birthday = null),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close,
                              size: 18,
                              color: AppTheme.secondaryTextColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              CommonButton(
                buttonText: Loc.alized.save,
                isClickable: _valid,
                onTap: _valid ? _save : null,
              ),
              if (editing)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.redErrorColor,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: () {
                    Get.find<TravellersController>().remove(
                      widget.existing!.id,
                    );
                    Navigator.pop(context);
                  },
                  child: Text(Loc.alized.remove),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.control),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryColor : AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(LuxRadius.control),
            border: Border.all(
              color: selected
                  ? AppTheme.primaryColor
                  : AppTheme.cardBorderColor,
            ),
          ),
          child: Text(
            label,
            style: TextStyles(context).regular().copyWith(
              fontSize: 14,
              color: selected
                  ? AppTheme.onPrimaryColor
                  : AppTheme.primaryTextColor,
            ),
          ),
        ),
      ),
    );
  }
}
