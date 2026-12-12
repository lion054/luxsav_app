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
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/booking/payment_wait_sheet.dart';
import 'package:luxsav_companion/modules/booking/portal_checkout.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/payment_page.dart';

const _hours = '${StayDraft.hoursToSettle} hours';

bool _hold(StayDraft d) => d.payment == StayPayment.hold && d.canHold;

/// "US$200 hold fee" or "Nothing yet": what is paid now.
String _paidLabel(StayDraft d) =>
    _hold(d) ? '${usd(d.dueWithRequest)} hold fee' : 'Nothing yet';

/// The first step of the path, in words.
String _withLabel(StayDraft d) => _hold(d)
    ? 'With your hold fee of ${usd(d.dueWithRequest)}, credited to the stay.'
    : 'Your full booking goes through, with nothing paid yet.';

/// The middle step: what LuxSav does with it.
(String, String) _middleStep(StayDraft d, {required bool sent}) => _hold(d)
    ? (
        sent ? 'We are securing it' : 'We secure it for you',
        'We go to every length for these dates and this suite, and if the '
            'lodge is full we come back with the closest alternatives.',
      )
    : (
        sent ? 'Awaiting confirmation' : 'The lodge confirms your dates',
        'We let you know the moment ${d.stay.name} confirms.',
      );

/// The last step: paying what is left once the stay is confirmed.
(String, String) _lastStep(StayDraft d, {required bool sent}) => (
  sent ? 'Pay within $_hours' : 'You pay within $_hours',
  '${usd(d.balance)} ${_hold(d) ? 'balance ' : ''}is due within $_hours '
      'of confirmation, and the stay is yours.',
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

  bool _busy = false;
  String _attempt = PortalCheckout.newAttemptKey();

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// What the lodge reads with the booking: each day as chosen, and the note.
  List<String> _planLines() {
    final byId = {for (final e in _d.stay.experiences) e.id: e.title};
    return [
      for (var day = 0; day <= _d.nights; day++)
        for (final slot in DaySlot.values)
          if (_d.plan.picks[(day, slot)] case final id?)
            '${stayDayName(_d, day)}, ${slotName(slot).toLowerCase()}: '
                '${byId[id] ?? id}',
    ];
  }

  /// Books the stay on the portal (priced there by the same rate sheet),
  /// then, for a hold, takes the hold fee. A full request is sent as it is.
  Future<void> _send() async {
    final d = _d;
    final hotel = d.stay.hotelId, room = d.suite.roomId;
    if (d.stay.sample || hotel == null || room == null) {
      Get.to(() => LuxStayRequestedScreen(draft: d));
      return;
    }
    final account = Get.find<AccountController>();
    if (!account.signedIn) {
      final ok = await AuthSheet.show(
        context,
        reason: Loc.alized.book_signin_reason,
      );
      if (!ok || !mounted) return;
    }
    final token = account.token;
    if (token == null) return;
    setState(() => _busy = true);
    PortalBooking booking;
    try {
      booking = await CustomerApi.createBooking(
        token,
        serviceType: 'hotel',
        serviceId: hotel,
        start: d.checkIn,
        end: d.checkOut,
        adults: d.party.adults,
        children: d.party.childAges.length,
        notes: d.note,
        returnUrl: 'luxsav://booking',
        idempotencyKey: _attempt,
        more: {
          'rooms': [
            {'id': room, 'number_selected': 1},
          ],
          'child_ages': d.party.childAges,
          if (d.occasion != StayOccasion.none) 'occasion': d.occasion.name,
          'stay_extras': {
            for (final e in d.plan.extras.entries)
              if (e.value > 0) e.key: e.value,
          },
          'stay_plan': _planLines(),
          'stay_payment': _hold(d) ? 'hold' : 'full',
        },
      );
    } on CustomerApiException catch (e) {
      HapticFeedback.heavyImpact();
      if (!mounted) return;
      setState(() => _busy = false);
      if (!e.isOffline) _attempt = PortalCheckout.newAttemptKey();
      if (e.isSignedOut) await account.signOut();
      return _snack(
        e.message.isEmpty ? Loc.alized.book_not_bookable : e.message,
      );
    }
    if (!mounted) return;
    if (!_hold(d)) {
      setState(() => _busy = false);
      Get.to(() => LuxStayRequestedScreen(draft: d, code: booking.code));
      return;
    }
    try {
      final steps = await PortalCheckout.startPayment(token, [booking]);
      if (!mounted) return;
      final opened = await PaymentPage.open(steps.first.url);
      if (!mounted) return;
      setState(() => _busy = false);
      if (!opened) return _snack(Loc.alized.payment_open_failed);
      final paid = await PaymentWaitSheet.show(
        context,
        token: token,
        steps: steps,
        bookings: [booking],
        partOk: true,
      );
      if (!mounted || paid == null) return;
      Get.to(() => LuxStayRequestedScreen(draft: d, code: booking.code));
    } on CustomerApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _attempt = PortalCheckout.newAttemptKey();
      _snack(e.message.isEmpty ? Loc.alized.payment_open_failed : e.message);
    }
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
    final canHold = d.canHold;
    if (!canHold) d.payment = StayPayment.full;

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
              'These lodges are often fully booked, so every stay is '
              'confirmed with the lodge before it is yours.',
              style: styles.description().copyWith(
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
          ),
          if (canHold) ...[
            _PayOption(
              title: 'Hold it for ${usd(d.hold)}',
              amount: usd(d.hold),
              detail:
                  'Paid now and credited to your stay. We fight for these '
                  'dates and this suite, and if the lodge is full we come '
                  'back with the closest alternatives. The balance of '
                  '${usd(d.total - d.hold)} is due within $_hours of '
                  'confirmation.',
              selected: d.payment == StayPayment.hold,
              onTap: () => _pay(StayPayment.hold),
            ),
            const SizedBox(height: 12),
          ],
          _PayOption(
            title: 'Book in full',
            amount: usd(d.total),
            detail:
                'Your booking goes straight through, with nothing paid '
                'now. Once it is confirmed you have $_hours to pay the '
                'whole stay.',
            selected: d.payment == StayPayment.full,
            onTap: () => _pay(StayPayment.full),
          ),
          const SizedBox(height: 26),
          const StayLabel('What happens next'),
          StayTimeline(
            current: 0,
            steps: [
              ('You send this request', _withLabel(d)),
              _middleStep(d, sent: false),
              _lastStep(d, sent: false),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'If we cannot secure the stay or an alternative you accept, '
            'the hold fee is returned in full.',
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
        title: _hold(d) ? usd(d.dueWithRequest) : usd(d.total),
        sub: _hold(d)
            ? 'hold now · ${usd(d.balance)} after confirmation'
            : 'nothing now · within $_hours of confirmation',
        label: _busy
            ? 'Sending…'
            : (_hold(d) ? 'Pay hold fee' : 'Send booking'),
        buttonWidth: 176,
        enabled: !_busy,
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
  const LuxStayRequestedScreen({super.key, required this.draft, this.code});

  final StayDraft draft;

  /// The booking's reference on the portal; null for a design sample.
  final String? code;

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
                    (
                      _hold(d) ? 'Hold fee paid' : 'Booking sent',
                      _withLabel(d),
                    ),
                    _middleStep(d, sent: true),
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
                    if (code != null) _line(context, 'Reference', code!),
                    _line(context, 'Suite', d.suite.name),
                    _line(
                      context,
                      'Guests',
                      '${guestsLabel(d.party)} · ${nightsLabel(d.nights)}',
                    ),
                    if (d.occasion != StayOccasion.none)
                      _line(context, 'Occasion', d.occasion.label),
                    _line(context, 'Total', usd(d.total)),
                    _line(context, 'Paid now', _paidLabel(d)),
                    _line(
                      context,
                      'Due after confirmation',
                      '${usd(d.balance)} within $_hours',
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
