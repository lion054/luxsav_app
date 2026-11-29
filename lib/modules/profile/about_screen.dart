import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/localfiles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/profile/policy_screen.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';

/// About LuxSav: the brand, the real contact details, the policies, and who
/// made it, with the logos.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return LuxPage(
      title: Loc.alized.about_luxsav,
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
      children: [
        // The brand: LuxSav's own logo on its own green.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
          decoration: BoxDecoration(
            color: LuxColors.green,
            borderRadius: BorderRadius.circular(LuxRadius.card + 4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                Localfiles.logoGold,
                height: 46,
                semanticLabel: 'LuxSav',
              ),
              const SizedBox(height: 22),
              Text(
                Loc.alized.luxsav_tagline,
                style: styles
                    .heading(fontSize: 30)
                    .copyWith(color: LuxColors.white, height: 1.1),
              ),
              const SizedBox(height: 10),
              Text(
                Loc.alized.about_luxsav_intro,
                style: styles.regular().copyWith(
                  fontSize: 15,
                  height: 1.5,
                  color: LuxColors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _Card(
          children: [
            _ContactRow(icon: Icons.mail_outline, text: PolicyTexts.contact),
            Divider(height: 1, color: b.divider),
            const _ContactRow(
              icon: Icons.phone_outlined,
              text: '+27 64 691 7115',
            ),
          ],
        ),
        const SizedBox(height: 26),
        Text(Loc.alized.policies_title, style: styles.heading(fontSize: 24)),
        const SizedBox(height: 10),
        const PolicyList(),
        const SizedBox(height: 32),
        const _MadeBy(),
        const SizedBox(height: 22),
        Center(
          child: Text(
            '${Loc.alized.version_label} 1.0.0',
            style: styles.description().copyWith(fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

/// The policies on a page of their own, for the account screen.
class PoliciesScreen extends StatelessWidget {
  const PoliciesScreen({super.key});

  @override
  Widget build(BuildContext context) => LuxPage(
    title: Loc.alized.policies_title,
    subtitle: Loc.alized.policies_subtitle,
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
    children: const [PolicyList()],
  );
}

/// The policies, one row each.
class PolicyList extends StatelessWidget {
  const PolicyList({super.key});

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return _Card(
      children: [
        for (final (i, k) in PolicyKind.values.indexed) ...[
          if (i > 0) Divider(height: 1, color: b.divider),
          InkWell(
            onTap: () => Get.to(() => PolicyScreen(kind: k)),
            borderRadius: BorderRadius.circular(LuxRadius.card),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(PolicyTexts.icon(k), size: 22, color: b.accentText),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          PolicyTexts.title(k),
                          style: styles.regular().copyWith(fontSize: 15.5),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          PolicyTexts.summary(k),
                          style: styles.description().copyWith(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: b.textSecondary),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Container(
      decoration: BoxDecoration(
        color: b.surface,
        borderRadius: BorderRadius.circular(LuxRadius.card),
        border: b.hairlineBorder,
      ),
      child: Column(children: children),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    child: Row(
      children: [
        Icon(icon, size: 22, color: context.brand.accentText),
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

/// "Made for [Tsoka] by [Peachpy]" with both logos, on a warm card in Tsoka's
/// own colours so the artwork reads the same in light and dark mode.
class _MadeBy extends StatelessWidget {
  const _MadeBy();

  @override
  Widget build(BuildContext context) {
    final styles = TextStyles(context);
    Widget label(String text) => Text(
      text.toUpperCase(),
      style: styles.description().copyWith(
        fontSize: 10.5,
        letterSpacing: 1.6,
        fontWeight: FontWeight.w600,
        color: AppTheme.secondaryTextColor,
      ),
    );

    return Semantics(
      container: true,
      label: Loc.alized.made_for_tsoka_by_peachpy,
      child: ExcludeSemantics(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(LuxRadius.card + 4),
            border: AppTheme.hairlineBorder,
          ),
          child: Column(
            children: [
              label(Loc.alized.pdf_made_for),
              const SizedBox(height: 10),
              Image.asset('assets/images/brand/tsoka_logo.png', height: 62),
              const SizedBox(height: 16),
              Container(width: 36, height: 1, color: AppTheme.dividerColor),
              const SizedBox(height: 16),
              label(Loc.alized.pdf_by),
              const SizedBox(height: 10),
              Image.asset('assets/images/brand/peachpy_logo.png', height: 26),
              const SizedBox(height: 18),
              // Tsoka's card is light in both modes, so the wordmark is black.
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Powered by',
                    style: styles.description().copyWith(
                      fontSize: 10.5,
                      color: AppTheme.secondaryTextColor,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const TanovaWordmark(height: 11, onDark: false),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
