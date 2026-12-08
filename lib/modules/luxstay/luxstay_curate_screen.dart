import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_reserve_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// Step 2: shape each day from what the rate already includes, then add
/// anything extra. Arrival day has the afternoon and evening, departure day
/// the morning. Once-per-stay experiences can be picked once.
class LuxStayCurateScreen extends StatefulWidget {
  const LuxStayCurateScreen({
    super.key,
    required this.stay,
    required this.suite,
    required this.checkIn,
    required this.nights,
    required this.party,
    required this.quote,
  });

  final LuxStay stay;
  final Suite suite;
  final DateTime checkIn;
  final int nights;
  final StayParty party;
  final StayQuote quote;

  @override
  State<LuxStayCurateScreen> createState() => _LuxStayCurateScreenState();
}

class _LuxStayCurateScreenState extends State<LuxStayCurateScreen> {
  final _plan = StayPlan();
  int _day = 0;

  int get _days => widget.nights + 1;

  List<DaySlot> _slotsOn(int day) => day == 0
      ? const [DaySlot.afternoon, DaySlot.evening]
      : day == _days - 1
      ? const [DaySlot.morning]
      : DaySlot.values;

  String _dayName(int i) {
    final d = widget.checkIn.add(Duration(days: i));
    final w = DateFormat('EEE d').format(d);
    if (i == 0) return '$w · Arrival';
    if (i == _days - 1) return '$w · Departure';
    return w;
  }

  /// Why [e] can't be picked for ([day], [slot]), or null if it can.
  String? _blocked(StayExperience e, int day, DaySlot slot) {
    if (e.minAge > 0 && widget.party.youngest < e.minAge) {
      return 'For ${e.minAge} and over';
    }
    if (e.oncePerStay) {
      for (final MapEntry(key: (d, s), value: id) in _plan.picks.entries) {
        if (id == e.id && !(d == day && s == slot)) {
          return 'Chosen for ${DateFormat('EEE').format(widget.checkIn.add(Duration(days: d)))}';
        }
      }
    }
    return null;
  }

  void _pick(int day, DaySlot slot, String? id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (id == null || _plan.picks[(day, slot)] == id) {
        _plan.picks.remove((day, slot));
      } else {
        _plan.picks[(day, slot)] = id;
      }
    });
  }

  double get _extras =>
      _plan.extrasTotal(widget.stay, widget.party, widget.nights);

  @override
  Widget build(BuildContext context) {
    final s = widget.stay;
    final chosen = _plan.picks.length;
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
        padding: const EdgeInsets.only(bottom: 140),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: LuxStayHeading(
              eyebrow: 'Step 2 of 2',
              title: 'Curate your stay',
              subtitle:
                  'Everything here is already in your ${widget.suite.name} '
                  'rate. Choose how you would like to spend each day; your '
                  'guide can change it with you at the lodge.',
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: _days,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final on = i == _day;
                final n = _plan.picks.keys.where((k) => k.$1 == i).length;
                return ChoiceChip(
                  showCheckmark: false,
                  selected: on,
                  onSelected: (_) => setState(() => _day = i),
                  selectedColor: luxDeep,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: on ? luxDeep : LuxColors.border),
                  label: Text(
                    n > 0 ? '${_dayName(i)}  ·  $n' : _dayName(i),
                    style: TextStyle(
                      color: on ? Colors.white : LuxColors.charcoal,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                );
              },
            ),
          ),
          for (final slot in _slotsOn(_day)) _slotRow(_day, slot),
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LuxStayHeading(
                  eyebrow: 'Should you wish',
                  title: 'Elevate your stay',
                  subtitle: 'Added to your total; not part of the rate.',
                ),
                const SizedBox(height: 14),
                for (final e in s.extras) _extraRow(e),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: LuxStayFooter(
        total: usd(widget.quote.total + _extras),
        sub: chosen == 0
            ? 'No experiences chosen yet · included'
            : '$chosen experience${chosen == 1 ? '' : 's'} chosen · included',
        label: 'Review',
        onTap: () => _review(context),
      ),
    );
  }

  Widget _slotRow(int day, DaySlot slot) {
    final options = widget.stay.experiences
        .where((e) => e.slots.contains(slot))
        .toList();
    final picked = _plan.picks[(day, slot)];
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Icon(
                  switch (slot) {
                    DaySlot.morning => Icons.wb_twilight_outlined,
                    DaySlot.afternoon => Icons.wb_sunny_outlined,
                    DaySlot.evening => Icons.nights_stay_outlined,
                  },
                  color: LuxColors.gold,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(switch (slot) {
                  DaySlot.morning => 'Morning',
                  DaySlot.afternoon => 'Afternoon',
                  DaySlot.evening => 'Evening',
                }, style: TextStyles(context).heading(fontSize: 22)),
                const Spacer(),
                Text(
                  picked == null ? 'At leisure' : 'Included',
                  style: TextStyles(context).description().copyWith(
                    fontSize: 12.5,
                    color: picked == null ? LuxColors.muted : LuxColors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 196,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: options.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                if (i == options.length) {
                  return _LeisureCard(
                    selected: picked == null,
                    onTap: () => _pick(day, slot, null),
                  );
                }
                final e = options[i];
                final why = _blocked(e, day, slot);
                return _ExperienceChoice(
                  e: e,
                  selected: picked == e.id,
                  blocked: why,
                  onTap: why == null ? () => _pick(day, slot, e.id) : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _extraRow(StayExtra e) {
    final n = _plan.extras[e.id] ?? 0;
    final on = n > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: on ? LuxColors.gold : LuxColors.border,
            width: on ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: on ? luxDeep : const Color(0xFFF2F6F4),
                shape: BoxShape.circle,
              ),
              child: Icon(
                e.icon,
                color: on ? LuxColors.gold : LuxColors.green,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    style: TextStyles(context).regular().copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    e.detail,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 12.5, height: 1.35),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${usd(e.price)} ${unitLabel(e.unit)}'.trim(),
                    style: const TextStyle(
                      color: LuxColors.green,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (e.maxCount == 1)
              Switch(
                value: on,
                activeTrackColor: LuxColors.green,
                onChanged: (v) => setState(() {
                  HapticFeedback.selectionClick();
                  _plan.extras[e.id] = v ? 1 : 0;
                }),
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: n == 0
                        ? null
                        : () => setState(() => _plan.extras[e.id] = n - 1),
                    icon: const Icon(Icons.remove_circle_outline),
                    color: LuxColors.green,
                  ),
                  Text('$n', style: TextStyles(context).heading(fontSize: 18)),
                  IconButton(
                    onPressed: n >= e.maxCount
                        ? null
                        : () => setState(() => _plan.extras[e.id] = n + 1),
                    icon: const Icon(Icons.add_circle_outline),
                    color: LuxColors.green,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// The whole stay on one sheet, and the one button that asks for it.
  void _review(BuildContext context) {
    HapticFeedback.mediumImpact();
    final s = widget.stay;
    final df = DateFormat('EEE d MMM yyyy');
    final out = widget.checkIn.add(Duration(days: widget.nights));
    final total = widget.quote.total + _extras;
    final byId = {for (final e in s.experiences) e.id: e};
    final lines = <String>[
      'Hello LuxSav, I would like to reserve ${s.name}.',
      '${widget.suite.name}, ${df.format(widget.checkIn)} to ${df.format(out)} '
          '(${widget.nights} nights).',
      '${widget.party.adults} adult(s)'
          '${widget.party.childAges.isEmpty ? '' : ', children aged ${widget.party.childAges.join(', ')}'}.',
      for (var d = 0; d < _days; d++)
        for (final slot in DaySlot.values)
          if (_plan.picks[(d, slot)] case final id?)
            '${_dayName(d)} ${slot.name}: ${byId[id]?.title}',
      for (final e in s.extras)
        if ((_plan.extras[e.id] ?? 0) > 0)
          'Extra: ${e.title} × ${_plan.extras[e.id]}',
      'Quoted total ${usd(total)}.',
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: luxDeep,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(
            24,
            14,
            24,
            24 + MediaQuery.paddingOf(ctx).bottom,
          ),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Center(child: GoldRule()),
            const SizedBox(height: 14),
            Text(
              'Your stay at\n${s.name}',
              textAlign: TextAlign.center,
              style: TextStyles(ctx)
                  .heading(fontSize: 32)
                  .copyWith(color: Colors.white, height: 1.1),
            ),
            const SizedBox(height: 8),
            Text(
              '${df.format(widget.checkIn)} – ${df.format(out)}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: LuxColors.gold, letterSpacing: 0.4),
            ),
            const SizedBox(height: 22),
            _ReviewBlock(
              title: widget.suite.name,
              rows: [
                '${widget.nights} nights · ${widget.party.size} guest${widget.party.size == 1 ? '' : 's'}',
                if (widget.quote.offer != null)
                  '${widget.quote.offer!.title} applied',
                'All meals, house drinks and activities',
              ],
            ),
            for (var d = 0; d < _days; d++)
              if (_plan.picks.keys.any((k) => k.$1 == d))
                _ReviewBlock(
                  title: _dayName(d),
                  rows: [
                    for (final slot in DaySlot.values)
                      if (_plan.picks[(d, slot)] case final id?)
                        '${slot.name[0].toUpperCase()}${slot.name.substring(1)} · ${byId[id]?.title}',
                  ],
                ),
            if (_extras > 0)
              _ReviewBlock(
                title: 'Elevated',
                rows: [
                  for (final e in s.extras)
                    if ((_plan.extras[e.id] ?? 0) > 0)
                      '${e.title}${(_plan.extras[e.id] ?? 0) > 1 ? ' × ${_plan.extras[e.id]}' : ''}',
                ],
              ),
            const Divider(color: Colors.white24, height: 30),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
                Text(
                  usd(total),
                  style: TextStyles(
                    ctx,
                  ).heading(fontSize: 30).copyWith(color: LuxColors.gold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Stay ${usd(widget.quote.total)}'
              '${_extras > 0 ? ' · extras ${usd(_extras)}' : ''}'
              ' · conservation contribution included',
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 22),
            LuxGoldButton(
              label: s.sample ? 'Request with a concierge' : 'Confirm & pay',
              onTap: () => launchUrl(
                Uri.parse(
                  'https://wa.me/27646917115?text=${Uri.encodeComponent(lines.join('\n'))}',
                ),
                mode: LaunchMode.externalApplication,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              s.sample
                  ? 'This lodge is a design preview. A LuxSav concierge '
                        'confirms availability with you on WhatsApp; nothing '
                        'is charged here.'
                  : 'Free to change your experiences until you arrive.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewBlock extends StatelessWidget {
  const _ReviewBlock({required this.title, required this.rows});
  final String title;
  final List<String> rows;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      border: Border.all(color: Colors.white24),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: LuxColors.gold,
            fontWeight: FontWeight.w700,
            fontSize: 13,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 6),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              r,
              style: const TextStyle(color: Colors.white, fontSize: 14.5),
            ),
          ),
      ],
    ),
  );
}

class _ExperienceChoice extends StatelessWidget {
  const _ExperienceChoice({
    required this.e,
    required this.selected,
    required this.blocked,
    required this.onTap,
  });

  final StayExperience e;
  final bool selected;
  final String? blocked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: blocked == null ? 1 : 0.45,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 172,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? LuxColors.gold : Colors.transparent,
            width: 2.4,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(e.photo, fit: BoxFit.cover),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      selected ? const Color(0xF014352A) : Colors.black87,
                    ],
                    stops: const [0.3, 1],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: GoldTag(
                  selected ? 'Chosen' : 'Included',
                  filled: selected,
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.title,
                      maxLines: 2,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      blocked ?? e.duration,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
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

class _LeisureCard extends StatelessWidget {
  const _LeisureCard({required this.selected, required this.onTap});
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 140,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected ? luxDeep : const Color(0xFFF2F6F4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? LuxColors.gold : Colors.transparent,
          width: 2.4,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.pool_outlined,
            color: selected ? LuxColors.gold : LuxColors.green,
            size: 28,
          ),
          const SizedBox(height: 10),
          Text(
            'At leisure',
            style: TextStyle(
              color: selected ? Colors.white : LuxColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Pool, spa, your deck',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white70 : LuxColors.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}
