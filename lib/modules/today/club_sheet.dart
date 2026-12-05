import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/today/clubs.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bottom sheet for a club: membership tiers, joining fee, requirements, contact,
/// and an Apply/Enquire action. Follows restaurant_sheet.dart's sheet pattern.
class ClubSheet extends StatelessWidget {
  const ClubSheet({super.key, required this.club});

  final Club club;

  static Future<void> show(BuildContext context, Club club) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ClubSheet(club: club),
      );

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      club.name,
                      style: TextStyles(context).heading(fontSize: 26),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      club.type,
                      style: TextStyles(context).description().copyWith(
                        fontSize: 14,
                        color: b.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _fact(context, Icons.place_outlined, club.place),
          _fact(context, Icons.person_outlined, club.visitorPolicy),
          if (club.dayPassPrice != null)
            _fact(
              context,
              Icons.payment,
              'Day pass: US\$${club.dayPassPrice!.toStringAsFixed(0)}',
            ),
          if (club.joiningFee != null)
            _fact(
              context,
              Icons.attach_money,
              'Joining fee: US\$${club.joiningFee!.toStringAsFixed(0)}',
            ),
          if (club.membershipTiers.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Membership',
              style: TextStyles(context).bold().copyWith(fontSize: 14),
            ),
            const SizedBox(height: 6),
            for (final tier in club.membershipTiers)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $tier',
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 13),
                ),
              ),
          ],
          if (club.requirements.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'To join',
              style: TextStyles(context).bold().copyWith(fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(
              club.requirements,
              style: TextStyles(context).description().copyWith(fontSize: 13),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: CommonButton(
                  buttonText: Loc.alized.club_apply,
                  onTap: club.applyRoute.isNotEmpty ? _apply : null,
                  isClickable: club.applyRoute.isNotEmpty,
                  height: 48,
                ),
              ),
              if (club.contact.isNotEmpty) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: CommonButton(
                    buttonText: Loc.alized.club_enquire,
                    onTap: _enquire,
                    isOutlined: true,
                    height: 48,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _fact(BuildContext context, IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.brand.accentText),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyles(context).regular().copyWith(fontSize: 14),
          ),
        ),
      ],
    ),
  );

  Color bAccent(BuildContext context) => context.brand.accentText;

  Future<void> _apply() async {
    final url = Uri.parse(club.applyRoute);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _enquire() async {
    final contact = club.contact;
    final first = contact.split(' · ').first.trim();
    final url = Uri.tryParse(first);
    if (url != null && (url.scheme == 'http' || url.scheme == 'https')) {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
      return;
    }
    final digits = contact.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isNotEmpty) {
      final tel = Uri.parse('tel:$digits');
      if (await canLaunchUrl(tel)) {
        await launchUrl(tel);
      }
    }
  }
}
