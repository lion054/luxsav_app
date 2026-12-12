import 'dart:async';

import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/services/payment_page.dart';

/// Shown while the traveller pays on the business's payment page, which opens
/// inside the app ([PaymentPage]). The portal is the only one that knows
/// whether the gateway took the money, so this asks it: the moment the payment
/// page hands the traveller back, whenever the app comes back to the front,
/// every few seconds while it is open, and when they tap the button.
///
/// A trip of several bookings is several payments, one invoice each, so the
/// [steps] are walked in order: when one is paid the next page opens. It closes
/// with the bookings once every one is paid, or with null if they pay later.
class PaymentWaitSheet extends StatefulWidget {
  const PaymentWaitSheet({
    super.key,
    required this.token,
    required this.steps,
    required this.bookings,
    this.partOk = false,
  });

  final String token;

  /// A part payment finishes it too: a LuxStay's hold fee, with the balance
  /// due once the stay is confirmed.
  final bool partOk;

  /// The payments to make, in order. The first page is already open.
  final List<PaymentStart> steps;
  final List<PortalBooking> bookings;

  static Future<List<PortalBooking>?> show(
    BuildContext context, {
    required String token,
    required List<PaymentStart> steps,
    required List<PortalBooking> bookings,
    bool partOk = false,
  }) => showModalBottomSheet<List<PortalBooking>>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: AppTheme.backgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => PaymentWaitSheet(
      token: token,
      steps: steps,
      bookings: bookings,
      partOk: partOk,
    ),
  );

  /// How often it asks while open.
  static Duration poll = const Duration(seconds: 5);

  @override
  State<PaymentWaitSheet> createState() => _PaymentWaitSheetState();
}

class _PaymentWaitSheetState extends State<PaymentWaitSheet>
    with WidgetsBindingObserver {
  Timer? _timer;
  StreamSubscription<PaymentReturn>? _returned;
  bool _checking = false;
  String? _message;
  int _step = 0;
  late final Map<String, PortalBooking> _latest = {
    for (final b in widget.bookings) b.code: b,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(PaymentWaitSheet.poll, (_) => _check(quiet: true));
    // Back from the payment page: ask at once, no tap needed.
    _returned = PaymentPage.returns.listen((r) {
      if (!mounted) return;
      if (r.cancelled) {
        setState(() => _message = Loc.alized.payment_cancelled_message);
        return;
      }
      _check();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _returned?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<bool> _open(PaymentStart step) => PaymentPage.open(step.url);

  Future<void> _reopen() async {
    if (_step >= widget.steps.length) return;
    final opened = await _open(widget.steps[_step]);
    if (!mounted || opened) return;
    setState(() => _message = Loc.alized.payment_open_failed);
  }

  Future<void> _check({bool quiet = false}) async {
    if (_checking || _step >= widget.steps.length) return;
    setState(() {
      _checking = true;
      if (!quiet) _message = null;
    });
    try {
      final code = widget.steps[_step].code;
      final result = await CustomerApi.check(widget.token, code);
      if (!mounted) return;
      _latest[code] = result.booking;
      final status = result.booking.status;

      if (status == BookingStatus.cancelled) {
        setState(() {
          _checking = false;
          _message = Loc.alized.payment_failed_message;
        });
        return;
      }
      if (status.isPaid ||
          (widget.partOk && status == BookingStatus.partiallyPaid)) {
        if (_step + 1 >= widget.steps.length) {
          // Paid: the moment Analytics' revenue reports count.
          final all = [for (final b in widget.bookings) _latest[b.code] ?? b];
          unawaited(
            AnalyticsService.purchase(
              AnalyticsService.anonymousId(all.map((b) => b.code)),
              AnalyticsService.itemsOf(all),
            ),
          );
          Navigator.pop(context, [
            for (final b in widget.bookings) _latest[b.code] ?? b,
          ]);
          return;
        }
        // On to the next invoice.
        setState(() {
          _step++;
          _checking = false;
          _message = Loc.alized.payment_step_next;
        });
        final opened = await _open(widget.steps[_step]);
        if (mounted && !opened) {
          setState(() => _message = Loc.alized.payment_open_failed);
        }
        return;
      }
      setState(() {
        _checking = false;
        if (!quiet) {
          _message = result.state == PaymentState.failed
              ? Loc.alized.payment_failed_message
              : Loc.alized.payment_pending_message;
        }
      });
    } on CustomerApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        if (!quiet) _message = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.steps.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                Loc.alized.payment_step_of(
                  (_step + 1).clamp(1, widget.steps.length),
                  widget.steps.length,
                ),
                style: TextStyle(
                  color: AppTheme.accentTextColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Text(
            Loc.alized.payment_confirm_title,
            style: TextStyles(context).heading(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(
            Loc.alized.payment_wait_body,
            style: TextStyles(context).description().copyWith(fontSize: 14),
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                _message!,
                style: TextStyle(
                  color: AppTheme.accentTextColor,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          CommonButton(
            buttonText: _checking
                ? Loc.alized.payment_checking
                : Loc.alized.payment_confirm_button,
            isClickable: !_checking,
            onTap: _checking ? null : _check,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _reopen,
              child: Text(Loc.alized.payment_open_again),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(Loc.alized.payment_later),
            ),
          ),
          Center(
            child: Text(
              Loc.alized.payment_later_note,
              textAlign: TextAlign.center,
              style: TextStyles(context).description().copyWith(fontSize: 12.5),
            ),
          ),
        ],
      ),
    ),
  );
}
