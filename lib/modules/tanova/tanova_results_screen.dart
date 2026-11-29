import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/modules/plan/plan_cards.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/plan/plan_sheets.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// The words for a plan style.
String styleLabel(PlanStyle s) => switch (s) {
  PlanStyle.balanced => Loc.alized.style_balanced,
  PlanStyle.value => Loc.alized.style_value,
  PlanStyle.adventure => Loc.alized.style_adventure,
  PlanStyle.relaxed => Loc.alized.style_relaxed,
  PlanStyle.explorer => Loc.alized.style_explorer,
};

/// Tanova's output: five curated trip options, one card per package, exactly
/// as luxsav.com shows them after a search. Tap one to open it and change it
/// however you like, or compare two or three side by side first. Below them
/// sit the ready-made packages that fit the same dates and budget, so a search
/// gives eight to ten results.
class TanovaResultsScreen extends StatefulWidget {
  const TanovaResultsScreen({
    super.key,
    required this.packages,
    this.readyMade = const [],
  });

  final List<TanovaOption> packages;
  final List<ServiceItem> readyMade;

  @override
  State<TanovaResultsScreen> createState() => _TanovaResultsScreenState();
}

class _TanovaResultsScreenState extends State<TanovaResultsScreen> {
  bool _compare = false;
  final Set<int> _picked = {};

  void _toggle(TanovaOption o) => setState(() {
    if (!_picked.remove(o.number) && _picked.length < 3) _picked.add(o.number);
  });

  void _showCompare() => showPlanSheet<void>(
    context,
    (_) => _CompareSheet(
      options: [
        for (final o in widget.packages)
          if (_picked.contains(o.number)) o,
      ],
      onOpen: (o) {
        Navigator.pop(context);
        PlanEditorScreen.open(o.plan);
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final first = widget.packages.first;
    return Scaffold(
      backgroundColor: context.brand.scaffold,
      appBar: LuxAppBar(
        title: first.plan.destination.name,
        subtitle: _compare
            ? Loc.alized.compare_pick
            : Loc.alized.n_results(
                widget.packages.length + widget.readyMade.length,
              ),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              _compare = !_compare;
              _picked.clear();
            }),
            child: Text(_compare ? Loc.alized.cancel : Loc.alized.compare),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
        children: [
          if (widget.readyMade.isNotEmpty)
            _SectionHeader(title: Loc.alized.results_built_for_you),
          for (final p in widget.packages) ...[
            _PackageCard(
              package: p,
              compare: _compare,
              picked: _picked.contains(p.number),
              onTap: _compare
                  ? () => _toggle(p)
                  : () => PlanEditorScreen.open(p.plan),
            ),
            const SizedBox(height: 16),
          ],
          if (widget.readyMade.isNotEmpty && !_compare) ...[
            const SizedBox(height: 12),
            _SectionHeader(
              title: Loc.alized.results_ready_made,
              note: Loc.alized.results_ready_made_note,
            ),
            for (final item in widget.readyMade) ...[
              PackageCard(item: item),
              const SizedBox(height: 16),
            ],
          ],
        ],
      ),
      bottomNavigationBar: _compare && _picked.length >= 2
          ? Container(
              padding: EdgeInsets.fromLTRB(
                24,
                12,
                24,
                12 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: context.brand.surface,
                border: Border(top: BorderSide(color: context.brand.hairline)),
              ),
              child: CommonButton(
                buttonText: Loc.alized.compare_n(_picked.length),
                onTap: _showCompare,
              ),
            )
          : null,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.note});

  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyles(context).heading(fontSize: 22)),
        if (note != null) ...[
          const SizedBox(height: 2),
          Text(
            note!,
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
        ],
      ],
    ),
  );
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({
    required this.package,
    required this.compare,
    required this.picked,
    required this.onTap,
  });

  final TanovaOption package;
  final bool compare;
  final bool picked;
  final VoidCallback onTap;

  /// luxsav.com's name for it when live; the style it leans to otherwise.
  String get _name => TsokaTripService.isLive
      ? packageNames[(package.number - 1) % packageNames.length]
      : styleLabel(package.style);

  @override
  Widget build(BuildContext context) {
    final plan = package.plan;
    final b = context.brand;
    final highlights = package.highlights;
    final stay = plan.stays.isEmpty ? null : plan.stays.first.service;
    final rating = package.rating;
    final stayCost = package.stayCost;
    final expCost = package.experienceCost;
    final small = TextStyles(context).description().copyWith(fontSize: 12.5);
    final image =
        // The stay first: it is what most sets one package apart.
        stay?.image ??
        highlights.map((s) => s.image).whereType<String>().firstOrNull ??
        plan.destination.image;

    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: b.surface,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          border: picked
              ? Border.all(color: b.primary, width: 2)
              : b.hairlineBorder,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ServicePhoto(
                  image: image,
                  category: ServiceCategory.package,
                  width: double.infinity,
                  height: 200,
                ),
                if (package.badge != null)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: _Badge(badge: package.badge!),
                  ),
                if (compare)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: picked ? b.primary : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: b.primary),
                      ),
                      child: Icon(
                        Icons.check,
                        size: 20,
                        color: picked ? Colors.white : Colors.transparent,
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _name.toUpperCase(),
                    style: small.copyWith(
                      fontSize: 11,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w600,
                      color: b.accentText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${Loc.alized.n_days(plan.dayCount)} in ${plan.destination.name}',
                    style: TextStyles(context).cardName(fontSize: 25),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (plan.nights > 0) Loc.alized.n_nights(plan.nights),
                      '${highlights.length} ${highlights.length == 1 ? 'experience' : 'experiences'}',
                      partySummary(plan.party),
                    ].join(' · '),
                    style: small,
                  ),
                  if (rating != null) ...[
                    const SizedBox(height: 6),
                    RatingLine(rating, size: 12.5),
                  ],
                  if (stay != null) ...[
                    const SizedBox(height: 12),
                    _Line(
                      icon: Icons.king_bed_outlined,
                      text: stay.name,
                      sub: Loc.alized.n_nights(plan.stays.first.nights),
                    ),
                  ],
                  for (final h in highlights.take(3)) ...[
                    const SizedBox(height: 8),
                    _Line(
                      icon: Icons.check_circle_outline_rounded,
                      text: h.name,
                      sub: h.durationHours == null
                          ? null
                          : '${h.durationHours} h',
                    ),
                  ],
                  if (highlights.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 28),
                      child: Text(
                        '+ ${highlights.length - 3} more',
                        style: small.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  if (package.tags.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final t in package.tags)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: b.fill,
                              borderRadius: BorderRadius.circular(40),
                            ),
                            child: Text(
                              t,
                              style: small.copyWith(fontSize: 11.5),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (stayCost > 0 && expCost > 0) ...[
                    const SizedBox(height: 14),
                    _Split(experiences: expCost, stay: stayCost),
                  ],
                  const SizedBox(height: 14),
                  Container(height: 1, color: b.divider),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${ServiceLabels.money(package.perPerson)} ${Loc.alized.unit_per_person}',
                              style: TextStyles(
                                context,
                              ).price(fontSize: 22).copyWith(color: b.primary),
                            ),
                            Text(
                              '${Loc.alized.total_label} ${ServiceLabels.money(package.total)}',
                              style: small.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      if (!compare)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View',
                              style: TextStyles(context).regular().copyWith(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: b.primary,
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: b.primary),
                          ],
                        ),
                    ],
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

class _Badge extends StatelessWidget {
  const _Badge({required this.badge});

  final PackageBadge badge;

  @override
  Widget build(BuildContext context) {
    final top = badge == PackageBadge.topPick;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: top ? context.brand.ink : LuxColors.gold,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Text(
        top ? 'Top Pick' : 'Best Value',
        style: TextStyles(context).regular().copyWith(
          fontSize: 11.5,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w600,
          color: top ? LuxColors.white : LuxColors.charcoal,
        ),
      ),
    );
  }
}

/// One line of what is in a package: an icon, its name and a short note.
class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text, this.sub});

  final IconData icon;
  final String text;
  final String? sub;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: context.brand.accentText),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyles(context).regular().copyWith(fontSize: 13.5),
        ),
      ),
      if (sub != null) ...[
        const SizedBox(width: 8),
        Text(
          sub!,
          style: TextStyles(context).description().copyWith(fontSize: 12),
        ),
      ],
    ],
  );
}

/// Where the money goes, as luxsav.com shows it: experiences and the stay.
class _Split extends StatelessWidget {
  const _Split({required this.experiences, required this.stay});

  final double experiences;
  final double stay;

  @override
  Widget build(BuildContext context) {
    final total = experiences + stay;
    final small = TextStyles(context).description().copyWith(fontSize: 11.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 6,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: (experiences / total * 1000).round().clamp(1, 1000),
                  child: const ColoredBox(color: LuxColors.green),
                ),
                const SizedBox(width: 2),
                Expanded(
                  flex: (stay / total * 1000).round().clamp(1, 1000),
                  child: const ColoredBox(color: LuxColors.gold),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                'Experiences ${ServiceLabels.money(experiences)}',
                style: small,
              ),
            ),
            Text('Stay ${ServiceLabels.money(stay)}', style: small),
          ],
        ),
      ],
    );
  }
}

/// Two or three options side by side: what each costs, how long, where you
/// stay, and its highlights.
class _CompareSheet extends StatelessWidget {
  const _CompareSheet({required this.options, required this.onOpen});

  final List<TanovaOption> options;
  final ValueChanged<TanovaOption> onOpen;

  // A sheet is narrower than the screen on tablets and in landscape, so the
  // columns are sized from the width the sheet actually has.
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _table(context, box.maxWidth));

  Widget _table(BuildContext context, double sheetWidth) {
    final width =
        (sheetWidth - 48 - 12 * (options.length - 1)) / options.length;

    Widget cell(Widget child) => SizedBox(width: width, child: child);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: TextStyles(context).description().copyWith(
          fontSize: 11,
          letterSpacing: 1.3,
          fontWeight: FontWeight.w600,
          color: context.brand.accentText,
        ),
      ),
    );
    Widget row(Widget Function(TanovaOption) build) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          cell(build(options[i])),
        ],
      ],
    );
    TextStyle body({bool bold = false}) =>
        TextStyles(context).regular().copyWith(
          fontSize: 13.5,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Loc.alized.compare,
              style: TextStyles(context).heading(fontSize: 28),
            ),
            row(
              (o) => Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Package ${o.number}\n${styleLabel(o.style)}',
                  style: TextStyles(context).cardName(fontSize: 19),
                ),
              ),
            ),
            label(Loc.alized.total_label),
            row(
              (o) => Text(
                ServiceLabels.money(o.total),
                style: TextStyles(context).price(fontSize: 22),
              ),
            ),
            row(
              (o) => Text(
                '${ServiceLabels.money(o.perPerson)} ${Loc.alized.unit_per_person}',
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 12.5),
              ),
            ),
            label(Loc.alized.trip_length),
            row(
              (o) => Text(
                '${Loc.alized.n_days(o.plan.dayCount)}\n${Loc.alized.n_services(o.plan.itemCount)}',
                style: body(),
              ),
            ),
            label(ServiceLabels.category(ServiceCategory.stay)),
            row(
              (o) => Text(
                o.plan.stays.isEmpty ? '–' : o.plan.stays.first.service.name,
                style: body(),
              ),
            ),
            // Live, getting around is chosen when booking, so it isn't a
            // difference between packages.
            if (!TsokaTripService.isLive)
              label(ServiceLabels.category(ServiceCategory.transport)),
            if (!TsokaTripService.isLive)
              row(
                (o) => Text(
                  o.plan.transports.isEmpty
                      ? '–'
                      : PlanTransportSection.modeLabel(
                          o.plan.transports.first.mode,
                        ),
                  style: body(),
                ),
              ),
            label(Loc.alized.highlights),
            row(
              (o) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final i
                      in o.plan.allItems
                          .where((i) => i.service.isExperience)
                          .take(4))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(i.service.name, style: body()),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            row(
              (o) => TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                  foregroundColor: context.brand.primary,
                ),
                onPressed: () => onOpen(o),
                child: Text(Loc.alized.more_details),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
