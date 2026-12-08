import 'dart:io';

import 'package:flutter/services.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/voucher.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

/// One ticket as a PDF: what it is, when, who for, the code to scan and the
/// reference, in LuxSav green and gold on white. Made to forward to whoever
/// is going, or to print.
class VoucherPdf {
  VoucherPdf._();

  static const _green = PdfColor.fromInt(0xFF1F4D3A);
  static const _gold = PdfColor.fromInt(0xFFD6B87A);
  static const _goldDark = PdfColor.fromInt(0xFF7A5C28);
  static const _ink = PdfColor.fromInt(0xFF1C1C1C);
  static const _muted = PdfColor.fromInt(0xFF6B6A64);
  static const _line = PdfColor.fromInt(0xFFD9D9D9);

  static Future<pw.Font> _font(String file) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/$file'));

  static Future<Uint8List> build(Voucher v) async {
    final regular = await _font('Inter-400.ttf');
    final semi = await _font('Inter-600.ttf');
    final serif = await _font('CormorantGaramond-600.ttf');
    pw.MemoryImage? logo;
    try {
      final data = await rootBundle.load('assets/images/luxsav_logo_gold.png');
      logo = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {}

    pw.TextStyle t(double size, {pw.Font? font, PdfColor color = _ink}) =>
        pw.TextStyle(font: font ?? regular, fontSize: size, color: color);

    final l = Loc.alized;
    final d = v.details;
    final facts = <String>[
      if (v.pickup != null) l.wallet_pickup(v.pickup!),
      if (d?.meetAt != null) l.wallet_meet_at(d!.meetAt!),
      for (final p in d?.team ?? const [])
        p.kind == 'vehicle'
            ? l.wallet_vehicle(p.name)
            : p.kind == 'driver'
            ? l.wallet_driver(p.name)
            : l.wallet_guide(p.name),
      if (d?.passName != null)
        d!.passUntil == null
            ? d.passName!
            : l.wallet_pass_until(d.passName!, PlanTexts.date(d.passUntil!)),
      if (d?.room != null) l.wallet_room(d!.room!),
      if (d?.parking != null) l.wallet_parking(d!.parking!),
    ];

    final doc = pw.Document(title: v.service.name, author: 'LuxSav');
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.fromLTRB(20, 18, 20, 20),
              decoration: pw.BoxDecoration(
                color: _green,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (logo != null) pw.Image(logo, height: 20),
                  pw.SizedBox(height: 16),
                  pw.Text(
                    ServiceLabels.kind(v.service).toUpperCase(),
                    style: t(7.5, font: semi, color: _gold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    v.service.name,
                    style: t(24, font: serif, color: PdfColors.white),
                  ),
                  if (v.when.isNotEmpty) ...[
                    pw.SizedBox(height: 6),
                    pw.Text(v.when, style: t(10.5, color: PdfColors.white)),
                  ],
                  pw.SizedBox(height: 2),
                  pw.Text(
                    v.who,
                    style: t(10, color: PdfColor.fromInt(0xCCFFFFFF)),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 22),
            pw.Center(
              child: pw.Container(
                width: 170,
                height: 170,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: _line, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: v.qrData,
                  drawText: false,
                  color: _ink,
                ),
              ),
            ),
            pw.SizedBox(height: 12),
            pw.Center(
              child: pw.Text(
                l.booking_reference.toUpperCase(),
                style: t(7.5, font: semi, color: _goldDark),
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Center(
              child: pw.Text(v.shown, style: t(15, font: semi)),
            ),
            if (facts.isNotEmpty) ...[
              pw.SizedBox(height: 18),
              pw.Divider(color: _line, thickness: 0.6),
              pw.SizedBox(height: 8),
              for (final f in facts)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 5),
                  child: pw.Text(f, style: t(10)),
                ),
            ],
            pw.Spacer(),
            pw.Text(l.wallet_pdf_note, style: t(8.5, color: _muted)),
            if (v.link != null) ...[
              pw.SizedBox(height: 2),
              pw.UrlLink(
                destination: v.link!,
                child: pw.Text(v.link!, style: t(8.5, color: _green)),
              ),
            ],
          ],
        ),
      ),
    );
    return doc.save();
  }

  /// Makes the PDF and opens the phone's share sheet with it.
  static Future<void> share(Voucher v) async {
    final bytes = await build(v);
    final slug = v.shown.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '');
    final file = File(
      '${Directory.systemTemp.path}/luxsav-ticket-${slug.isEmpty ? 'pass' : slug}.pdf',
    );
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: v.service.name,
        text: '${v.service.name} · ${v.when}'.trim(),
      ),
    );
  }
}
