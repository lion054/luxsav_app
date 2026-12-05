import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/live_wallet_controller.dart';
import 'package:luxsav_companion/logic/controllers/scanned_passes_controller.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:mobile_scanner/mobile_scanner.dart' hide Barcode;

/// Adds a ticket to the wallet by scanning its barcode or QR (a boarding pass,
/// a park entry, a train seat), or typing its code. A LuxSav booking's own
/// code brings that booking's ticket in; anything else is kept as it was
/// read, so the wallet shows the same code for the gate to scan.
class ScanPassScreen extends StatefulWidget {
  const ScanPassScreen({super.key});

  /// Off in tests and screenshot builds, which have no camera.
  static bool cameraEnabled = true;

  static Future<void> open() =>
      Get.to(() => const ScanPassScreen()) ?? Future.value();

  @override
  State<ScanPassScreen> createState() => _ScanPassScreenState();
}

class _ScanPassScreenState extends State<ScanPassScreen> {
  final _text = TextEditingController();
  MobileScannerController? _camera;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    ScannedPassesController.find().load();
    if (ScanPassScreen.cameraEnabled) {
      _camera = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    _camera?.dispose();
    _text.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy) return;
    for (final code in capture.barcodes) {
      final raw = code.rawValue;
      if (raw == null || raw.isEmpty) continue;
      _take(
        raw,
        code.format == BarcodeFormat.unknown ? 'qrCode' : code.format.name,
      );
      return;
    }
  }

  Future<void> _take(String value, String format) async {
    // The firm click of a ticket read, the way a wallet confirms a scan.
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    await _camera?.stop();
    final passes = ScannedPassesController.find();

    // One of their LuxSav tickets: it is already here, or it is fetched.
    if (TsokaTripService.isLive) {
      final wallet = LiveWalletController.find();
      if (wallet.byCode(value) != null) {
        return _done(Loc.alized.wallet_scan_already);
      }
      final token = Get.isRegistered<AccountController>()
          ? Get.find<AccountController>().token
          : null;
      // A LuxSav ticket's link holds the booking's short reference.
      final code = LiveWalletController.ticketRefOf(value) ?? value.trim();
      if (token != null && RegExp(r'^[A-Za-z0-9-]{4,40}$').hasMatch(code)) {
        try {
          final b = await CustomerApi.booking(token, code);
          if (b.voucher != null) {
            await wallet.adopt(b);
            return _done(Loc.alized.wallet_scan_booking_added);
          }
        } on CustomerApiException {
          // Not one of their bookings: kept as a pass below.
        }
      }
    }

    final known = passes.byValue(value);
    if (known != null) {
      if (!mounted) return;
      Get.off(() => PassScreen(pass: known));
      return;
    }

    if (!mounted) return;
    final title = await askPassTitle(context);
    if (!mounted) return;
    if (title == null) {
      setState(() => _busy = false);
      await _camera?.start();
      return;
    }
    final pass = await passes.add(title: title, value: value, format: format);
    if (!mounted) return;
    Get.off(() => PassScreen(pass: pass));
  }

  void _done(String message) {
    if (!mounted) return;
    Get.back();
    Get.rawSnackbar(message: message, duration: const Duration(seconds: 3));
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return LuxPage(
      title: Loc.alized.wallet_scan,
      subtitle: Loc.alized.wallet_scan_intro,
      children: [
        if (_camera != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            child: SizedBox(
              height: 320,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _camera,
                    onDetect: _onDetect,
                    errorBuilder: (context, error) => ColoredBox(
                      color: b.fill,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            Loc.alized.wallet_scan_camera_off,
                            textAlign: TextAlign.center,
                            style: styles.description().copyWith(fontSize: 14),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 250,
                        height: 170,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: LuxColors.gold, width: 2.5),
                        ),
                      ),
                    ),
                  ),
                  if (_busy)
                    const ColoredBox(
                      color: Color(0x66000000),
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 22),
        Text(Loc.alized.wallet_scan_type, style: styles.heading(fontSize: 22)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: b.surface,
            borderRadius: BorderRadius.circular(LuxRadius.card - 4),
            border: b.hairlineBorder,
          ),
          child: TextField(
            key: const ValueKey('passCodeField'),
            controller: _text,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            style: styles.regular().copyWith(fontSize: 15),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: Loc.alized.wallet_scan_code_hint,
              hintStyle: styles.description().copyWith(fontSize: 14),
            ),
          ),
        ),
        const SizedBox(height: 12),
        CommonButton(
          buttonText: Loc.alized.wallet_scan_add,
          isClickable: _text.text.trim().isNotEmpty && !_busy,
          onTap: () => _take(_text.text.trim(), 'qrCode'),
        ),
      ],
    );
  }
}

/// Asks what a scanned ticket is for ("Flight to Victoria Falls").
Future<String?> askPassTitle(BuildContext context, {String initial = ''}) {
  final field = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(Loc.alized.wallet_pass_name),
      content: TextField(
        controller: field,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: Loc.alized.wallet_pass_name_hint),
        onSubmitted: (v) => Navigator.pop(
          ctx,
          v.trim().isEmpty ? Loc.alized.wallet_pass_default : v.trim(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(Loc.alized.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(
            ctx,
            field.text.trim().isEmpty
                ? Loc.alized.wallet_pass_default
                : field.text.trim(),
          ),
          child: Text(Loc.alized.save),
        ),
      ],
    ),
  );
}

/// The barcode a scanned pass was read as. Unknown names show as a QR.
Barcode barcodeOf(String format) => switch (format) {
  'aztec' => Barcode.aztec(),
  'dataMatrix' => Barcode.dataMatrix(),
  'pdf417' => Barcode.pdf417(),
  'code128' => Barcode.code128(),
  'code39' => Barcode.code39(),
  'code93' => Barcode.code93(),
  'codabar' => Barcode.codabar(),
  'ean13' => Barcode.ean13(),
  'ean8' => Barcode.ean8(),
  'itf' => Barcode.itf(),
  'upcA' => Barcode.upcA(),
  'upcE' => Barcode.upcE(),
  _ => Barcode.qrCode(),
};

/// Whether [format] is a square code (QR, Aztec, Data Matrix) or a long one.
bool isSquareCode(String format) => !{
  'pdf417',
  'code128',
  'code39',
  'code93',
  'codabar',
  'ean13',
  'ean8',
  'itf',
  'upcA',
  'upcE',
}.contains(format);

/// A scanned pass, full screen, to hold up to a gate: its code large on
/// white, the value under it, and ways to rename or remove it.
class PassScreen extends StatelessWidget {
  const PassScreen({super.key, required this.pass});

  final ScannedPass pass;

  @override
  Widget build(BuildContext context) {
    final styles = TextStyles(context);
    final b = context.brand;
    final square = isSquareCode(pass.format);
    return GetBuilder<ScannedPassesController>(
      init: ScannedPassesController.find(),
      builder: (c) {
        final p = c.passes.firstWhereOrNull((x) => x.id == pass.id) ?? pass;
        return LuxPage(
          title: p.title,
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz),
              onSelected: (v) async {
                if (v == 'rename') {
                  final t = await askPassTitle(context, initial: p.title);
                  if (t != null) await c.rename(p.id, t);
                } else if (v == 'remove') {
                  await c.remove(p.id);
                  Get.back();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'rename',
                  child: Text(Loc.alized.wallet_pass_rename),
                ),
                PopupMenuItem(
                  value: 'remove',
                  child: Text(Loc.alized.wallet_pass_delete),
                ),
              ],
            ),
          ],
          children: [
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: b.hairlineBorder,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Center(
                    child: BarcodeWidget(
                      barcode: barcodeOf(p.format),
                      data: p.value,
                      width: square ? 240 : double.infinity,
                      height: square ? 240 : 120,
                      drawText: false,
                      color: Colors.black,
                      backgroundColor: Colors.white,
                      errorBuilder: (context, error) => Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          Loc.alized.wallet_pass_unreadable,
                          textAlign: TextAlign.center,
                          style: styles.description(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SelectableText(
                    p.value,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    style: styles.regular().copyWith(
                      fontSize: 15,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  Icons.brightness_high_outlined,
                  size: 18,
                  color: b.accentText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    Loc.alized.wallet_pass_show,
                    style: styles.description().copyWith(fontSize: 13.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              Loc.alized.wallet_pass_added(
                DateFormat('d MMM yyyy').format(p.added),
              ),
              style: styles.description().copyWith(fontSize: 12.5),
            ),
          ],
        );
      },
    );
  }
}

/// A scanned pass as a row in the wallet.
class PassTile extends StatelessWidget {
  const PassTile({super.key, required this.pass});

  final ScannedPass pass;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return Material(
      color: b.surface,
      borderRadius: BorderRadius.circular(LuxRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.card),
        onTap: () => Get.to(() => PassScreen(pass: pass)),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            border: b.hairlineBorder,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: LuxColors.green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isSquareCode(pass.format)
                      ? Icons.qr_code_2
                      : Icons.view_week_outlined,
                  color: LuxColors.gold,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pass.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.regular().copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pass.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.description().copyWith(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: b.accentText),
            ],
          ),
        ),
      ),
    );
  }
}
