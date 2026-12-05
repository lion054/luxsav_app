import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/skeleton.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:luxsav_companion/modules/tanova/concierge_chat.dart';
import 'package:luxsav_companion/modules/trips/rate_sheet.dart';
import 'package:luxsav_companion/services/payment_page.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/modules/booking/booking_timeline.dart';
import 'package:luxsav_companion/modules/booking/payment_wait_sheet.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// The traveller's bookings as the portal holds them: the same records the
/// vendor sees, each with where it stands. One that was made but not paid can
/// be paid, or cancelled, from here.
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<PortalBooking>? _bookings;
  String? _error;
  final _busy = <String>{};

  String? get _token => Get.find<AccountController>().token;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = _token;
    if (token == null) return;
    try {
      final list = await CustomerApi.bookings(token);
      if (!mounted) return;
      setState(() {
        _bookings = list;
        _error = null;
      });
    } on CustomerApiException catch (e) {
      if (!mounted) return;
      if (e.isSignedOut) await Get.find<AccountController>().signOut();
      setState(() => _error = Loc.alized.booking_load_failed);
    }
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pay(PortalBooking b) async {
    final token = _token;
    if (token == null) return;
    setState(() => _busy.add(b.code));
    try {
      final step = await CustomerApi.pay(token, b.code);
      if (!mounted) return;
      final opened = await PaymentPage.open(step.url);
      if (!mounted) return;
      if (!opened) return _snack(Loc.alized.payment_open_failed);
      await PaymentWaitSheet.show(
        context,
        token: token,
        steps: [step],
        bookings: [b],
      );
    } on CustomerApiException catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy.remove(b.code));
    }
    await _load();
  }

  /// "How was it?": a real review of what they booked, on the portal.
  Future<void> _rate(PortalBooking b) async {
    final token = _token;
    if (token == null) return;
    String? status;
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RateSheet(
        title: b.title,
        onSend: (stars, comment) async {
          status = await CustomerApi.review(
            token,
            b.code,
            stars: stars,
            comment: comment,
          );
        },
      ),
    );
    if (sent != true || !mounted) return;
    _snack(
      status == 'approved'
          ? Loc.alized.thanks_for_review
          : Loc.alized.review_pending_note,
    );
    await _load();
  }

  /// A tip for the team, paid on the business's own payment page.
  Future<void> _tip(PortalBooking b) async {
    final token = _token;
    final v = b.voucher;
    if (token == null || v == null) return;
    final amount = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          _TipSheet(currency: b.currency, suggested: v.tipSuggested),
    );
    if (amount == null || amount <= 0 || !mounted) return;
    setState(() => _busy.add(b.code));
    try {
      final step = await CustomerApi.tip(token, b.code, amount);
      if (!mounted) return;
      final opened = await PaymentPage.open(step.url);
      if (!mounted) return;
      _snack(opened ? Loc.alized.tip_thanks : Loc.alized.payment_open_failed);
    } on CustomerApiException catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy.remove(b.code));
    }
    await _load();
  }

  Future<void> _cancel(PortalBooking b) async {
    final token = _token;
    if (token == null) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: Text(
          Loc.alized.booking_cancel,
          style: TextStyles(ctx).heading(fontSize: 24),
        ),
        content: Text(Loc.alized.booking_cancel_confirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(Loc.alized.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.redErrorColor,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(Loc.alized.booking_cancel),
          ),
        ],
      ),
    );
    if (sure != true) return;
    setState(() => _busy.add(b.code));
    try {
      await CustomerApi.cancel(token, b.code);
    } on CustomerApiException catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy.remove(b.code));
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final list = _bookings;
    return LuxPage(
      title: Loc.alized.my_bookings,
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
      children: [
        if (list == null && _error == null)
          const Padding(padding: EdgeInsets.only(top: 8), child: SkeletonList())
        else if (_error != null && list == null)
          EmptyState(
            icon: Icons.cloud_off_outlined,
            title: Loc.alized.boot_offline_title,
            message: _error,
            action: CommonButton(
              buttonText: Loc.alized.boot_retry,
              onTap: () {
                setState(() => _error = null);
                _load();
              },
            ),
          )
        else if (list!.isEmpty)
          EmptyState(
            icon: Icons.confirmation_number_outlined,
            title: Loc.alized.my_bookings_none_h,
            message: Loc.alized.my_bookings_none_body,
          )
        else
          for (final b in list) ...[
            _BookingCard(
              booking: b,
              busy: _busy.contains(b.code),
              onPay: () => _pay(b),
              onCancel: () => _cancel(b),
              onRate: () => _rate(b),
              onTip: () => _tip(b),
            ),
            const SizedBox(height: 14),
          ],
      ],
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.busy,
    required this.onPay,
    required this.onCancel,
    required this.onRate,
    required this.onTip,
  });

  final VoidCallback onTip;
  final PortalBooking booking;
  final bool busy;
  final VoidCallback onPay;
  final VoidCallback onCancel;
  final VoidCallback onRate;

  String _status() => switch (booking.status) {
    BookingStatus.awaitingPayment => Loc.alized.booking_status_awaiting,
    BookingStatus.partiallyPaid => Loc.alized.booking_status_partial,
    BookingStatus.paid => Loc.alized.booking_status_paid,
    BookingStatus.confirmed => Loc.alized.booking_status_confirmed,
    BookingStatus.completed => Loc.alized.booking_status_completed,
    BookingStatus.cancelled => Loc.alized.booking_status_cancelled,
    BookingStatus.unknown => '',
  };

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final date = b.startDate == null
        ? null
        : DateFormat('EEE d MMM yyyy').format(b.startDate!);
    final good = b.status.isPaid;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(LuxRadius.card),
        border: AppTheme.hairlineBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  b.title.isEmpty ? Loc.alized.my_bookings : b.title,
                  style: TextStyles(context).cardName(fontSize: 21),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: good
                      ? LuxColors.green
                      : (b.status == BookingStatus.cancelled
                            ? (AppTheme.isLightMode
                                  ? LuxColors.tint
                                  : LuxColors.darkSurface)
                            : LuxColors.gold),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _status(),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: good
                        ? LuxColors.white
                        : (b.status == BookingStatus.cancelled
                              ? AppTheme.secondaryTextColor
                              : LuxColors.charcoal),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [?date, if (b.guests > 0) '${b.guests} guests'].join(' · '),
            style: TextStyles(context).description().copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 4),
          Text(
            '${Loc.alized.booking_reference} ${b.reference}',
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
          if (b.status != BookingStatus.cancelled &&
              BookingTimeline.shows(b.voucher)) ...[
            const SizedBox(height: 14),
            BookingTimeline(voucher: b.voucher!),
          ],
          const SizedBox(height: 10),
          Text(
            CurrencyController.charged(b.total, b.currency),
            style: TextStyles(context).price(fontSize: 22),
          ),
          if (b.status == BookingStatus.partiallyPaid)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${Loc.alized.booking_status_paid} '
                '${CurrencyController.charged(b.paid, b.currency)} · '
                '${CurrencyController.charged(b.balance, b.currency)}',
                style: TextStyles(context).description().copyWith(fontSize: 13),
              ),
            ),
          if (b.cancellation case final c? when b.status.isPaid)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                c.feePercent <= 0
                    ? Loc.alized.cancel_free_now
                    : Loc.alized.cancel_costs_now(
                        '${c.feePercent.toStringAsFixed(0)}%',
                        CurrencyController.charged(c.refundDue, b.currency),
                      ),
                style: TextStyles(context).description().copyWith(fontSize: 13),
              ),
            ),
          if (b.status != BookingStatus.cancelled)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: AppTheme.primaryColor,
                ),
                // To a person at LuxSav, the booking already named.
                onPressed: () => launchUrl(
                  ConciergeChat.whatsApp.replace(
                    queryParameters: {
                      'text': Loc.alized.booking_message_text(
                        b.title,
                        b.reference,
                      ),
                    },
                  ),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.chat_outlined, size: 18),
                label: Text(Loc.alized.booking_message),
              ),
            ),
          if (b.canReview) ...[
            const SizedBox(height: 12),
            CommonButton(
              buttonText: Loc.alized.rate_booking,
              isOutlined: true,
              isClickable: !busy,
              onTap: busy ? null : onRate,
            ),
          ],
          if (b.voucher?.canTip ?? false) ...[
            const SizedBox(height: 12),
            CommonButton(
              buttonText: Loc.alized.tip_team,
              isOutlined: true,
              isClickable: !busy,
              onTap: busy ? null : onTip,
            ),
          ],
          if ((b.voucher?.tipGiven ?? 0) > 0) ...[
            const SizedBox(height: 8),
            Text(
              Loc.alized.tip_given(
                CurrencyController.charged(b.voucher!.tipGiven, b.currency),
              ),
              style: TextStyles(context).description().copyWith(fontSize: 13),
            ),
          ],
          if (b.status.isOpen) ...[
            const SizedBox(height: 12),
            CommonButton(
              buttonText: Loc.alized.booking_pay_now,
              isClickable: !busy,
              onTap: busy ? null : onPay,
            ),
            // Money already taken is returned by the business, not by a tap.
            if (b.status == BookingStatus.awaitingPayment)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: AppTheme.redErrorColor,
                  ),
                  onPressed: busy ? null : onCancel,
                  child: Text(Loc.alized.booking_cancel),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// How much to tip: the amounts the business suggests, or another.
class _TipSheet extends StatefulWidget {
  const _TipSheet({required this.currency, required this.suggested});

  final String currency;
  final List<int> suggested;

  @override
  State<_TipSheet> createState() => _TipSheetState();
}

class _TipSheetState extends State<_TipSheet> {
  late double? _amount = widget.suggested.length > 1
      ? widget.suggested[1].toDouble()
      : (widget.suggested.isNotEmpty
            ? widget.suggested.first.toDouble()
            : null);
  final _other = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = Loc.alized;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.tip_team,
            style: TextStyles(context).bold().copyWith(fontSize: 20),
          ),
          const SizedBox(height: 6),
          Text(
            l.tip_sub,
            style: TextStyles(context).description().copyWith(fontSize: 14),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in widget.suggested)
                ChoiceChip(
                  label: Text(
                    CurrencyController.charged(a.toDouble(), widget.currency),
                  ),
                  selected: _other.text.isEmpty && _amount == a.toDouble(),
                  selectedColor: LuxColors.green,
                  labelStyle: TextStyle(
                    color: _other.text.isEmpty && _amount == a.toDouble()
                        ? Colors.white
                        : null,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() {
                    _other.clear();
                    _amount = a.toDouble();
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _other,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.tip_other,
              suffixText: widget.currency,
            ),
            onChanged: (t) =>
                setState(() => _amount = double.tryParse(t.trim())),
          ),
          const SizedBox(height: 16),
          CommonButton(
            buttonText: l.tip_send(
              _amount == null
                  ? ''
                  : CurrencyController.charged(_amount!, widget.currency),
            ),
            isClickable: (_amount ?? 0) >= 1,
            onTap: (_amount ?? 0) >= 1
                ? () => Navigator.pop(context, _amount)
                : null,
          ),
        ],
      ),
    );
  }
}
