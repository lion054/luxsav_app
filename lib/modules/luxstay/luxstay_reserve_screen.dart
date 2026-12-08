import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_occasion_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_suite_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';
import 'package:luxsav_companion/widgets/lux_pickers.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// Step 1 of reserving a LuxStay: when, who, which suite, with the price
/// worked out as the lodge's rate sheet would, season by season, offers
/// applied.
class LuxStayReserveScreen extends StatefulWidget {
  const LuxStayReserveScreen({super.key, required this.stay, this.suite});

  final LuxStay stay;
  final Suite? suite;

  @override
  State<LuxStayReserveScreen> createState() => _LuxStayReserveScreenState();
}

class _LuxStayReserveScreenState extends State<LuxStayReserveScreen> {
  static const _maxParty = 8;

  late DateTime _in = _defaultIn();
  late int _nights = widget.stay.minNights + 1;
  StayParty _party = const StayParty();
  late Suite _suite = widget.suite ?? widget.stay.suites.first;

  static DateTime _defaultIn() {
    final d = DateTime.now().add(const Duration(days: 60));
    return DateTime(d.year, d.month, d.day);
  }

  StayDraft _draft([Suite? suite, int? nights]) => StayDraft(
    stay: widget.stay,
    suite: suite ?? _suite,
    checkIn: _in,
    nights: nights ?? _nights,
    party: _party,
  );

  Future<void> _pickDates() async {
    final s = widget.stay;
    final now = DateTime.now();
    final r = await LuxDatePicker.pickRange(
      context,
      first: DateTime(now.year, now.month, now.day + 1),
      last: DateTime(now.year + 2, now.month, now.day),
      initial: DateTimeRange(
        start: _in,
        end: _in.add(Duration(days: _nights)),
      ),
      title: 'Your dates',
      minNights: s.minNights,
      shortNote: '${s.name} asks for ${nightsLabel(s.minNights)} or more.',
      dayDot: (d) => seasonColor(s.seasonOn(d)),
      legend: [
        for (final season in s.seasons)
          if (_suite.rates[season.id] case final rate?)
            (seasonColor(season), '${season.name} ${usd(rate)}'),
      ],
    );
    if (r == null) return;
    setState(() {
      _in = r.start;
      _nights = r.duration.inDays.clamp(1, 30);
    });
  }

  Future<void> _addChild() async {
    final b = context.brand;
    final age = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: b.scaffold,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How old will they be?',
                style: TextStyles(ctx).heading(fontSize: 26),
              ),
              const SizedBox(height: 4),
              Text(
                'Their age when you stay. Under 6 stay free; 6 to 16 pay '
                'half.',
                style: TextStyles(ctx).description().copyWith(fontSize: 13.5),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var a = 0; a <= 17; a++)
                    Semantics(
                      button: true,
                      label: a == 0 ? 'Under one' : 'Age $a',
                      child: ExcludeSemantics(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => Navigator.of(ctx).pop(a),
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 46),
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: b.surface,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: b.hairline),
                            ),
                            child: Text(
                              a == 0 ? 'Under 1' : '$a',
                              style: TextStyles(ctx).regular().copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (age == null) return;
    setState(
      () => _party = _party.copyWith(childAges: [..._party.childAges, age]),
    );
  }

  Future<void> _viewSuite(Suite suite) async {
    final q = _draft(suite).quote;
    final took = await LuxSuiteScreen.open(
      widget.stay,
      suite,
      actionLabel: 'Choose suite',
      price: q.fits ? usd(q.total) : null,
      priceNote: q.fits
          ? '${nightsLabel(_nights)} · ${guestsLabel(_party)} · full board'
          : null,
    );
    if (took == true && mounted && q.fits) setState(() => _suite = suite);
  }

  /// One more night would bring an offer the stay doesn't have yet.
  StayQuote? get _oneMoreNight {
    final now = _draft().quote;
    final next = _draft(null, _nights + 1).quote;
    final offer = next.offer;
    if (offer == null || offer.id == now.offer?.id) return null;
    return next.offerSaving > now.offerSaving ? next : null;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stay;
    final b = context.brand;
    final draft = _draft();
    final q = draft.quote;
    final df = DateFormat('EEE d MMM');
    final tooShort = _nights < s.minNights;
    final ok = q.fits && !tooShort;
    final more = ok ? _oneMoreNight : null;
    final season = s.seasonOn(_in);
    return Scaffold(
      backgroundColor: b.scaffold,
      appBar: LuxAppBar(title: s.name, subtitle: '${s.place}, ${s.country}'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        children: [
          const StaySteps(1),
          const SizedBox(height: 6),
          Text('Your stay', style: TextStyles(context).heading(fontSize: 30)),
          const SizedBox(height: 4),
          Text(
            'Dates, guests and suite. The lodge confirms your dates before '
            'the stay is yours.',
            style: TextStyles(
              context,
            ).description().copyWith(fontSize: 14, height: 1.45),
          ),
          const SizedBox(height: 24),
          const StayLabel('When'),
          Semantics(
            button: true,
            label:
                'Dates: ${df.format(_in)} to ${df.format(draft.checkOut)}, '
                '${nightsLabel(_nights)}. Change.',
            child: ExcludeSemantics(
              child: StayPanel(
                onTap: _pickDates,
                child: Row(
                  children: [
                    Expanded(child: _DateCol('Arrive', df.format(_in))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward,
                        color: b.textSecondary,
                        size: 18,
                      ),
                    ),
                    Expanded(
                      child: _DateCol('Leave', df.format(draft.checkOut)),
                    ),
                    Icon(Icons.calendar_today_outlined, color: b.primary),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: seasonColor(season),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tooShort
                      ? '${s.name} asks for ${nightsLabel(s.minNights)} or '
                            'more.'
                      : '${nightsLabel(_nights)} · arriving in '
                            '${season.name.toLowerCase()} season',
                  style: TextStyles(context).description().copyWith(
                    fontSize: 13,
                    color: tooShort ? b.error : null,
                  ),
                ),
              ),
            ],
          ),
          if (more != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: LuxTonalButton(
                icon: Icons.auto_awesome,
                label: 'Add a night: ${more.offer!.title} applies',
                onTap: () => setState(() => _nights += 1),
              ),
            ),
          ],
          const SizedBox(height: 24),
          const StayLabel('Who is coming'),
          StayPanel(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _GuestLine('Adults', 'Aged 17 and over')),
                    StayStepper(
                      label: 'adult',
                      value: _party.adults,
                      min: 1,
                      max: _maxParty - _party.childAges.length,
                      onChanged: (v) =>
                          setState(() => _party = _party.copyWith(adults: v)),
                    ),
                  ],
                ),
                Divider(height: 26, color: b.divider),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      const _GuestLine(
                        'Children',
                        'Under 6 stay free; 6 to 16 pay half',
                      ),
                      Opacity(
                        opacity: _party.size >= _maxParty ? 0.45 : 1,
                        child: LuxTonalButton(
                          icon: Icons.add,
                          label: 'Add a child',
                          onTap: _party.size >= _maxParty ? () {} : _addChild,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_party.childAges.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < _party.childAges.length; i++)
                          _AgeChip(
                            age: _party.childAges[i],
                            onRemove: () => setState(() {
                              final ages = [..._party.childAges]..removeAt(i);
                              _party = _party.copyWith(childAges: ages);
                            }),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          const StayLabel('Your suite'),
          for (final suite in s.suites) _suiteOption(suite),
          const SizedBox(height: 10),
          StayPriceCard(draft: draft),
        ],
      ),
      bottomNavigationBar: StayBottomBar(
        title: ok ? usd(q.total) : '—',
        sub: ok
            ? '${nightsLabel(_nights)} · ${guestsLabel(_party)}'
            : tooShort
            ? 'Choose at least ${nightsLabel(s.minNights)}'
            : 'Choose a suite that fits your party',
        label: 'Continue',
        enabled: ok,
        onTap: () => Get.to(() => LuxStayOccasionScreen(draft: draft)),
      ),
    );
  }

  Widget _suiteOption(Suite suite) {
    final b = context.brand;
    final styles = TextStyles(context);
    final q = _draft(suite).quote;
    final chosen = suite.id == _suite.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        selected: chosen,
        enabled: q.fits,
        label: q.fits
            ? '${suite.name}, ${usd(q.total)} for your stay'
            : '${suite.name}, too small for your party',
        child: Opacity(
          opacity: q.fits ? 1 : 0.5,
          child: StayPanel(
            selected: chosen && q.fits,
            padding: const EdgeInsets.all(10),
            onTap: q.fits
                ? () {
                    HapticFeedback.selectionClick();
                    setState(() => _suite = suite);
                  }
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(LuxRadius.small + 2),
                  child: SizedBox(
                    width: 80,
                    height: 96,
                    child: StayPhoto(suite.photo),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ExcludeSemantics(
                              child: Text(
                                suite.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: styles
                                    .cardName(fontSize: 21)
                                    .copyWith(height: 1.15),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            chosen && q.fits
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 22,
                            color: chosen && q.fits ? b.primary : b.hairline,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      ExcludeSemantics(
                        child: Text(
                          q.fits
                              ? 'Sleeps ${suite.sleeps} · '
                                    '${suite.basis == RateBasis.perPerson ? 'per person sharing' : 'whole suite'}'
                              : 'Sleeps ${suite.sleeps}: too small for '
                                    'your party',
                          style: styles.description().copyWith(fontSize: 12.5),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        children: [
                          ExcludeSemantics(
                            child: Text(
                              usd(q.total),
                              style: styles.price(fontSize: 20),
                            ),
                          ),
                          InkWell(
                            onTap: () => _viewSuite(suite),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                'View suite',
                                style: styles.regular().copyWith(
                                  color: b.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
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

class _DateCol extends StatelessWidget {
  const _DateCol(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          letterSpacing: 1.3,
          color: context.brand.accentText,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(value, style: TextStyles(context).heading(fontSize: 21)),
      ),
    ],
  );
}

class _GuestLine extends StatelessWidget {
  const _GuestLine(this.title, this.sub);
  final String title, sub;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyles(
          context,
        ).regular().copyWith(fontSize: 15.5, fontWeight: FontWeight.w600),
      ),
      Text(
        sub,
        style: TextStyles(context).description().copyWith(fontSize: 12.5),
      ),
    ],
  );
}

class _AgeChip extends StatelessWidget {
  const _AgeChip({required this.age, required this.onRemove});
  final int age;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final label = age == 0 ? 'Under 1' : 'Age $age';
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: b.fill,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyles(
              context,
            ).regular().copyWith(fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
          Semantics(
            button: true,
            label: 'Remove child, $label',
            child: ExcludeSemantics(
              child: InkResponse(
                radius: 18,
                onTap: onRemove,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.close, size: 16, color: b.textSecondary),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
