import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/widgets/lux_pickers.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/step_button.dart';
import 'package:luxsav_companion/widgets/traveller_avatar.dart';

/// The people you usually travel with, so a trip's party fills in one tap.
/// Children's ages are saved here because rates and age limits depend on them.
class TravelCompanionsScreen extends StatelessWidget {
  const TravelCompanionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<TravellersController>(
      builder: (c) => LuxPage(
        title: Loc.alized.travel_companions,
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
        children: [
          Text(
            Loc.alized.companions_intro,
            style: TextStyles(context).description().copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 16),
          if (c.companions.isEmpty)
            EmptyState(
              icon: Icons.groups_outlined,
              title: Loc.alized.companions_empty,
            )
          else
            for (var i = 0; i < c.companions.length; i++) ...[
              _CompanionCard(
                traveller: c.companions[i],
                index: i,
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
          if (c.groups.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text(
              Loc.alized.quick_fill,
              style: TextStyles(context).heading(fontSize: 24),
            ),
            const SizedBox(height: 10),
            for (final g in c.groups) _GroupRow(group: g),
          ],
        ],
      ),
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
            Icon(Icons.chevron_right, color: AppTheme.secondaryTextColor),
          ],
        ),
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.group});

  final ({String name, List<Traveller> people}) group;

  @override
  Widget build(BuildContext context) {
    final party = Party(group.people);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface,
          borderRadius: BorderRadius.circular(LuxRadius.card),
        ),
        child: Row(
          children: [
            AvatarStack(
              travellers: group.people,
              party: party,
              ring: AppTheme.isLightMode
                  ? LuxColors.tint
                  : LuxColors.darkSurface,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                group.name,
                style: TextStyles(
                  context,
                ).regular().copyWith(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${party.size}',
              style: TextStyles(context).description().copyWith(fontSize: 13),
            ),
          ],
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
