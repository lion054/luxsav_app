import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_checkout_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// "Fri 12 · Arrival", "Sat 13", "Mon 15 · Departure".
String stayDayName(StayDraft d, int day) {
  final w = DateFormat('EEE d').format(d.checkIn.add(Duration(days: day)));
  if (day == 0) return '$w · Arrival';
  if (day == d.nights) return '$w · Departure';
  return w;
}

String slotName(DaySlot s) => switch (s) {
  DaySlot.morning => 'Morning',
  DaySlot.afternoon => 'Afternoon',
  DaySlot.evening => 'Evening',
};

/// Step 3: shape each day from what the rate already includes, then add
/// anything extra. Arrival day has the afternoon and evening, departure day
/// the morning. Once-per-stay experiences can be picked once.
class LuxStayCurateScreen extends StatefulWidget {
  const LuxStayCurateScreen({super.key, required this.draft});

  final StayDraft draft;

  @override
  State<LuxStayCurateScreen> createState() => _LuxStayCurateScreenState();
}

class _LuxStayCurateScreenState extends State<LuxStayCurateScreen> {
  int _day = 0;

  StayDraft get _d => widget.draft;
  StayPlan get _plan => _d.plan;
  int get _days => _d.nights + 1;

  /// How many times "Magic touch" has dealt the days, so each is different.
  int _turn = 0;

  /// What the last touch did, said under the button.
  String? _magicNote;

  void _magic() {
    HapticFeedback.mediumImpact();
    setState(() {
      final n = _d.magicTouch(turn: _turn++);
      _magicNote = n == 0
          ? 'Every part of your stay is already chosen.'
          : '$n experience${n == 1 ? '' : 's'} placed across your '
                '$_days days. Change any of them below.';
    });
  }

  void _clear() {
    HapticFeedback.selectionClick();
    setState(() {
      _plan.picks.clear();
      _plan.placed.clear();
      _magicNote = null;
    });
  }

  /// Why [e] can't be picked for ([day], [slot]), or null if it can.
  String? _blocked(StayExperience e, int day, DaySlot slot) {
    if (!_d.allows(e)) return 'For ${e.minAge} and over';
    if (e.oncePerStay) {
      for (final MapEntry(key: (d, s), value: id) in _plan.picks.entries) {
        if (id == e.id && !(d == day && s == slot)) {
          return 'Chosen for ${DateFormat('EEE').format(_d.checkIn.add(Duration(days: d)))}';
        }
      }
    }
    return null;
  }

  void _pick(int day, DaySlot slot, String? id) {
    HapticFeedback.selectionClick();
    setState(() {
      // Chosen by hand from here on, so a later touch leaves it alone.
      _plan.placed.remove((day, slot));
      if (id == null || _plan.picks[(day, slot)] == id) {
        _plan.picks.remove((day, slot));
      } else {
        _plan.picks[(day, slot)] = id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = _d.stay;
    final b = context.brand;
    final styles = TextStyles(context);
    final chosen = _plan.picks.length;
    return Scaffold(
      backgroundColor: b.scaffold,
      appBar: LuxAppBar(title: s.name, subtitle: '${s.place}, ${s.country}'),
      body: ListView(
        padding: const EdgeInsets.only(top: 18, bottom: 28),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StaySteps(3),
                const SizedBox(height: 6),
                Text('Shape your days', style: styles.heading(fontSize: 30)),
                const SizedBox(height: 4),
                Text(
                  'Everything here is already in your ${_d.suite.name} '
                  'rate. Choose how you would like to spend each day, or '
                  'leave it open: your guide can change it with you at '
                  'the lodge.',
                  style: styles.description().copyWith(
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                _MagicTouch(
                  again: _plan.placed.isNotEmpty,
                  note: _magicNote,
                  onTap: _magic,
                  onClear: _plan.picks.isEmpty ? null : _clear,
                ),
              ],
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
                return Semantics(
                  button: true,
                  selected: on,
                  label: '${stayDayName(_d, i)}, $n chosen',
                  child: ExcludeSemantics(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _day = i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: on ? b.primary : b.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: on ? b.primary : b.hairline,
                          ),
                        ),
                        child: Text(
                          n > 0
                              ? '${stayDayName(_d, i)}  ·  $n'
                              : stayDayName(_d, i),
                          style: styles.regular().copyWith(
                            color: on ? b.onPrimary : b.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          for (final slot in _d.slotsOn(_day)) _slotRow(_day, slot),
          const SizedBox(height: 34),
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
      bottomNavigationBar: StayBottomBar(
        title: usd(_d.total),
        sub: chosen == 0
            ? 'Days left open · decide at the lodge'
            : '$chosen experience${chosen == 1 ? '' : 's'} chosen · included',
        label: 'Review',
        onTap: () => Get.to(() => LuxStayCheckoutScreen(draft: _d)),
      ),
    );
  }

  Widget _slotRow(int day, DaySlot slot) {
    final b = context.brand;
    final styles = TextStyles(context);
    final options = _d.stay.experiences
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
                  color: b.accentText,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(slotName(slot), style: styles.heading(fontSize: 23)),
                const Spacer(),
                Text(
                  picked == null ? 'At leisure' : 'Included',
                  style: styles.description().copyWith(
                    fontSize: 12.5,
                    color: picked == null ? b.textSecondary : b.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height:
                196 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.3),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: options.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                if (i == options.length) {
                  return _LeisureCard(
                    line: _d.stay.leisure,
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
    final b = context.brand;
    final styles = TextStyles(context);
    final n = _plan.extras[e.id] ?? 0;
    final on = n > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: StayPanel(
        selected: on,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            InclusionBadge(e.icon, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    style: styles.regular().copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    e.detail,
                    style: styles.description().copyWith(
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${usd(e.price)} ${unitLabel(e.unit)}'.trim(),
                    style: styles.regular().copyWith(
                      color: b.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (e.maxCount == 1)
              Semantics(
                label: 'Add ${e.title}',
                child: Switch(
                  value: on,
                  activeTrackColor: b.primary,
                  onChanged: (v) => setState(() {
                    HapticFeedback.selectionClick();
                    _plan.extras[e.id] = v ? 1 : 0;
                  }),
                ),
              )
            else
              StayStepper(
                label: e.title,
                value: n,
                min: 0,
                max: e.maxCount,
                onChanged: (v) => setState(() => _plan.extras[e.id] = v),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Magic touch": one tap spreads what the rate includes over the stay.
/// Tapped again, it deals the days differently.
class _MagicTouch extends StatelessWidget {
  const _MagicTouch({
    required this.again,
    required this.note,
    required this.onTap,
    required this.onClear,
  });

  /// It has placed something already, so the next tap re-deals.
  final bool again;
  final String? note;
  final VoidCallback onTap;

  /// Null when there is nothing chosen to clear.
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: b.fill,
        borderRadius: BorderRadius.circular(LuxRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            note ??
                'Not sure where to begin? Let us spread the best of the '
                    'lodge across your days.',
            style: styles.regular().copyWith(fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                button: true,
                label: again ? 'Magic touch, deal again' : 'Magic touch',
                child: ExcludeSemantics(
                  child: Material(
                    color: b.primary,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              size: 18,
                              color: LuxColors.gold,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Magic touch',
                              style: styles.regular().copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: b.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (onClear != null)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: b.textSecondary),
                  onPressed: onClear,
                  child: const Text('Clear all'),
                ),
            ],
          ),
        ],
      ),
    );
  }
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
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    enabled: blocked == null,
    label: '${e.title}. ${blocked ?? e.duration}',
    child: ExcludeSemantics(
      child: Opacity(
        opacity: blocked == null ? 1 : 0.45,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 172,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: Border.all(
                color: selected ? LuxColors.gold : Colors.transparent,
                width: 2.4,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(LuxRadius.card - 2),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  StayPhoto(e.photo),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          selected ? const Color(0xF514352A) : Colors.black87,
                        ],
                        stops: const [0.25, 0.85],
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
                          overflow: TextOverflow.ellipsis,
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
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
      ),
    ),
  );
}

class _LeisureCard extends StatelessWidget {
  const _LeisureCard({
    required this.line,
    required this.selected,
    required this.onTap,
  });

  final String line;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      selected: selected,
      label: 'At leisure. $line',
      child: ExcludeSemantics(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 148,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected ? luxDeep : b.fill,
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: Border.all(
                color: selected ? LuxColors.gold : Colors.transparent,
                width: 2.4,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.self_improvement_outlined,
                  color: selected ? LuxColors.gold : b.accentText,
                  size: 28,
                ),
                const SizedBox(height: 10),
                Text(
                  'At leisure',
                  style: TextStyle(
                    color: selected ? Colors.white : b.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  line,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.white : b.textSecondary,
                    fontSize: 12.5,
                    height: 1.3,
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
