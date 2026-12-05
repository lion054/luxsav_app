import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/widgets/traveller_avatar.dart';

/// The traveller and their companions as faces to tap in and out of a party,
/// and their quick fills under them. Used where a party is chosen (the "Who's
/// going" sheet of every booking and plan) and on the Companions page.
class PeoplePicker extends StatelessWidget {
  const PeoplePicker({
    super.key,
    required this.party,
    required this.onChanged,
    this.showGroups = true,
    this.onAddPerson,
  });

  final Party party;
  final ValueChanged<Party> onChanged;
  final bool showGroups;

  /// Shown as a "+" face at the end, to add a companion.
  final VoidCallback? onAddPerson;

  /// Whether [t] is in [party]: the traveller themselves is the party's lead
  /// once they have been picked.
  static bool has(Party party, Traveller t) => party.byId(t.id) != null;

  /// [t] in or out. In: they take the place of someone not yet named of
  /// their kind (a "2 adults" party becomes "you + 1 adult"), else they join.
  /// Out: they leave, unless they are the only one.
  static Party toggle(Party party, Traveller t) {
    if (has(party, t)) {
      return party.size > 1 ? party.remove(t.id) : party;
    }
    final stand = party.travellers.firstWhereOrNull(
      (x) => x.name.trim().isEmpty && x.isChild == t.isChild,
    );
    if (stand != null) {
      return Party([
        for (final x in party.travellers)
          x.id == stand.id
              ? (t.id == TravellersController.meId
                    ? t
                    : t.copyWith(isLead: stand.isLead))
              : x,
      ]);
    }
    return party.add(t);
  }

  /// A quick fill as the whole party.
  static Party group(List<Traveller> people) =>
      Party(people.take(Party.maxSize).toList());

  @override
  Widget build(BuildContext context) {
    return GetBuilder<TravellersController>(
      builder: (c) {
        final people = [c.me, ...c.companions];
        final groups = showGroups
            ? c.groups.where((g) => g.people.isNotEmpty).toList()
            : const <({String id, String name, List<Traveller> people})>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // As tall as a face, its name and a child's age are at the
            // reader's text size.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, t) in people.indexed)
                    _Face(
                      traveller: t,
                      index: i,
                      label: t.id == TravellersController.meId || t.isLead
                          ? Loc.alized.people_you
                          : (t.firstName.isEmpty ? '#${i + 1}' : t.firstName),
                      selected: has(party, t),
                      enabled: has(party, t) || !party.isFull,
                      onTap: () => onChanged(toggle(party, t)),
                    ),
                  if (onAddPerson != null) _AddFace(onTap: onAddPerson!),
                ],
              ),
            ),
            if (groups.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final g in groups)
                    _GroupChip(
                      name: g.name,
                      people: g.people,
                      selected:
                          g.people.length == party.size &&
                          g.people.every((t) => has(party, t)),
                      onTap: () => onChanged(group(g.people)),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.traveller,
    required this.index,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final Traveller traveller;
  final int index;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onTap();
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: SizedBox(
            width: 72,
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? b.primary : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: TravellerAvatar(
                        traveller: traveller,
                        index: index,
                        size: 50,
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 180),
                        scale: selected ? 1 : 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: b.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: b.surface, width: 2),
                          ),
                          child: const Icon(
                            Icons.check,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                if (traveller.isChild)
                  Text(
                    Loc.alized.age_n(traveller.effectiveAge),
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 11),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddFace extends StatelessWidget {
  const _AddFace({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      label: Loc.alized.add_companion,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: SizedBox(
          width: 72,
          child: Column(
            children: [
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: b.hairline, width: 1.5),
                ),
                child: Icon(Icons.add, color: b.accentText),
              ),
              const SizedBox(height: 6),
              Text(
                Loc.alized.people_add,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.name,
    required this.people,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final List<Traveller> people;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, ${people.length}',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
          decoration: BoxDecoration(
            color: selected ? b.primary : b.fill,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AvatarStack(
                travellers: people,
                party: Party(people),
                ring: selected ? b.primary : b.fill,
              ),
              const SizedBox(width: 8),
              Text(
                name,
                style: TextStyles(context).regular().copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : b.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
