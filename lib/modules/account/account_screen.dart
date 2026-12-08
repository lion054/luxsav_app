import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/modules/club/luxury_club_sheet.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/modules/saved/saved_screen.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/profile/login_security_screen.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/modules/profile/about_screen.dart';
import 'package:luxsav_companion/modules/profile/edit_profile.dart';
import 'package:luxsav_companion/modules/profile/hepl_center_screen.dart';
import 'package:luxsav_companion/modules/profile/notifications_screen.dart';
import 'package:luxsav_companion/modules/profile/settings_screen.dart';
import 'package:luxsav_companion/modules/profile/travel_companions_screen.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/modules/booking/my_bookings_screen.dart';
import 'package:luxsav_companion/widgets/bottom_top_move_animation_view.dart';
import 'package:luxsav_companion/widgets/lux_logo.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// My Account, laid out like Uber's: the name large at the top, three quick
/// tiles, then plain grouped rows.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.animationController});

  final AnimationController animationController;

  @override
  Widget build(BuildContext context) {
    return BottomTopMoveAnimationView(
      animationController: animationController,
      child: GetBuilder<AccountController>(
        builder: (account) => LuxPage(
          scaffold: false,
          title: account.signedIn && account.name.isNotEmpty
              ? account.name
              : Loc.alized.my_account,
          subtitle: account.signedIn ? Loc.alized.luxsav_traveller : null,
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
          actions: [
            if (!account.signedIn)
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: LuxLogo.mark(height: 40),
              ),
            if (account.signedIn)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: LuxColors.green,
                  child: Text(
                    account.initials,
                    style: TextStyles(
                      context,
                    ).heading(fontSize: 18).copyWith(color: LuxColors.gold),
                  ),
                ),
              ),
          ],
          children: [
            if (!account.signedIn) ...[
              const _SignedOutCard(),
              const SizedBox(height: 22),
            ],
            Row(
              children: [
                _QuickTile(
                  icon: Icons.help_outline,
                  label: Loc.alized.help,
                  onTap: () => Get.to(() => const HeplCenterScreen()),
                ),
                const SizedBox(width: 10),
                _QuickTile(
                  icon: Icons.receipt_long_outlined,
                  label: Loc.alized.my_bookings,
                  onTap: () => Get.to(() => const MyBookingsScreen()),
                ),
                const SizedBox(width: 10),
                _QuickTile(
                  icon: Icons.luggage_outlined,
                  label: Loc.alized.trips_tab,
                  onTap: () =>
                      Get.find<ShellController>().select(ShellTab.trips),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _StatsCard(),
            const _ClubCard(),
            _Group(
              title: Loc.alized.account_wallet_title,
              rows: [
                _Row(
                  Icons.qr_code_2,
                  Loc.alized.account_wallet_row,
                  subtitle: Loc.alized.account_wallet_subtitle,
                  onTap: () => AuthGate.run(
                    context,
                    reason: Loc.alized.auth_reason_wallet,
                    action: () => Get.to(() => const WalletScreen()),
                  ),
                ),
              ],
            ),
            if (account.signedIn) ...[
              // Bookings live on the portal, so only a real account has them.
              if (account.token != null)
                _Group(
                  title: Loc.alized.my_bookings,
                  rows: [
                    _Row(
                      Icons.confirmation_number_outlined,
                      Loc.alized.my_bookings,
                      onTap: () => Get.to(() => const MyBookingsScreen()),
                    ),
                  ],
                ),
              _Group(
                title: Loc.alized.account_section,
                rows: [
                  _Row(
                    Icons.person_outline,
                    Loc.alized.personal_info,
                    onTap: () => Get.to(() => const EditProfile()),
                  ),
                  _Row(
                    Icons.shield_outlined,
                    Loc.alized.login_security,
                    subtitle: _methodLabel(account),
                    onTap: () => Get.to(() => const LoginSecurityScreen()),
                  ),
                  _Row(
                    Icons.groups_outlined,
                    Loc.alized.travel_companions,
                    onTap: () => Get.to(() => const TravelCompanionsScreen()),
                  ),
                ],
              ),
            ],
            _Group(
              title: Loc.alized.preferences_section,
              rows: [
                _Row(
                  Icons.tune,
                  Loc.alized.setting_text,
                  onTap: () => Get.to(() => const SettingsScreen()),
                ),
                _Row(
                  Icons.notifications_none,
                  Loc.alized.notifications,
                  subtitle: NotificationsController.find().unread > 0
                      ? Loc.alized.notif_n_new(
                          NotificationsController.find().unread,
                        )
                      : null,
                  onTap: () => Get.to(() => const NotificationsScreen()),
                ),
              ],
            ),
            _Group(
              title: Loc.alized.support_section,
              rows: [
                _Row(
                  Icons.support_agent,
                  Loc.alized.help_center,
                  onTap: () => Get.to(() => const HeplCenterScreen()),
                ),
                _Row(
                  Icons.info_outline,
                  Loc.alized.about_luxsav,
                  subtitle: Loc.alized.luxsav_tagline,
                  onTap: () => Get.to(() => const AboutScreen()),
                ),
                _Row(
                  Icons.lock_outline,
                  Loc.alized.policies_title,
                  subtitle: Loc.alized.policies_subtitle,
                  onTap: () => Get.to(() => const PoliciesScreen()),
                ),
                _Row(
                  Icons.gavel_outlined,
                  Loc.alized.legal,
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'LuxSav',
                  ),
                ),
              ],
            ),
            if (account.signedIn) ...[
              const SizedBox(height: 18),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.redErrorColor,
                  alignment: Alignment.centerLeft,
                  padding: EdgeInsets.zero,
                ),
                onPressed: () => account.signOut(),
                child: Text(
                  Loc.alized.sign_out,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _methodLabel(AccountController a) => switch (a.method) {
    SignInMethod.google => Loc.alized.signed_in_with('Google'),
    SignInMethod.apple => Loc.alized.signed_in_with('Apple'),
    SignInMethod.passkey => Loc.alized.passkey_label,
    _ => a.contact,
  };
}

class _SignedOutCard extends StatelessWidget {
  const _SignedOutCard();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Material(
        color: LuxColors.green,
        borderRadius: BorderRadius.circular(LuxRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          onTap: () => AuthSheet.show(context),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Loc.alized.sign_in_or_create,
                        style: TextStyles(context)
                            .cardName(fontSize: 22)
                            .copyWith(color: LuxColors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        Loc.alized.sign_in_benefit,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 13.5,
                          color: LuxColors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const CircleAvatar(
                  radius: 20,
                  backgroundColor: LuxColors.gold,
                  child: Icon(Icons.arrow_forward, color: LuxColors.green),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface,
      borderRadius: BorderRadius.circular(LuxRadius.card - 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(LuxRadius.card - 4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon, size: 26, color: AppTheme.primaryTextColor),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyles(context).regular().copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Trips taken, places visited, services saved — a small, personal summary.
class _StatsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GetBuilder<SavedController>(
      builder: (saved) => GetBuilder<PlansController>(
        builder: (plans) {
          final trips = plans.plans;
          final places = trips.map((t) => t.destination.id).toSet().length;
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: AppTheme.hairlineBorder,
            ),
            child: Row(
              children: [
                _stat(
                  context,
                  '${trips.length}',
                  Loc.alized.trips_tab,
                  () => Get.find<ShellController>().select(ShellTab.trips),
                ),
                Container(width: 1, height: 36, color: AppTheme.dividerColor),
                _stat(context, '$places', Loc.alized.places_label, null),
                Container(width: 1, height: 36, color: AppTheme.dividerColor),
                _stat(
                  context,
                  '${saved.items.length}',
                  Loc.alized.saved_tab,
                  SavedScreen.open,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _stat(
    BuildContext context,
    String value,
    String label,
    VoidCallback? onTap,
  ) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Text(value, style: TextStyles(context).price(fontSize: 28)),
          Text(
            label,
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
        ],
      ),
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.rows});

  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyles(context).cardName(fontSize: 22)),
        const SizedBox(height: 4),
        for (final r in rows) r,
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.title, {this.subtitle, this.onTap});

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 24, color: AppTheme.primaryTextColor),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyles(context).regular().copyWith(fontSize: 16),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 13),
                  ),
              ],
            ),
          ),
          if (onTap != null)
            Icon(Icons.chevron_right, color: AppTheme.secondaryTextColor),
        ],
      ),
    ),
  );
}

/// #LuxuryClub on the account: a member sees until when; anyone else what
/// the free plan gives and a way in. Restore is always there.
class _ClubCard extends StatelessWidget {
  const _ClubCard();

  @override
  Widget build(BuildContext context) {
    if (LuxuryClubController.maybe == null) return const SizedBox.shrink();
    return GetBuilder<LuxuryClubController>(
      builder: (c) {
        final until = c.memberUntil;
        return Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Material(
            color: LuxColors.green,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: c.isMember ? null : () => LuxuryClubSheet.show(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: LuxColors.gold, width: 1.2),
                      ),
                      child: const Icon(
                        Icons.workspace_premium_outlined,
                        color: LuxColors.gold,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Loc.alized.club_name,
                            style: TextStyles(context)
                                .heading(fontSize: 22)
                                .copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.isMember && until != null
                                ? Loc.alized.club_member_until(
                                    DateFormat('d MMM yyyy').format(until),
                                  )
                                : Loc.alized.club_row_free,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (c.isMember)
                      TextButton(
                        onPressed: c.busy ? null : c.restore,
                        style: TextButton.styleFrom(
                          foregroundColor: LuxColors.gold,
                        ),
                        child: Text(Loc.alized.club_restore),
                      )
                    else
                      const Icon(Icons.chevron_right, color: LuxColors.gold),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
