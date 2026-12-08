import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/live_wallet_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/scanned_passes_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/wallet_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/models/voucher.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/modules/wallet/scan_pass_screen.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/services/voucher_pdf.dart';
import 'package:luxsav_companion/services/wallet_pass_service.dart';
import 'package:luxsav_companion/widgets/pill_button.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

export 'package:luxsav_companion/models/voucher.dart';

/// Vouchers and tickets for booked trips, saved on the phone so they work with
/// no signal. Each is a ticket with a photo, a scannable code, and buttons to
/// keep it in Google Wallet or Apple Wallet.
class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  String? _tripId;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<WalletController>()) Get.put(WalletController());
    ScannedPassesController.find().load();
    if (TsokaTripService.isLive) {
      final live = LiveWalletController.find();
      live.load();
      final token = Get.isRegistered<AccountController>()
          ? Get.find<AccountController>().token
          : null;
      if (token != null) live.fetch(token);
    }
  }

  /// "Add a ticket": scan any barcode into the wallet.
  List<Widget> get _actions => [
    IconButton(
      tooltip: Loc.alized.wallet_scan,
      icon: const Icon(Icons.qr_code_scanner),
      onPressed: ScanPassScreen.open,
    ),
  ];

  /// The tickets they scanned in themselves, after LuxSav's.
  List<Widget> _passes(BuildContext context) {
    final passes = ScannedPassesController.find().passes;
    if (passes.isEmpty) return const [];
    return [
      const SizedBox(height: 26),
      Text(
        Loc.alized.wallet_passes.toUpperCase(),
        style: TextStyles(context).description().copyWith(
          fontSize: 11.5,
          letterSpacing: 1.6,
          fontWeight: FontWeight.w600,
          color: context.brand.accentText,
        ),
      ),
      const SizedBox(height: 10),
      for (final p in passes) ...[
        PassTile(pass: p),
        const SizedBox(height: 10),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) => GetBuilder<ScannedPassesController>(
    init: ScannedPassesController.find(),
    builder: (_) => _build(context),
  );

  Widget _build(BuildContext context) {
    // Live: the traveller's paid Tanova bookings, each with its own code.
    if (TsokaTripService.isLive) {
      return GetBuilder<LiveWalletController>(
        builder: (w) {
          final vouchers = w.vouchers;
          return vouchers.isEmpty
              ? _empty(context)
              : _liveContent(context, vouchers);
        },
      );
    }
    return GetBuilder<PlansController>(
      builder: (store) {
        final booked = [
          for (final p in store.plans)
            if (p.status == PlanStatus.booked && !p.isFinished) p,
        ];
        return booked.isEmpty ? _empty(context) : _content(context, booked);
      },
    );
  }

  Widget _empty(BuildContext context) => LuxPage(
    title: Loc.alized.wallet,
    actions: _actions,
    children: [
      ..._passes(context),
      const SizedBox(height: 40),
      EmptyState(
        icon: Icons.confirmation_number_outlined,
        title: Loc.alized.no_vouchers_title,
        message: Loc.alized.no_vouchers_desc,
        action: PillButton(
          label: Loc.alized.plan_with_tanova,
          filled: true,
          dense: false,
          onTap: () {
            Get.back();
            Get.find<ShellController>().select(ShellTab.tanova);
          },
        ),
      ),
      const SizedBox(height: 14),
      Center(
        child: PillButton(
          label: Loc.alized.wallet_scan,
          icon: Icons.qr_code_scanner,
          onTap: ScanPassScreen.open,
        ),
      ),
    ],
  );

  /// Real tickets, by day: what LuxSav's team scans is each booking's code.
  Widget _liveContent(BuildContext context, List<Voucher> vouchers) {
    final days = <String, List<Voucher>>{};
    for (final v in vouchers) {
      (days[v.at == null ? '' : PlanTexts.date(v.at!)] ??= []).add(v);
    }
    return GetBuilder<WalletController>(
      builder: (wallet) => LuxPage(
        title: Loc.alized.wallet,
        actions: _actions,
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 48),
        children: [
          Row(
            children: [
              Icon(
                Icons.offline_pin_outlined,
                size: 18,
                color: context.brand.accentText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  Loc.alized.wallet_subtitle,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 13.5),
                ),
              ),
            ],
          ),
          for (final e in days.entries) ...[
            const SizedBox(height: 22),
            if (e.key.isNotEmpty)
              Text(
                e.key.toUpperCase(),
                style: TextStyles(context).description().copyWith(
                  fontSize: 11.5,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w600,
                  color: context.brand.accentText,
                ),
              ),
            const SizedBox(height: 10),
            for (final v in e.value) ...[
              _TicketCard(voucher: v, plan: null, wallet: wallet),
              const SizedBox(height: 14),
            ],
          ],
          ..._passes(context),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, List<TripPlan> booked) {
    final plan = booked.firstWhere(
      (p) => p.id == _tripId,
      orElse: () => booked.first,
    );
    final vouchers = Voucher.of(plan);
    final days = <int?, List<Voucher>>{};
    for (final v in vouchers) {
      (days[v.dayIndex] ??= []).add(v);
    }
    final order = [
      ...days.keys.whereType<int>().toList()..sort(),
      if (days.containsKey(null)) null,
    ];
    return GetBuilder<WalletController>(
      builder: (wallet) => LuxPage(
        title: Loc.alized.wallet,
        actions: _actions,
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 48),
        children: [
          Row(
            children: [
              Icon(
                Icons.offline_pin_outlined,
                size: 18,
                color: context.brand.accentText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  Loc.alized.wallet_subtitle,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 13.5),
                ),
              ),
            ],
          ),
          if (booked.length > 1) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: booked.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => _TripPill(
                  label: booked[i].title,
                  selected: booked[i].id == plan.id,
                  onTap: () => setState(() => _tripId = booked[i].id),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          _TripBanner(plan: plan, count: vouchers.length),
          const SizedBox(height: 12),
          for (final t in WalletController.targets) ...[
            _WalletButton(
              target: t,
              added: wallet.allAdded(plan, t),
              all: true,
              onTap: () => _addAll(context, wallet, plan, t),
            ),
            const SizedBox(height: 8),
          ],
          for (final d in order) ...[
            const SizedBox(height: 22),
            Text(
              (d == null
                      ? Loc.alized.wallet_stays
                      : '${PlanTexts.day(d)} · ${PlanTexts.date(plan.dateOf(d))}')
                  .toUpperCase(),
              style: TextStyles(context).description().copyWith(
                fontSize: 11.5,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w600,
                color: context.brand.accentText,
              ),
            ),
            const SizedBox(height: 10),
            for (final v in days[d]!) ...[
              _TicketCard(voucher: v, plan: plan, wallet: wallet),
              const SizedBox(height: 14),
            ],
          ],
          ..._passes(context),
        ],
      ),
    );
  }

  Future<void> _addAll(
    BuildContext context,
    WalletController wallet,
    TripPlan plan,
    WalletTarget t,
  ) async {
    if (wallet.allAdded(plan, t)) return;
    final r = await wallet.addAll(plan, t);
    if (!context.mounted) return;
    _confirm(context, r, t);
  }
}

/// Says what happened after adding to a wallet.
void _confirm(BuildContext context, WalletResult r, WalletTarget t) {
  final m = ScaffoldMessenger.of(context)..clearSnackBars();
  m.showSnackBar(
    SnackBar(
      content: Text(
        r == WalletResult.failed
            ? Loc.alized.wallet_failed
            : [
                t == WalletTarget.google
                    ? Loc.alized.wallet_added_google
                    : Loc.alized.wallet_added_apple,
                if (r == WalletResult.preview) Loc.alized.wallet_preview_note,
              ].join('. '),
      ),
    ),
  );
}

class _TripPill extends StatelessWidget {
  const _TripPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? b.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: selected ? b.primary : b.hairline),
            ),
            child: Text(
              label,
              maxLines: 1,
              style: TextStyles(context).regular().copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: selected ? b.onPrimary : b.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The trip whose tickets are showing: its photo, its dates and reference.
class _TripBanner extends StatelessWidget {
  const _TripBanner({required this.plan, required this.count});

  final TripPlan plan;
  final int count;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM');
    final image = plan.destination.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height:
            156 +
            100 *
                (MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.8) - 1),
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: LuxColors.green),
            if (image != null) AdaptiveImage(image, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.1, 1],
                  colors: [Color(0x33000000), Color(0xD9000000)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        Loc.alized.n_vouchers(count),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: LuxColors.charcoal,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    plan.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles(context)
                        .heading(fontSize: 26)
                        .copyWith(color: Colors.white, height: 1.1),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${fmt.format(plan.startDate)} – ${fmt.format(plan.endDate)} · ${plan.bookingRef ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: Color(0xE6FFFFFF),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Add to Google Wallet" / "Add to Apple Wallet". Black with the wallet's own
/// mark, as each wallet's guidelines ask.
///
/// The official badge artwork (Google's and Apple's) must replace these before
/// release: both companies require their own badge, unaltered.
class _WalletButton extends StatelessWidget {
  const _WalletButton({
    required this.target,
    required this.added,
    required this.onTap,
    this.all = false,
  });

  final WalletTarget target;
  final bool added;
  final VoidCallback onTap;

  /// For the whole trip rather than one ticket.
  final bool all;

  @override
  Widget build(BuildContext context) {
    final google = target == WalletTarget.google;
    final label = added
        ? (all
              ? (google
                    ? Loc.alized.wallet_all_added_google
                    : Loc.alized.wallet_all_added_apple)
              : (google
                    ? Loc.alized.wallet_added_google
                    : Loc.alized.wallet_added_apple))
        : (all
              ? (google
                    ? Loc.alized.wallet_add_all_google
                    : Loc.alized.wallet_add_all_apple)
              : (google
                    ? Loc.alized.wallet_add_google
                    : Loc.alized.wallet_add_apple));
    final b = context.brand;
    final fg = added ? b.primary : Colors.white;
    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: Material(
          color: added ? Colors.transparent : Colors.black,
          shape: StadiumBorder(
            side: added ? BorderSide(color: b.hairline) : BorderSide.none,
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: added ? null : onTap,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  added
                      ? Icon(Icons.check_circle, size: 20, color: fg)
                      : FaIcon(
                          google
                              ? FontAwesomeIcons.wallet
                              : FontAwesomeIcons.apple,
                          size: 18,
                          color: fg,
                        ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One ticket: a photo on top, a perforation with a notch each side, then what
/// it is, the code, and the wallet buttons.
class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.voucher,
    required this.plan,
    required this.wallet,
  });

  final Voucher voucher;

  /// The sample trip it belongs to (design builds); null for a real booking.
  final TripPlan? plan;
  final WalletController wallet;

  static const _photoHeight = 120.0;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final s = voucher.service;
    return CustomPaint(
      foregroundPainter: _TicketBorder(_photoHeight, b.hairline),
      child: ClipPath(
        clipper: _TicketClip(_photoHeight),
        child: Container(
          color: b.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: _photoHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ServicePhoto.of(s, icon: ServiceLabels.iconFor(s)),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x4D000000), Color(0x00000000)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          ServiceLabels.kind(s).toUpperCase(),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10.5,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w600,
                            color: LuxColors.charcoal,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(context).heading(fontSize: 23),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      voucher.when,
                      style: TextStyles(context).regular().copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      voucher.who,
                      style: TextStyles(
                        context,
                      ).description().copyWith(fontSize: 13),
                    ),
                    if (voucher.pickup != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.place_outlined,
                            size: 15,
                            color: b.accentText,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              Loc.alized.wallet_pickup(voucher.pickup!),
                              style: TextStyles(
                                context,
                              ).regular().copyWith(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ],
                    ..._ticketLines(context, voucher.details, b.accentText),
                    if (voucher.checkedIn) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.verified,
                            size: 16,
                            color: LuxColors.green,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            Loc.alized.wallet_checked_in,
                            style: TextStyles(context).bold().copyWith(
                              fontSize: 13,
                              color: LuxColors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          button: true,
                          label: Loc.alized.wallet_show_code,
                          child: InkWell(
                            onTap: () => showVoucherCode(context, voucher),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: b.hairline),
                              ),
                              child: QrImageView(
                                data: voucher.qrData,
                                size: 92,
                                backgroundColor: Colors.white,
                                padding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                Loc.alized.booking_reference.toUpperCase(),
                                style: TextStyles(context)
                                    .description()
                                    .copyWith(
                                      fontSize: 10.5,
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                voucher.shown,
                                style: TextStyles(
                                  context,
                                ).bold().copyWith(fontSize: 13.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: PillButton(
                            label: Loc.alized.wallet_show_code,
                            icon: Icons.qr_code_2,
                            filled: true,
                            dense: false,
                            onTap: () => showVoucherCode(context, voucher),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PillButton(
                            label: Loc.alized.wallet_share,
                            icon: Icons.ios_share,
                            dense: false,
                            onTap: () async {
                              try {
                                await VoucherPdf.share(voucher);
                              } catch (_) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context)
                                  ..clearSnackBars()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(Loc.alized.share_failed),
                                    ),
                                  );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final t
                        in plan == null && !voucher.live
                            ? const <WalletTarget>[]
                            : WalletController.targets) ...[
                      _WalletButton(
                        target: t,
                        added: wallet.isAdded(voucher.reference, t),
                        onTap: () async {
                          final r = await wallet.add(voucher, plan, t);
                          if (!context.mounted) return;
                          _confirm(context, r, t);
                        },
                      ),
                      if (t != WalletController.targets.last)
                        const SizedBox(height: 8),
                    ],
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

/// The ticket outline: a rounded card with a half-circle bitten out of each
/// side at the perforation.
Path _ticketPath(Size size, double notchY) {
  const radius = 22.0;
  const notch = 11.0;
  final card = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        const Radius.circular(radius),
      ),
    );
  final left = Path()
    ..addOval(Rect.fromCircle(center: Offset(0, notchY), radius: notch));
  final right = Path()
    ..addOval(
      Rect.fromCircle(center: Offset(size.width, notchY), radius: notch),
    );
  return Path.combine(
    PathOperation.difference,
    Path.combine(PathOperation.difference, card, left),
    right,
  );
}

class _TicketClip extends CustomClipper<Path> {
  const _TicketClip(this.notchY);

  final double notchY;

  @override
  Path getClip(Size size) => _ticketPath(size, notchY);

  @override
  bool shouldReclip(_TicketClip old) => old.notchY != notchY;
}

class _TicketBorder extends CustomPainter {
  const _TicketBorder(this.notchY, this.color);

  final double notchY;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawPath(_ticketPath(size, notchY), line);
    // The perforation: white where it crosses the photo's edge.
    final perf = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 1.5;
    const dash = 5.0;
    const gap = 5.0;
    for (var x = 20.0; x < size.width - 20; x += dash + gap) {
      canvas.drawLine(
        Offset(x, notchY - 1),
        Offset(x + dash, notchY - 1),
        perf,
      );
    }
  }

  @override
  bool shouldRepaint(_TicketBorder old) =>
      old.notchY != notchY || old.color != color;
}

/// The code at full size, for a scanner to read from the phone's screen.
Future<void> showVoucherCode(BuildContext context, Voucher v) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) {
      final side = (MediaQuery.sizeOf(ctx).width - 96).clamp(200.0, 340.0);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              v.service.name,
              textAlign: TextAlign.center,
              style: TextStyles(ctx).heading(fontSize: 24),
            ),
            const SizedBox(height: 4),
            Text(
              '${v.when} · ${v.who}',
              textAlign: TextAlign.center,
              style: TextStyles(ctx).description().copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ctx.brand.hairline),
              ),
              child: QrImageView(
                data: v.qrData,
                size: side,
                backgroundColor: Colors.white,
                padding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              v.shown,
              style: TextStyles(
                ctx,
              ).bold().copyWith(fontSize: 22, letterSpacing: 2.4),
            ),
            const SizedBox(height: 6),
            Text(
              Loc.alized.wallet_scan_hint,
              textAlign: TextAlign.center,
              style: TextStyles(ctx).description().copyWith(fontSize: 13),
            ),
          ],
        ),
      );
    },
  );
}

/// What the portal says about the people and the place of a booking: the
/// driver on the way, where to meet (opens the map), the guide, driver and
/// vehicle, the transport pass and the room. Nothing when it said nothing.
List<Widget> _ticketLines(
  BuildContext context,
  BookingVoucher? d,
  Color accent,
) {
  if (d == null) return const [];
  final l = Loc.alized;
  final lines = <(IconData, String, String?, bool)>[
    if (d.onTheWay != null)
      (Icons.directions_car_filled, l.wallet_on_way(d.onTheWay!), null, true),
    if (d.meetAt != null)
      (Icons.place_outlined, l.wallet_meet_at(d.meetAt!), d.meetMapUrl, false),
    for (final p in d.team)
      (
        p.kind == 'vehicle'
            ? Icons.airport_shuttle_outlined
            : p.kind == 'driver'
            ? Icons.badge_outlined
            : Icons.hiking,
        p.kind == 'vehicle'
            ? l.wallet_vehicle(p.name)
            : p.kind == 'driver'
            ? l.wallet_driver(p.name)
            : l.wallet_guide(p.name),
        null,
        false,
      ),
    if (d.passName != null)
      (
        Icons.confirmation_number_outlined,
        [
          d.passUntil == null
              ? d.passName!
              : l.wallet_pass_until(d.passName!, PlanTexts.date(d.passUntil!)),
          if (d.ridesLeft != null) l.wallet_pass_rides(d.ridesLeft!),
        ].join(' · '),
        null,
        false,
      ),
    if (d.room != null)
      (Icons.meeting_room_outlined, l.wallet_room(d.room!), null, false),
    if (d.parking != null)
      (Icons.local_parking_outlined, l.wallet_parking(d.parking!), null, false),
    if (d.pickedUpAt != null)
      (
        Icons.check_circle_outline,
        l.wallet_picked_up(
          PlanTexts.time(d.pickedUpAt!.hour * 60 + d.pickedUpAt!.minute),
        ),
        null,
        false,
      ),
    if (d.droppedOffAt != null)
      (
        Icons.check_circle_outline,
        l.wallet_dropped_off(
          PlanTexts.time(d.droppedOffAt!.hour * 60 + d.droppedOffAt!.minute),
        ),
        null,
        false,
      ),
    if (d.detailsUrl != null)
      (
        Icons.badge_outlined,
        d.arrivalEta != null
            ? l.wallet_arrival_status(d.arrivalEta!, d.idsGiven, d.partySize)
            : l.wallet_arrival_prompt,
        d.detailsUrl,
        d.arrivalEta == null || d.idsGiven < d.partySize,
      ),
  ];
  final wifi = d.wifiName;
  return [
    if (wifi != null) ...[
      const SizedBox(height: 6),
      InkWell(
        onTap: d.wifiPassword == null
            ? null
            : () {
                Clipboard.setData(ClipboardData(text: d.wifiPassword!));
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l.wallet_wifi_copied)));
              },
        child: Row(
          children: [
            Icon(Icons.wifi, size: 15, color: accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                d.wifiPassword == null
                    ? l.wallet_wifi_open(wifi)
                    : l.wallet_wifi(wifi, d.wifiPassword!),
                style: TextStyles(context).bold().copyWith(fontSize: 13),
              ),
            ),
            if (d.wifiPassword != null)
              Icon(Icons.copy_rounded, size: 14, color: accent),
          ],
        ),
      ),
    ],
    for (final (icon, label, url, strong) in lines) ...[
      const SizedBox(height: 6),
      InkWell(
        onTap: url == null
            ? null
            : () => launchUrl(
                Uri.parse(url),
                mode: LaunchMode.externalApplication,
              ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 15, color: strong ? LuxColors.green : accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style:
                    (strong
                            ? TextStyles(
                                context,
                              ).bold().copyWith(color: LuxColors.green)
                            : TextStyles(context).regular())
                        .copyWith(
                          fontSize: 13,
                          decoration: url == null
                              ? null
                              : TextDecoration.underline,
                        ),
              ),
            ),
          ],
        ),
      ),
    ],
  ];
}
