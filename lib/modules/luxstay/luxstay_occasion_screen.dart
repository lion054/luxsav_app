import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_curate_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// Step 2: what the stay is for. The lodge marks an occasion; a honeymoon
/// also brings its offer when the party and suite qualify. Skipping is one
/// tap: "Simply time away" is chosen to begin with.
class LuxStayOccasionScreen extends StatefulWidget {
  const LuxStayOccasionScreen({super.key, required this.draft});

  final StayDraft draft;

  @override
  State<LuxStayOccasionScreen> createState() => _LuxStayOccasionScreenState();
}

class _LuxStayOccasionScreenState extends State<LuxStayOccasionScreen> {
  late final _note = TextEditingController(text: widget.draft.note);

  /// Occasions first, "Simply time away" last.
  static const _order = [
    StayOccasion.honeymoon,
    StayOccasion.anniversary,
    StayOccasion.birthday,
    StayOccasion.proposal,
    StayOccasion.family,
    StayOccasion.none,
  ];

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _pick(StayOccasion o) {
    HapticFeedback.selectionClick();
    setState(() => widget.draft.occasion = o);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    final s = d.stay;
    final b = context.brand;
    final styles = TextStyles(context);
    final q = d.quote;
    final honeymoon = d.occasion == StayOccasion.honeymoon;
    final hasOffer = s.offers.any((o) => o.kind == OfferKind.honeymoon);
    return Scaffold(
      backgroundColor: b.scaffold,
      appBar: LuxAppBar(title: s.name, subtitle: '${s.place}, ${s.country}'),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
          children: [
            const StaySteps(2),
            const SizedBox(height: 6),
            Text('Are you celebrating?', style: styles.heading(fontSize: 30)),
            const SizedBox(height: 4),
            Text(
              'Tell the lodge and they will mark it in their own way. '
              'If this is simply time away, carry on.',
              style: styles.description().copyWith(fontSize: 14, height: 1.45),
            ),
            const SizedBox(height: 22),
            for (var i = 0; i < _order.length; i += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final o in _order.skip(i).take(2)) ...[
                        if (o != _order[i]) const SizedBox(width: 12),
                        Expanded(
                          child: _OccasionTile(
                            occasion: o,
                            selected: d.occasion == o,
                            onTap: () => _pick(o),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (honeymoon && hasOffer) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: b.fill,
                  borderRadius: BorderRadius.circular(LuxRadius.card - 4),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_awesome, size: 18, color: b.accentText),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        q.honeymoonSaving > 0
                            ? 'Honeymoon offer applied: one of you stays at '
                                  'half the rate. '
                                  '${usd(q.honeymoonSaving)} off your stay.'
                            : 'The honeymoon rate is for two adults on their '
                                  'own in a suite priced per person. The '
                                  'lodge will still mark the occasion.',
                        style: styles.regular().copyWith(
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 26),
            const StayLabel('Anything the lodge should know'),
            TextField(
              controller: _note,
              onChanged: (v) => d.note = v.trim(),
              minLines: 3,
              maxLines: 5,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              style: styles.regular().copyWith(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'A diet, a surprise, an early arrival…',
                hintStyle: styles.description().copyWith(fontSize: 15),
                filled: true,
                fillColor: b.surface,
                contentPadding: const EdgeInsets.all(14),
                counterStyle: styles.description().copyWith(fontSize: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(LuxRadius.card - 4),
                  borderSide: BorderSide(color: b.hairline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(LuxRadius.card - 4),
                  borderSide: BorderSide(color: b.primary, width: 1.5),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: StayBottomBar(
        title: usd(q.total),
        sub: d.occasion == StayOccasion.none
            ? '${nightsLabel(d.nights)} · ${guestsLabel(d.party)}'
            : '${d.occasion.label} · ${nightsLabel(d.nights)}',
        label: 'Continue',
        onTap: () {
          FocusScope.of(context).unfocus();
          Get.to(() => LuxStayCurateScreen(draft: d));
        },
      ),
    );
  }
}

class _OccasionTile extends StatelessWidget {
  const _OccasionTile({
    required this.occasion,
    required this.selected,
    required this.onTap,
  });

  final StayOccasion occasion;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '${occasion.label}. ${occasion.line}',
      child: ExcludeSemantics(
        child: StayPanel(
          selected: selected,
          onTap: onTap,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InclusionBadge(occasion.icon, size: 44),
                  const Spacer(),
                  Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 22,
                    color: selected ? b.primary : b.hairline,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                occasion.label,
                style: styles.regular().copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                occasion.line,
                style: styles.description().copyWith(
                  fontSize: 12.5,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
