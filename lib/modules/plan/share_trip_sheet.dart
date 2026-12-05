import 'dart:async';
import 'dart:io';

import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/plan_export.dart';
import 'package:luxsav_companion/services/trip_pdf.dart';
import 'package:luxsav_companion/services/trip_share.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

/// Sharing a trip: a QR code a friend scans in their LuxSav app to get the same
/// plan, a designed PDF, the plan as text, and the code to copy and paste.
class ShareTripSheet extends StatefulWidget {
  const ShareTripSheet({super.key, required this.plan});

  final TripPlan plan;

  static Future<void> show(BuildContext context, TripPlan plan) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: context.brand.scaffold,
        builder: (_) => ShareTripSheet(plan: plan),
      );

  @override
  State<ShareTripSheet> createState() => _ShareTripSheetState();
}

class _ShareTripSheetState extends State<ShareTripSheet> {
  bool _busy = false;
  late final String _code = TripShare.encode(widget.plan);

  /// The same trip as a link: opens the app, or a page with the stores. The
  /// QR holds it too, so any phone's camera can open it.
  late final String _link = TripShare.linkFor(_code);

  bool get _fitsQr => _link.length <= TripShare.maxQrLength;

  String get _dates {
    final p = widget.plan;
    final f = DateFormat('d MMM');
    return p.dayCount == 1
        ? f.format(p.startDate)
        : '${f.format(p.startDate)} – ${f.format(p.endDate)}';
  }

  static String _slug(String s) {
    final t = s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return t.isEmpty ? 'trip' : t;
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _sharePdf() async {
    if (_busy) return;
    unawaited(AnalyticsService.share('trip', widget.plan.id, 'pdf'));
    setState(() => _busy = true);
    try {
      final bytes = await TripPdf.build(widget.plan);
      final file = File(
        '${Directory.systemTemp.path}/luxsav-${_slug(widget.plan.title)}.pdf',
      );
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/pdf')],
          subject: widget.plan.title,
          text: '${widget.plan.title} · $_dates',
        ),
      );
    } catch (_) {
      if (mounted) _say(Loc.alized.share_failed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareText() async {
    unawaited(AnalyticsService.share('trip', widget.plan.id, 'text'));
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: PlanExport.text(widget.plan),
          subject: widget.plan.title,
        ),
      );
    } catch (_) {
      if (mounted) _say(Loc.alized.share_failed);
    }
  }

  Future<void> _shareLink() async {
    unawaited(AnalyticsService.share('trip', widget.plan.id, 'link'));
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: '${widget.plan.title} · $_dates\n$_link',
          subject: widget.plan.title,
        ),
      );
    } catch (_) {
      if (mounted) _say(Loc.alized.share_failed);
    }
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _link));
    if (mounted) _say(Loc.alized.share_code_copied);
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            Loc.alized.share_trip_title,
            style: styles.heading(fontSize: 28),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.plan.title} · $_dates',
            style: styles.description().copyWith(fontSize: 14),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: b.surface,
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: b.hairlineBorder,
            ),
            child: Column(
              children: [
                if (_fitsQr)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Semantics(
                      label: Loc.alized.share_qr_label,
                      child: QrImageView(
                        data: _link,
                        size: 240,
                        padding: EdgeInsets.zero,
                        backgroundColor: Colors.white,
                        errorCorrectionLevel: QrErrorCorrectLevel.L,
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      Loc.alized.share_too_long,
                      textAlign: TextAlign.center,
                      style: styles.description().copyWith(fontSize: 14),
                    ),
                  ),
                if (_fitsQr) ...[
                  const SizedBox(height: 14),
                  Text(
                    Loc.alized.share_scan_hint,
                    textAlign: TextAlign.center,
                    style: styles.description().copyWith(
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          CommonButton(
            buttonText: Loc.alized.share_send_link,
            onTap: _shareLink,
          ),
          const SizedBox(height: 10),
          CommonButton(
            isOutlined: true,
            buttonText: Loc.alized.share_pdf,
            isClickable: !_busy,
            buttonTextWidget: _busy
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: b.onPrimary,
                    ),
                  )
                : null,
            onTap: _sharePdf,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: CommonButton(
                  isOutlined: true,
                  buttonText: Loc.alized.share_as_text,
                  onTap: _shareText,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CommonButton(
                  isOutlined: true,
                  buttonText: Loc.alized.share_copy_link,
                  onTap: _copyCode,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            Loc.alized.share_privacy,
            style: styles.description().copyWith(fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}
