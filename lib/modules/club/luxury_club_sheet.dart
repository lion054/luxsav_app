import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/profile/policy_screen.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// Checks the traveller may build another plan of [kind]; when the week's
/// free ones are used, offers #LuxuryClub. True when they may go on.
Future<bool> clubAllows(BuildContext context, PlanKind kind) async {
  final club = LuxuryClubController.maybe;
  if (club == null || club.canPlan(kind)) return true;
  return LuxuryClubSheet.show(context, kind: kind);
}

/// #LuxuryClub, offered: what it gives, the store's price, Join and Restore.
class LuxuryClubSheet {
  LuxuryClubSheet._();

  /// True if they are a member when it closes.
  static Future<bool> show(BuildContext context, {PlanKind? kind}) async {
    HapticFeedback.selectionClick();
    final joined = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => LuxuryClubPanel(kind: kind),
    );
    return joined ?? LuxuryClubController.maybe?.isMember ?? false;
  }
}

/// The sheet's content, on its own so it can be tested and screenshotted.
class LuxuryClubPanel extends StatefulWidget {
  const LuxuryClubPanel({super.key, this.kind});

  /// What they were about to build, when the week's free plans ran out;
  /// null when they opened the club themselves.
  final PlanKind? kind;

  @override
  State<LuxuryClubPanel> createState() => _LuxuryClubPanelState();
}

class _LuxuryClubPanelState extends State<LuxuryClubPanel> {
  bool _wasMember = false;

  @override
  void initState() {
    super.initState();
    _wasMember = LuxuryClubController.maybe?.isMember ?? false;
  }

  void _maybeClose(LuxuryClubController c) {
    if (_wasMember || !c.isMember) return;
    _wasMember = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pop(true);
      Get.rawSnackbar(
        message: Loc.alized.club_welcome,
        backgroundColor: LuxColors.green,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final club = LuxuryClubController.maybe;
    if (club == null) return const SizedBox.shrink();
    return GetBuilder<LuxuryClubController>(
      builder: (c) {
        _maybeClose(c);
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(kind: widget.kind, club: c),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
                child: _Body(club: c),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.kind, required this.club});

  final PlanKind? kind;
  final LuxuryClubController club;

  @override
  Widget build(BuildContext context) {
    final k = kind;
    final next = k == null ? null : club.nextFree(k);
    final reason = k == null
        ? null
        : [
            k == PlanKind.trip
                ? Loc.alized.club_out_trip
                : Loc.alized.club_out_day,
            if (next != null) Loc.alized.club_next_free(_when(next, club.now)),
          ].join(' ');
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [LuxColors.green, Color(0xFF173B2C)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: LuxColors.gold, width: 1.2),
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  color: LuxColors.gold,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                Loc.alized.club_name.toUpperCase(),
                style: const TextStyle(
                  color: LuxColors.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            Loc.alized.club_headline,
            style: TextStyles(
              context,
            ).heading(fontSize: 32).copyWith(color: Colors.white, height: 1.1),
          ),
          const SizedBox(height: 8),
          Text(
            reason ?? Loc.alized.club_pitch,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14.5,
              height: 1.4,
            ),
          ),
          if (reason != null) ...[
            const SizedBox(height: 4),
            Text(
              Loc.alized.club_pitch,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// "tomorrow at 09:30", "on Tue 15 Dec at 09:30".
  static String _when(DateTime t, DateTime now) {
    final time = DateFormat('HH:mm').format(t);
    final days = DateTime(
      t.year,
      t.month,
      t.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (days <= 0) return Loc.alized.club_when_today(time);
    if (days == 1) return Loc.alized.club_when_tomorrow(time);
    return Loc.alized.club_when_on(DateFormat('EEE d MMM').format(t), time);
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.club});

  final LuxuryClubController club;

  @override
  Widget build(BuildContext context) {
    final p = club.product;
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final error = switch (club.error) {
      'unavailable' => Loc.alized.club_unavailable,
      'failed' => Loc.alized.club_failed,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in [
          Loc.alized.club_benefit_trips,
          Loc.alized.club_benefit_days,
          Loc.alized.club_benefit_keep,
        ])
          _Benefit(b),
        const SizedBox(height: 18),
        if (p != null)
          Center(
            child: Text(
              Loc.alized.club_price_year(p.price),
              style: TextStyles(
                context,
              ).heading(fontSize: 26).copyWith(color: LuxColors.green),
            ),
          ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyles(
              context,
            ).description().copyWith(fontSize: 13, color: LuxColors.muted),
          ),
        ],
        const SizedBox(height: 14),
        CommonButton(
          buttonText: Loc.alized.club_join,
          buttonTextWidget: club.busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : null,
          isClickable: !club.busy,
          onTap: club.join,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: club.busy ? null : club.restore,
                style: TextButton.styleFrom(foregroundColor: LuxColors.green),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(Loc.alized.club_restore),
                ),
              ),
            ),
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: TextButton.styleFrom(foregroundColor: LuxColors.muted),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(Loc.alized.club_not_now),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          ios
              ? Loc.alized.club_fine_print_ios
              : Loc.alized.club_fine_print_android,
          textAlign: TextAlign.center,
          style: TextStyles(
            context,
          ).description().copyWith(fontSize: 12, color: LuxColors.muted),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Link(Loc.alized.club_terms, PolicyKind.terms),
            Text(' · ', style: TextStyle(color: LuxColors.muted)),
            _Link(Loc.alized.club_privacy, PolicyKind.privacy),
          ],
        ),
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: LuxColors.gold,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, size: 16, color: LuxColors.green),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyles(context).regular().copyWith(fontSize: 15.5),
          ),
        ),
      ],
    ),
  );
}

class _Link extends StatelessWidget {
  const _Link(this.label, this.kind);
  final String label;
  final PolicyKind kind;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => Get.to(() => PolicyScreen(kind: kind)),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12.5,
          color: LuxColors.green,
          decoration: TextDecoration.underline,
          decorationColor: LuxColors.green,
        ),
      ),
    ),
  );
}

/// "5 of 7 free plans left this week", under a Build button; tapping it
/// opens the club. Members see nothing.
class ClubAllowance extends StatelessWidget {
  const ClubAllowance({super.key, required this.kind});

  final PlanKind kind;

  @override
  Widget build(BuildContext context) {
    if (LuxuryClubController.maybe == null) return const SizedBox.shrink();
    return GetBuilder<LuxuryClubController>(
      builder: (c) {
        if (c.isMember) return const SizedBox.shrink();
        return InkWell(
          onTap: () => LuxuryClubSheet.show(context, kind: kind),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    Loc.alized.club_left(c.left(kind)),
                    textAlign: TextAlign.center,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 12.5),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  Loc.alized.club_name,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: LuxColors.green,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
