import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/services/trip_share.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Bring a trip into the app: scan a friend's QR code, or paste their trip code.
/// The trip arrives as the traveller's own draft, in Saved.
class TripImportScreen extends StatefulWidget {
  const TripImportScreen({super.key, this.initialCode});

  /// A trip that arrived by link: shown at once, no scanning needed.
  final String? initialCode;

  /// Off in tests, which have no camera.
  @visibleForTesting
  static bool cameraEnabled = true;

  static void open() => Get.to(() => const TripImportScreen());

  /// Opens with a shared trip's link or code already in.
  static void openCode(String code) =>
      Get.to(() => TripImportScreen(initialCode: code));

  @override
  State<TripImportScreen> createState() => _TripImportScreenState();
}

class _TripImportScreenState extends State<TripImportScreen> {
  final _text = TextEditingController();
  MobileScannerController? _camera;
  String? _error;
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    final code = widget.initialCode;
    if (code != null) {
      _text.text = code;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_import(code)) {
          setState(() => _error = Loc.alized.import_not_luxsav);
        }
      });
    }
    if (TripImportScreen.cameraEnabled && code == null) {
      _camera = MobileScannerController(
        formats: const [BarcodeFormat.qrCode],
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
    if (_handled) return;
    for (final code in capture.barcodes) {
      final raw = code.rawValue;
      if (raw == null) continue;
      if (_import(raw)) return;
    }
    // A QR that isn't a LuxSav trip: say so, once, and keep looking.
    if (_error == null && capture.barcodes.isNotEmpty) {
      setState(() => _error = Loc.alized.import_not_luxsav);
    }
  }

  /// Returns whether [raw] was a trip and has been taken in.
  bool _import(String raw) {
    final plan = TripShare.decode(raw);
    if (plan == null) return false;
    _handled = true;
    _camera?.stop();
    _confirm(plan);
    return true;
  }

  Future<void> _confirm(TripPlan plan) async {
    final add = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.brand.scaffold,
      builder: (ctx) => _Preview(plan: plan),
    );
    if (add == true) {
      await Get.find<PlansController>().save(plan);
      if (!mounted) return;
      Get.back();
      PlanEditorScreen.open(plan);
    } else if (mounted) {
      _handled = false;
      _camera?.start();
    }
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      setState(() {
        _text.text = data!.text!;
        _error = null;
      });
    }
  }

  void _importText() {
    if (!_import(_text.text)) {
      setState(() => _error = Loc.alized.import_not_luxsav);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return LuxPage(
      title: Loc.alized.saved_import_trip,
      subtitle: Loc.alized.import_intro,
      children: [
        if (_camera != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            child: SizedBox(
              height: 300,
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
                            Loc.alized.import_camera_off,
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
                        width: 210,
                        height: 210,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: LuxColors.gold, width: 2.5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 22),
        Text(
          Loc.alized.import_paste_title,
          style: styles.heading(fontSize: 22),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: b.surface,
            borderRadius: BorderRadius.circular(LuxRadius.card - 4),
            border: b.hairlineBorder,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('tripCodeField'),
                  controller: _text,
                  maxLines: 2,
                  minLines: 1,
                  onChanged: (_) => setState(() => _error = null),
                  style: styles.regular().copyWith(fontSize: 14),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: Loc.alized.import_paste_hint,
                    hintStyle: styles.description().copyWith(fontSize: 14),
                  ),
                ),
              ),
              IconButton(
                tooltip: Loc.alized.import_paste,
                icon: const Icon(Icons.content_paste),
                onPressed: _paste,
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: styles.regular().copyWith(fontSize: 13, color: b.error),
          ),
        ],
        const SizedBox(height: 12),
        CommonButton(
          buttonText: Loc.alized.import_button,
          isClickable: _text.text.trim().isNotEmpty,
          onTap: _importText,
        ),
      ],
    );
  }
}

/// What is about to be added: the trip in a few lines.
class _Preview extends StatelessWidget {
  const _Preview({required this.plan});

  final TripPlan plan;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    final f = DateFormat('d MMM yyyy');
    final dates = plan.dayCount == 1
        ? f.format(plan.startDate)
        : '${f.format(plan.startDate)} – ${f.format(plan.endDate)}';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            Loc.alized.import_found.toUpperCase(),
            style: styles.description().copyWith(
              fontSize: 11.5,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w600,
              color: b.accentText,
            ),
          ),
          const SizedBox(height: 6),
          Text(plan.title, style: styles.heading(fontSize: 28)),
          const SizedBox(height: 4),
          Text(
            '${plan.destination.name} · $dates',
            style: styles.description().copyWith(fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            '${Loc.alized.n_days(plan.dayCount)} · ${Loc.alized.n_services(plan.itemCount)} · ${Loc.alized.n_going(plan.party.size)}',
            style: styles.description().copyWith(fontSize: 14),
          ),
          const SizedBox(height: 18),
          CommonButton(
            buttonText: Loc.alized.import_add,
            onTap: () => Navigator.pop(context, true),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
          ),
        ],
      ),
    );
  }
}
