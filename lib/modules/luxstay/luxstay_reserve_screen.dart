import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_curate_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';

/// Reserve a LuxStay: when, who, which suite, with the price worked out as
/// the lodge's rate sheet would, season by season, offers applied.
class LuxStayReserveScreen extends StatefulWidget {
  const LuxStayReserveScreen({super.key, required this.stay, this.suite});

  final LuxStay stay;
  final Suite? suite;

  @override
  State<LuxStayReserveScreen> createState() => _LuxStayReserveScreenState();
}

class _LuxStayReserveScreenState extends State<LuxStayReserveScreen> {
  late DateTime _in = _defaultIn();
  late int _nights = widget.stay.minNights + 1;
  StayParty _party = const StayParty();
  late Suite _suite = widget.suite ?? widget.stay.suites.first;
  bool _honeymoon = false;

  static DateTime _defaultIn() {
    final d = DateTime.now().add(const Duration(days: 60));
    return DateTime(d.year, d.month, d.day);
  }

  StayQuote get _quote => StayQuote.of(
    widget.stay,
    _suite,
    _in,
    _nights,
    _party,
    honeymoon: _honeymoon,
  );

  bool get _honeymoonFits =>
      _party.adults == 2 &&
      _party.childAges.isEmpty &&
      _suite.basis == RateBasis.perPerson;

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day + 1),
      lastDate: DateTime(now.year + 2, now.month, now.day),
      initialDateRange: DateTimeRange(
        start: _in,
        end: _in.add(Duration(days: _nights)),
      ),
      helpText: 'Your stay',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
            primary: LuxColors.green,
            onPrimary: Colors.white,
            secondary: LuxColors.gold,
            secondaryContainer: const Color(0xFFE8F0EC),
          ),
        ),
        child: child!,
      ),
    );
    if (r == null) return;
    setState(() {
      _in = r.start;
      _nights = r.duration.inDays.clamp(1, 30);
    });
  }

  Future<void> _addChild() async {
    final age = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How old will they be?',
                style: TextStyles(ctx).heading(fontSize: 24),
              ),
              const SizedBox(height: 4),
              Text(
                'Lodges price children by age: under 6 stay free.',
                style: TextStyles(ctx).description().copyWith(fontSize: 13),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var a = 0; a <= 17; a++)
                    ChoiceChip(
                      label: Text(a == 0 ? 'Under 1' : '$a'),
                      selected: false,
                      onSelected: (_) => Navigator.of(ctx).pop(a),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (age == null) return;
    setState(() {
      _party = _party.copyWith(childAges: [..._party.childAges, age]);
      _honeymoon = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stay;
    final q = _quote;
    final out = _in.add(Duration(days: _nights));
    final df = DateFormat('EEE d MMM');
    final tooShort = _nights < s.minNights;
    final ok = q.fits && !tooShort;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: Text(s.name, style: TextStyles(context).heading(fontSize: 20)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 140),
        children: [
          const LuxStayHeading(
            eyebrow: 'Step 1 of 2',
            title: 'Reserve your stay',
          ),
          const SizedBox(height: 22),
          _Label('When'),
          _Panel(
            onTap: _pickDates,
            child: Row(
              children: [
                _DateCol('Arrive', df.format(_in)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.arrow_forward,
                    color: LuxColors.gold,
                    size: 18,
                  ),
                ),
                _DateCol('Leave', df.format(out)),
                const Spacer(),
                Text(
                  '$_nights night${_nights == 1 ? '' : 's'}',
                  style: TextStyles(
                    context,
                  ).heading(fontSize: 20).copyWith(color: LuxColors.green),
                ),
              ],
            ),
          ),
          if (tooShort)
            _Note('${s.name} asks for ${s.minNights} nights or more.'),
          const SizedBox(height: 22),
          _Label('Who is coming'),
          _Panel(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Adults',
                        style: TextStyles(
                          context,
                        ).regular().copyWith(fontSize: 15.5),
                      ),
                    ),
                    _Stepper(
                      value: _party.adults,
                      min: 1,
                      max: 8,
                      onChanged: (v) => setState(() {
                        _party = _party.copyWith(adults: v);
                        if (v != 2) _honeymoon = false;
                      }),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Children',
                        style: TextStyles(
                          context,
                        ).regular().copyWith(fontSize: 15.5),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _party.size >= 8 ? null : _addChild,
                      style: TextButton.styleFrom(
                        foregroundColor: LuxColors.green,
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add a child'),
                    ),
                  ],
                ),
                if (_party.childAges.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (var i = 0; i < _party.childAges.length; i++)
                          InputChip(
                            label: Text(
                              _party.childAges[i] == 0
                                  ? 'Under 1'
                                  : 'Age ${_party.childAges[i]}',
                            ),
                            onDeleted: () => setState(() {
                              final ages = [..._party.childAges]..removeAt(i);
                              _party = _party.copyWith(childAges: ages);
                            }),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (_honeymoonFits &&
              s.offers.any((o) => o.kind == OfferKind.honeymoon))
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _Panel(
                child: Row(
                  children: [
                    const Icon(Icons.favorite_outline, color: LuxColors.gold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Celebrating a honeymoon?',
                            style: TextStyles(
                              context,
                            ).regular().copyWith(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Married in the last six months: one of you '
                            'stays at half the rate.',
                            style: TextStyles(
                              context,
                            ).description().copyWith(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _honeymoon,
                      activeTrackColor: LuxColors.green,
                      onChanged: (v) => setState(() => _honeymoon = v),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 26),
          _Label('Choose your suite'),
          for (final suite in s.suites) _suiteOption(suite, df),
          const SizedBox(height: 18),
          _Breakdown(stay: s, quote: q, suite: _suite, party: _party),
        ],
      ),
      bottomNavigationBar: _Footer(
        total: ok ? usd(q.total) : '—',
        sub: ok
            ? '$_nights nights · ${_party.size} guest${_party.size == 1 ? '' : 's'} · all-inclusive'
            : tooShort
            ? 'Choose at least ${s.minNights} nights'
            : 'Choose a suite that fits your party',
        label: 'Curate your stay',
        enabled: ok,
        onTap: () {
          HapticFeedback.mediumImpact();
          Get.to(
            () => LuxStayCurateScreen(
              stay: s,
              suite: _suite,
              checkIn: _in,
              nights: _nights,
              party: _party,
              quote: q,
            ),
          );
        },
      ),
    );
  }

  Widget _suiteOption(Suite suite, DateFormat df) {
    final q = StayQuote.of(
      widget.stay,
      suite,
      _in,
      _nights,
      _party,
      honeymoon: _honeymoon,
    );
    final chosen = suite.id == _suite.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: q.fits ? 1 : 0.5,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: q.fits
              ? () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _suite = suite;
                    if (suite.basis != RateBasis.perPerson) _honeymoon = false;
                  });
                }
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: chosen ? LuxColors.gold : LuxColors.border,
                width: chosen ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(14),
                  ),
                  child: Image.asset(
                    suite.photo,
                    width: 104,
                    height: 112,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          suite.name,
                          style: TextStyles(context).heading(fontSize: 19),
                        ),
                        Text(
                          q.fits
                              ? 'Sleeps ${suite.sleeps} · ${suite.basis == RateBasis.perPerson ? 'per person sharing' : 'whole suite'}'
                              : 'Sleeps ${suite.sleeps}: too small for your party',
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 12.5),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              usd(q.total),
                              style: TextStyles(context)
                                  .heading(fontSize: 19)
                                  .copyWith(color: LuxColors.green),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'for your stay',
                              style: TextStyles(
                                context,
                              ).description().copyWith(fontSize: 12),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () =>
                              showSuiteSheet(context, widget.stay, suite),
                          child: const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Text(
                              'View suite',
                              style: TextStyle(
                                color: LuxColors.green,
                                decoration: TextDecoration.underline,
                                decorationColor: LuxColors.green,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Icon(
                    chosen ? Icons.check_circle : Icons.circle_outlined,
                    color: chosen ? LuxColors.gold : LuxColors.border,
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

/// Night by night, season by season, what comes off, what goes on.
class _Breakdown extends StatelessWidget {
  const _Breakdown({
    required this.stay,
    required this.quote,
    required this.suite,
    required this.party,
  });

  final LuxStay stay;
  final StayQuote quote;
  final Suite suite;
  final StayParty party;

  @override
  Widget build(BuildContext context) {
    final bySeason = <StaySeason, (int, double)>{};
    for (final n in quote.nights) {
      final (c, a) = bySeason[n.season] ?? (0, 0.0);
      bySeason[n.season] = (c + 1, a + n.amount);
    }
    Widget line(String l, String r, {bool gold = false, bool bold = false}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l,
                  style: TextStyle(
                    color: gold ? LuxColors.gold : Colors.white,
                    fontSize: bold ? 15.5 : 14,
                    fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              Text(
                r,
                style: TextStyle(
                  color: gold ? LuxColors.gold : Colors.white,
                  fontSize: bold ? 15.5 : 14,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: luxDeep,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GoldTag('Your price'),
          const SizedBox(height: 12),
          for (final MapEntry(key: season, value: (c, a)) in bySeason.entries)
            line(
              '$c night${c == 1 ? '' : 's'} · ${season.name} season',
              usd(a),
            ),
          if (quote.singleSupplement)
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Text(
                'Includes the 50% single supplement',
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ),
          if (party.childAges.any((a) => a < 6))
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Text(
                'Children under 6 stay free',
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ),
          if (quote.offer != null)
            line(quote.offer!.title, '− ${usd(quote.offerSaving)}', gold: true),
          if (quote.honeymoonSaving > 0)
            line('Honeymoon', '− ${usd(quote.honeymoonSaving)}', gold: true),
          line('Conservation contribution', usd(quote.levy)),
          const Divider(color: Colors.white24, height: 22),
          line('Total', usd(quote.total), bold: true),
          const SizedBox(height: 6),
          const Text(
            'All meals, house drinks, activities, laundry and transfers '
            'included.',
            style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11.5,
        letterSpacing: 1.8,
        fontWeight: FontWeight.w700,
        color: LuxColors.green,
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      text,
      style: TextStyles(
        context,
      ).description().copyWith(fontSize: 12.5, color: Colors.red.shade700),
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: LuxColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    ),
  );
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
        style: const TextStyle(
          fontSize: 10,
          letterSpacing: 1.6,
          color: LuxColors.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        value,
        style: TextStyles(
          context,
        ).regular().copyWith(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ],
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value, min, max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget b(IconData i, bool on, int v) => InkWell(
      customBorder: const CircleBorder(),
      onTap: on
          ? () {
              HapticFeedback.selectionClick();
              onChanged(v);
            }
          : null,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: on ? LuxColors.green : LuxColors.border),
        ),
        child: Icon(
          i,
          size: 18,
          color: on ? LuxColors.green : LuxColors.border,
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        b(Icons.remove, value > min, value - 1),
        SizedBox(
          width: 40,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyles(context).heading(fontSize: 20),
          ),
        ),
        b(Icons.add, value < max, value + 1),
      ],
    );
  }
}

/// The deep-green bar at the foot of both steps: total, line, gold button.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.total,
    required this.sub,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String total, sub, label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LuxStayFooter(
    total: total,
    sub: sub,
    label: label,
    enabled: enabled,
    onTap: onTap,
  );
}

class LuxStayFooter extends StatelessWidget {
  const LuxStayFooter({
    super.key,
    required this.total,
    required this.sub,
    required this.label,
    required this.onTap,
    this.enabled = true,
  });

  final String total, sub, label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(
      24,
      14,
      16,
      14 + MediaQuery.paddingOf(context).bottom,
    ),
    decoration: const BoxDecoration(
      color: luxDeep,
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                total,
                style: TextStyles(
                  context,
                ).heading(fontSize: 24).copyWith(color: Colors.white),
              ),
              Text(
                sub,
                maxLines: 2,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 170,
          child: LuxGoldButton(label: label, onTap: onTap, enabled: enabled),
        ),
      ],
    ),
  );
}
