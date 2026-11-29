import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/plan_cards.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/services/trip_share.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';

/// A trip as a designed PDF: LuxSav's cover with a QR code that imports the trip
/// into the LuxSav app, each day in order with times, the stay and the way of
/// getting about, the cost, and the partners' logos at the foot.
///
/// The fonts and images are the ones bundled with the app, so it builds with no
/// signal.
class TripPdf {
  TripPdf._();

  static const _green = PdfColor.fromInt(0xFF1F4D3A);
  static const _gold = PdfColor.fromInt(0xFFD6B87A);
  static const _goldDark = PdfColor.fromInt(0xFF7A5C28);
  static const _ivory = PdfColor.fromInt(0xFFF6F5F1);
  static const _cream = PdfColor.fromInt(0xFFEAE7E0);
  static const _ink = PdfColor.fromInt(0xFF1C1C1C);
  static const _muted = PdfColor.fromInt(0xFF6B6A64);
  static const _line = PdfColor.fromInt(0xFFD9D9D9);

  static Future<pw.Font> _font(String file) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/$file'));

  static Future<pw.MemoryImage?> _image(String? asset) async {
    if (asset == null) return null;
    try {
      final data = await rootBundle.load(asset);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  /// The PDF for [plan], as bytes ready to save or share.
  static Future<Uint8List> build(TripPlan plan) async {
    final regular = await _font('Inter-400.ttf');
    final medium = await _font('Inter-500.ttf');
    final semi = await _font('Inter-600.ttf');
    final bold = await _font('Inter-700.ttf');
    final serifBold = await _font('CormorantGaramond-600.ttf');

    final logo = await _image('assets/images/luxsav_logo_gold.png');
    final tsoka = await _image('assets/images/brand/tsoka_logo.png');
    final peachpy = await _image('assets/images/brand/peachpy_logo.png');
    final photo = await _image(plan.destination.image);

    final quote = PricingService.current.quote(plan);
    final code = TripShare.encode(plan);
    final canScan = code.length <= TripShare.maxQrLength;

    pw.TextStyle t(
      double size, {
      pw.Font? font,
      PdfColor color = _ink,
      double? height,
      double spacing = 0,
    }) => pw.TextStyle(
      font: font ?? regular,
      fontSize: size,
      color: color,
      lineSpacing: height == null ? 0 : (height - 1) * size,
      letterSpacing: spacing,
    );

    pw.Widget eyebrow(String text, {PdfColor color = _goldDark}) => pw.Text(
      text.toUpperCase(),
      style: t(7.5, font: semi, color: color, spacing: 1.4),
    );

    pw.Widget qr(double size, {PdfColor bg = PdfColors.white}) => pw.Container(
      width: size,
      height: size,
      padding: const pw.EdgeInsets.all(5),
      decoration: pw.BoxDecoration(
        color: bg,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.BarcodeWidget(
        barcode: pw.Barcode.qrCode(
          errorCorrectLevel: pw.BarcodeQRCorrectionLevel.low,
        ),
        data: code,
        drawText: false,
        color: _ink,
      ),
    );

    // Cover -------------------------------------------------------------------
    final dates = plan.dayCount == 1
        ? DateFormat('EEEE d MMMM yyyy').format(plan.startDate)
        : '${DateFormat('d MMM').format(plan.startDate)} – ${DateFormat('d MMM yyyy').format(plan.endDate)}';
    final meta = [
      Loc.alized.n_days(plan.dayCount),
      if (plan.nights > 0) Loc.alized.n_nights(plan.nights),
      partySummary(plan.party),
    ].join('  ·  ');

    pw.Widget cover() => pw.Container(
      decoration: pw.BoxDecoration(
        color: _green,
        borderRadius: pw.BorderRadius.circular(14),
      ),
      padding: const pw.EdgeInsets.fromLTRB(24, 22, 24, 22),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (logo != null) pw.Image(logo, height: 24),
                    pw.SizedBox(height: 22),
                    eyebrow(Loc.alized.pdf_trip_plan, color: _gold),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      plan.title,
                      style: t(
                        30,
                        font: serifBold,
                        color: PdfColors.white,
                        height: 1.05,
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      '${plan.destination.name}, ${plan.destination.country}',
                      style: t(11, font: medium, color: _gold),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      dates,
                      style: t(10.5, color: PdfColor.fromInt(0xE6FFFFFF)),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      meta,
                      style: t(10, color: PdfColor.fromInt(0xB3FFFFFF)),
                    ),
                  ],
                ),
              ),
              if (canScan) ...[
                pw.SizedBox(width: 18),
                pw.Column(
                  children: [
                    qr(96),
                    pw.SizedBox(height: 5),
                    pw.SizedBox(
                      width: 96,
                      child: pw.Text(
                        Loc.alized.pdf_scan_to_import,
                        textAlign: pw.TextAlign.center,
                        style: t(
                          7,
                          color: PdfColor.fromInt(0xCCFFFFFF),
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );

    pw.Widget stat(String label, String value, {String? sub}) => pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.fromLTRB(14, 11, 14, 11),
        decoration: pw.BoxDecoration(
          color: _ivory,
          borderRadius: pw.BorderRadius.circular(10),
          border: pw.Border.all(color: _line, width: 0.6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            eyebrow(label),
            pw.SizedBox(height: 4),
            pw.Text(value, style: t(17, font: serifBold)),
            if (sub != null) ...[
              pw.SizedBox(height: 1),
              pw.Text(sub, style: t(8, color: _muted)),
            ],
          ],
        ),
      ),
    );

    pw.Widget summary() => pw.Row(
      children: [
        stat(
          Loc.alized.dates_label,
          DateFormat('d MMM').format(plan.startDate),
          sub: plan.dayCount > 1
              ? '→ ${DateFormat('d MMM').format(plan.endDate)}'
              : null,
        ),
        pw.SizedBox(width: 8),
        stat(
          Loc.alized.pdf_travellers,
          '${plan.party.size}',
          sub: plan.party.travellers
              .map((x) => plan.party.label(x.id))
              .join(', '),
        ),
        pw.SizedBox(width: 8),
        stat(
          Loc.alized.total_label,
          ServiceLabels.money(quote.total),
          sub:
              '${ServiceLabels.money(quote.perPerson)} ${Loc.alized.unit_per_person}',
        ),
      ],
    );

    // Days --------------------------------------------------------------------
    pw.Widget dayHeader(int d) {
      final day = plan.days[d];
      return pw.Container(
        margin: const pw.EdgeInsets.only(top: 16, bottom: 8),
        padding: const pw.EdgeInsets.only(bottom: 6),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.7)),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 3,
              ),
              decoration: pw.BoxDecoration(
                color: _green,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Text(
                PlanTexts.day(d).toUpperCase(),
                style: t(7.5, font: semi, color: PdfColors.white, spacing: 1.2),
              ),
            ),
            pw.SizedBox(width: 10),
            pw.Text(
              DateFormat('EEEE d MMMM').format(plan.dateOf(d)),
              style: t(16, font: serifBold),
            ),
            if (day.note.isNotEmpty) ...[
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Text(
                  day.note,
                  maxLines: 1,
                  style: t(8.5, color: _muted),
                ),
              ),
            ],
          ],
        ),
      );
    }

    pw.Widget itemRow(PlanItem item, {required bool last}) {
      final s = item.service;
      final price = PricingService.current.itemPrice(item, plan.party);
      final details = [
        PlanTexts.slot(item.slot),
        if (ServiceLabels.duration(s).isNotEmpty) ServiceLabels.duration(s),
        if (!item.isEveryone(plan.party)) PlanTexts.going(plan, item),
        if (item.vehicle != null) item.vehicle!.name,
      ].join('  ·  ');
      return pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 40,
            child: pw.Text(
              PlanTexts.time(item.start),
              style: t(10.5, font: semi, color: _goldDark),
            ),
          ),
          pw.Column(
            children: [
              pw.Container(
                width: 7,
                height: 7,
                margin: const pw.EdgeInsets.only(top: 2.5),
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  color: _green,
                ),
              ),
              if (!last) pw.Container(width: 0.8, height: 30, color: _line),
            ],
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Padding(
              padding: pw.EdgeInsets.only(bottom: last ? 0 : 9),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(s.name, style: t(11, font: semi)),
                  pw.SizedBox(height: 1.5),
                  pw.Text(details, style: t(8.5, color: _muted)),
                  if (item.note.isNotEmpty)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 2),
                      child: pw.Text(item.note, style: t(8.5, color: _ink)),
                    ),
                ],
              ),
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Text(ServiceLabels.money(price), style: t(9.5, font: medium)),
        ],
      );
    }

    List<pw.Widget> days() => [
      for (var d = 0; d < plan.days.length; d++) ...[
        dayHeader(d),
        if (plan.days[d].items.isEmpty)
          pw.Text(Loc.alized.pdf_nothing_planned, style: t(9, color: _muted))
        else
          for (final (i, item) in plan.days[d].sorted.indexed)
            itemRow(item, last: i == plan.days[d].items.length - 1),
      ],
    ];

    // Stay and transport -------------------------------------------------------
    pw.Widget infoCard(
      String label,
      String title,
      String detail,
      String price,
    ) => pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _ivory,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _line, width: 0.6),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                eyebrow(label),
                pw.SizedBox(height: 3),
                pw.Text(title, style: t(14, font: serifBold)),
                pw.SizedBox(height: 1),
                pw.Text(detail, style: t(8.5, color: _muted)),
              ],
            ),
          ),
          pw.Text(price, style: t(11, font: semi)),
        ],
      ),
    );

    List<pw.Widget> logistics() => [
      if (plan.stays.isNotEmpty || plan.transports.isNotEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
          child: pw.Text(
            Loc.alized.pdf_stay_and_travel,
            style: t(16, font: serifBold),
          ),
        ),
      for (final s in plan.stays)
        infoCard(
          ServiceLabels.category(ServiceCategory.stay),
          s.service.name,
          [
            Loc.alized.n_nights(s.nights),
            Loc.alized.n_rooms(s.rooms),
            if (s.room != null) s.room!.name,
          ].join('  ·  '),
          ServiceLabels.money(s.nightly * s.rooms * s.nights),
        ),
      for (final x in plan.transports)
        infoCard(
          ServiceLabels.category(ServiceCategory.transport),
          PlanTransportSection.modeLabel(x.mode),
          [
            x.perTrip
                ? Loc.alized.n_transfers(x.trips)
                : Loc.alized.n_days(x.days),
            if (x.vehicle != null) x.vehicle!.name,
          ].join('  ·  '),
          ServiceLabels.money(x.cost),
        ),
    ];

    // Cost -----------------------------------------------------------------------
    pw.Widget costRow(String label, double amount, {bool strong = false}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3.5),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  label,
                  style: t(strong ? 11 : 9.5, font: strong ? semi : regular),
                ),
              ),
              pw.Text(
                ServiceLabels.money(amount),
                style: t(strong ? 13 : 9.5, font: strong ? serifBold : medium),
              ),
            ],
          ),
        );

    pw.Widget cost() => pw.Container(
      margin: const pw.EdgeInsets.only(top: 18),
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: _cream,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(Loc.alized.pdf_cost, style: t(16, font: serifBold)),
          pw.SizedBox(height: 6),
          if (quote.byKind(QuoteKind.activity) > 0)
            costRow(
              ServiceLabels.category(ServiceCategory.activity),
              quote.byKind(QuoteKind.activity),
            ),
          if (quote.byKind(QuoteKind.stay) > 0)
            costRow(
              ServiceLabels.category(ServiceCategory.stay),
              quote.byKind(QuoteKind.stay),
            ),
          if (quote.byKind(QuoteKind.transport) > 0)
            costRow(
              ServiceLabels.category(ServiceCategory.transport),
              quote.byKind(QuoteKind.transport),
            ),
          pw.Divider(color: _line, thickness: 0.7),
          costRow(Loc.alized.total_label, quote.total, strong: true),
          pw.Text(
            '${ServiceLabels.money(quote.perPerson)} ${Loc.alized.unit_per_person}',
            style: t(8.5, color: _muted),
          ),
        ],
      ),
    );

    // Import panel, and the partners ----------------------------------------------
    pw.Widget importPanel() => pw.Container(
      margin: const pw.EdgeInsets.only(top: 18),
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _green,
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (canScan) ...[qr(104), pw.SizedBox(width: 16)],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                eyebrow(Loc.alized.pdf_import_eyebrow, color: _gold),
                pw.SizedBox(height: 4),
                pw.Text(
                  Loc.alized.pdf_import_title,
                  style: t(
                    17,
                    font: serifBold,
                    color: PdfColors.white,
                    height: 1.1,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  Loc.alized.pdf_import_steps,
                  style: t(
                    8.8,
                    color: PdfColor.fromInt(0xE6FFFFFF),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    pw.Widget partners() => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 18),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(Loc.alized.pdf_made_for, style: t(8, color: _muted)),
          pw.SizedBox(width: 8),
          if (tsoka != null) pw.Image(tsoka, height: 24),
          pw.SizedBox(width: 8),
          pw.Text(Loc.alized.pdf_by, style: t(8, color: _muted)),
          pw.SizedBox(width: 8),
          if (peachpy != null) pw.Image(peachpy, height: 13),
        ],
      ),
    );

    pw.Widget footer(pw.Context ctx) => pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _line, width: 0.6)),
      ),
      child: pw.Row(
        children: [
          pw.Text(
            'LuxSav',
            style: t(8, font: semi, color: _green),
          ),
          pw.Text('  ·  ${plan.title}', style: t(8, color: _muted)),
          pw.Spacer(),
          pw.Text(
            '${ctx.pageNumber} / ${ctx.pagesCount}',
            style: t(8, color: _muted),
          ),
        ],
      ),
    );

    final doc = pw.Document(
      title: plan.title,
      author: 'LuxSav',
      creator: 'LuxSav Companion',
      subject: '${plan.destination.name} · $dates',
    );
    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(36, 34, 36, 30),
          theme: pw.ThemeData.withFont(base: regular, bold: bold),
        ),
        footer: footer,
        build: (_) => [
          cover(),
          if (photo != null)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 10),
              child: pw.ClipRRect(
                horizontalRadius: 10,
                verticalRadius: 10,
                child: pw.Image(
                  photo,
                  height: 96,
                  // The page's width inside its margins.
                  width: PdfPageFormat.a4.width - 72,
                  fit: pw.BoxFit.cover,
                ),
              ),
            ),
          pw.SizedBox(height: 10),
          summary(),
          ...days(),
          // One block, so the heading never sits alone at the foot of a page.
          if (plan.stays.isNotEmpty || plan.transports.isNotEmpty)
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: logistics(),
            ),
          cost(),
          importPanel(),
          partners(),
        ],
      ),
    );
    return doc.save();
  }
}
