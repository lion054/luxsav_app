import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_curate_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';
import 'package:luxsav_companion/modules/luxstay/luxstays_screen.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

const _hours = '${StayDraft.hoursToSettle} hours';

/// "US$300 deposit" or "US$14,000 in full": what goes with the request.
String _paidLabel(StayDraft d) =>
    '${usd(d.dueWithRequest)} '
    '${d.payment == StayPayment.full ? 'in full' : 'deposit'}';

/// "With your deposit of US$300." or "With your payment in full of …".
String _withLabel(StayDraft d) => d.payment == StayPayment.full
    ? 'With your payment in full of ${usd(d.dueWithRequest)}.'
    : 'With your deposit of ${usd(d.dueWithRequest)}.';

/// The last step of a request's path: a deposit's balance, due within a day
/// of the lodge confirming; or, paid in full, nothing more.
(String, String) _lastStep(StayDraft d, {required bool sent}) => d.balance > 0
    ? (
        sent ? 'Balance within $_hours' : 'You pay the balance within $_hours',
        '${usd(d.balance)} is due within $_hours of the lodge confirming, '
            'and your stay is secured.',
      )
    : (
        sent ? 'Stay secured' : 'Your stay is secured',
        'Nothing more to pay once the lodge confirms.',
      );

/// Step 4: the whole stay on one page, how to pay for it, and what happens
/// once it is sent. A LuxStay is requested, not bought outright: a payment
/// goes with the request (everything, or a deposit), the lodge confirms the
/// dates, and a deposit's balance is then due within 24 hours.
class LuxStayCheckoutScreen extends StatefulWidget {
  const LuxStayCheckoutScreen({super.key, required this.draft});

  final StayDraft draft;

  @override
  State<LuxStayCheckoutScreen> createState() => _LuxStayCheckoutScreenState();
}

class _LuxStayCheckoutScreenState extends State<LuxStayCheckoutScreen> {
  StayDraft get _d => widget.draft;

  void _pay(StayPayment p) {
    HapticFeedback.selectionClick();
    setState(() => _d.payment = p);
  }

  void _send() {
    // Phase 2: send [_d] to the portal here, and open the next page with
    // the request it returns. The template lodges only show what follows.
    Get.to(() => LuxStayRequestedScreen(draft: _d));
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final s = d.stay;
    final b = context.brand;
    final styles = TextStyles(context);
    final byId = {for (final e in s.experiences) e.id: e};
    final days = [
      for (var day = 0; day <= d.nights; day++)
        if (d.plan.picks.keys.any((k) => k.$1 == day)) day,
    ];
    final extras = [
      for (final e in s.extras)
        if ((d.plan.extras[e.id] ?? 0) > 0) e,
    ];
    final canDeposit = s.deposit < d.total;
    if (!canDeposit) d.payment = StayPayment.full;

    return Scaffold(
      backgroundColor: b.scaffold,
      appBar: LuxAppBar(title: s.name, subtitle: '${s.place}, ${s.country}'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        children: [
          const StaySteps(4),
          const SizedBox(height: 6),
          Text('Review and request', style: styles.heading(fontSize: 30)),
          const SizedBox(height: 4),
          Text(
            'Check your stay, choose how you would like to pay, and send '
            'it to the lodge.',
            style: styles.description().copyWith(fontSize: 14, height: 1.45),
          ),
          const SizedBox(height: 22),
          _Summary(draft: d),
          const SizedBox(height: 26),
          const StayLabel('Your days'),
          if (days.isEmpty)
            Text(
              'Left open. You will decide each day with your guide; '
              'everything on offer is included.',
              style: styles.regular().copyWith(fontSize: 14.5, height: 1.5),
            )
          else
            for (final day in days)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stayDayName(d, day),
                      style: styles.regular().copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final slot in DaySlot.values)
                      if (d.plan.picks[(day, slot)] case final id?)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            '${slotName(slot)} · ${byId[id]?.title ?? ''}',
                            style: styles.description().copyWith(
                              fontSize: 14,
                              height: 1.35,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
          if (extras.isNotEmpty) ...[
            const SizedBox(height: 14),
            const StayLabel('Extras'),
            for (final e in extras)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  (d.plan.extras[e.id] ?? 0) > 1
                      ? '${e.title} × ${d.plan.extras[e.id]}'
                      : e.title,
                  style: styles.regular().copyWith(fontSize: 14.5),
                ),
              ),
          ],
          const SizedBox(height: 22),
          StayPriceCard(draft: d, withExtras: true),
          const SizedBox(height: 26),
          const StayLabel('How you would like to pay'),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              'These lodges are often fully booked, so the lodge confirms '
              'your dates before the stay is yours, whichever you choose.',
              style: styles.description().copyWith(
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
          ),
          if (canDeposit) ...[
            _PayOption(
              title: 'Pay a deposit',
              amount: usd(s.deposit),
              detail:
                  'Sent with your request. The balance of '
                  '${usd(d.total - s.deposit)} is due within $_hours of the '
                  'lodge confirming.',
              selected: d.payment == StayPayment.deposit,
              onTap: () => _pay(StayPayment.deposit),
            ),
            const SizedBox(height: 12),
          ],
          _PayOption(
            title: 'Pay in full',
            amount: usd(d.total),
            detail:
                'Sent with your request. Nothing more to pay once the '
                'lodge confirms.',
            selected: d.payment == StayPayment.full,
            onTap: () => _pay(StayPayment.full),
          ),
          const SizedBox(height: 26),
          const StayLabel('What happens next'),
          StayTimeline(
            current: 0,
            steps: [
              ('You send this request', _withLabel(d)),
              (
                'The lodge confirms your dates',
                'Every request is checked first, paid in full or not. We '
                    'let you know as soon as they confirm.',
              ),
              _lastStep(d, sent: false),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'If the lodge cannot confirm your dates, what you paid is '
            'returned in full.',
            style: styles.description().copyWith(fontSize: 13, height: 1.45),
          ),
          if (s.sample) ...[
            const SizedBox(height: 20),
            const StayPreviewNote(
              'This lodge is a design sample. Sending shows what follows; '
              'nothing reaches a lodge and nothing is charged.',
            ),
          ],
        ],
      ),
      bottomNavigationBar: StayBottomBar(
        title: usd(d.dueWithRequest),
        sub: d.balance > 0
            ? 'deposit now · ${usd(d.balance)} after confirmation'
            : 'in full, with your request',
        label: 'Send request',
        buttonWidth: 176,
        onTap: _send,
      ),
    );
  }
}

/// The stay in a few lines: where, when, which suite, who, and why.
class _Summary extends StatelessWidget {
  const _Summary({required this.draft});

  final StayDraft draft;

  @override
  Widget build(BuildContext context) {
    final d = draft;
    final s = d.stay;
    final b = context.brand;
    final styles = TextStyles(context);
    final ages = d.party.childAges;
    final rows = <(IconData, String, String)>[
      (
        Icons.calendar_today_outlined,
        'Dates',
        '${stayDates(d.checkIn, d.checkOut)} · ${nightsLabel(d.nights)}',
      ),
      (Icons.king_bed_outlined, 'Suite', d.suite.name),
      (
        Icons.people_outline,
        'Guests',
        ages.isEmpty
            ? guestsLabel(d.party)
            : '${guestsLabel(d.party)} '
                  '(${ages.map((a) => a == 0 ? 'under 1' : '$a').join(', ')})',
      ),
      if (d.occasion != StayOccasion.none)
        (d.occasion.icon, 'Occasion', d.occasion.label),
      if (d.note.isNotEmpty)
        (Icons.edit_note_outlined, 'For the lodge', d.note),
    ];
    return Container(
      decoration: BoxDecoration(
        color: b.surface,
        borderRadius: BorderRadius.circular(LuxRadius.card),
        border: Border.all(color: b.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(LuxRadius.small + 2),
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: StayPhoto(s.photos.first),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s.place}, ${s.country}'.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: b.accentText,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: styles
                            .cardName(fontSize: 23)
                            .copyWith(height: 1.1),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${s.style} · full board',
                        style: styles.description().copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (final (icon, label, value) in rows) ...[
            Divider(height: 1, color: b.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 18, color: b.accentText),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 76,
                    child: Text(
                      label,
                      style: styles.description().copyWith(fontSize: 13.5),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      value,
                      style: styles.regular().copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One way to pay: its name, the amount, and what it means.
class _PayOption extends StatelessWidget {
  const _PayOption({
    required this.title,
    required this.amount,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final String title, amount, detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '$title, $amount. $detail',
      child: ExcludeSemantics(
        child: StayPanel(
          selected: selected,
          onTap: onTap,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 22,
                  color: selected ? b.primary : b.hairline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: styles.regular().copyWith(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(amount, style: styles.price(fontSize: 21)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: styles.description().copyWith(
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The request's path as a short timeline: steps before [current] are done,
/// [current] is where it stands, the rest are still to come.
class StayTimeline extends StatelessWidget {
  const StayTimeline({super.key, required this.steps, required this.current});

  final List<(String, String)> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return Column(
      children: [
        for (final (i, (title, detail)) in steps.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= current ? b.primary : Colors.transparent,
                        border: Border.all(
                          color: i <= current ? b.primary : b.hairline,
                          width: 1.2,
                        ),
                      ),
                      child: i < current
                          ? Icon(Icons.check, size: 16, color: b.onPrimary)
                          : Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: i == current
                                    ? b.onPrimary
                                    : b.textSecondary,
                              ),
                            ),
                    ),
                    if (i < steps.length - 1)
                      Expanded(
                        child: Container(
                          width: 1.2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: i < current ? b.primary : b.hairline,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 3,
                      bottom: i < steps.length - 1 ? 18 : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: styles.regular().copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          detail,
                          style: styles.description().copyWith(
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// After the request is sent: where it stands and what comes next. Going
/// back from here leaves the booking path altogether.
class LuxStayRequestedScreen extends StatelessWidget {
  const LuxStayRequestedScreen({super.key, required this.draft});

  final StayDraft draft;

  void _done(BuildContext context) =>
      Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final d = draft;
    final s = d.stay;
    final b = context.brand;
    final styles = TextStyles(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _done(context);
      },
      child: Scaffold(
        backgroundColor: b.scaffold,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
            children: [
              const Center(child: InclusionBadge(Icons.check, size: 72)),
              const SizedBox(height: 22),
              Center(
                child: Text(
                  s.sample ? 'Request preview' : 'Request sent',
                  textAlign: TextAlign.center,
                  style: styles.heading(fontSize: 32),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${s.name}\n${stayDates(d.checkIn, d.checkOut)}',
                textAlign: TextAlign.center,
                style: styles.description().copyWith(
                  fontSize: 14.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                decoration: BoxDecoration(
                  color: b.surface,
                  borderRadius: BorderRadius.circular(LuxRadius.card),
                  border: Border.all(color: b.hairline),
                ),
                child: StayTimeline(
                  current: 1,
                  steps: [
                    ('Request sent', _withLabel(d)),
                    (
                      'Awaiting confirmation',
                      '${s.name} is checking your dates, as it does for '
                          'every stay, paid in full or not. We let you '
                          'know as soon as they confirm.',
                    ),
                    _lastStep(d, sent: true),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                decoration: BoxDecoration(
                  color: b.fill,
                  borderRadius: BorderRadius.circular(LuxRadius.card),
                ),
                child: Column(
                  children: [
                    _line(context, 'Suite', d.suite.name),
                    _line(
                      context,
                      'Guests',
                      '${guestsLabel(d.party)} · ${nightsLabel(d.nights)}',
                    ),
                    if (d.occasion != StayOccasion.none)
                      _line(context, 'Occasion', d.occasion.label),
                    _line(context, 'Total', usd(d.total)),
                    _line(context, 'With your request', _paidLabel(d)),
                    if (d.balance > 0)
                      _line(
                        context,
                        'Balance',
                        '${usd(d.balance)} within $_hours of confirmation',
                      ),
                  ],
                ),
              ),
              if (s.sample) ...[
                const SizedBox(height: 16),
                const StayPreviewNote(
                  'This lodge is a design sample, so this request was not '
                  'sent and nothing was charged.',
                ),
              ],
              const SizedBox(height: 26),
              CommonButton(buttonText: 'Done', onTap: () => _done(context)),
              const SizedBox(height: 12),
              CommonButton(
                isOutlined: true,
                buttonText: 'Browse more LuxStays',
                onTap: () {
                  _done(context);
                  LuxStaysScreen.open();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyles(context).description().copyWith(fontSize: 13.5),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyles(
              context,
            ).regular().copyWith(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
