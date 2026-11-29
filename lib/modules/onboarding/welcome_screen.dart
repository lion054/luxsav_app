import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/localfiles.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/startup/catalogue_gate.dart';
import 'package:luxsav_companion/modules/onboarding/personalise_screen.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// One screen, one promise, three ways in. Nothing moves on its own and nobody
/// has to sign up to look around.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _browse() async {
    await Get.find<AccountController>().finishOnboarding();
    Get.offAll(() => const CatalogueGate(), transition: Transition.fadeIn);
  }

  Future<void> _logIn(BuildContext context) async {
    final ok = await AuthSheet.show(context);
    if (ok) {
      Get.offAll(() => const CatalogueGate(), transition: Transition.fadeIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LuxColors.charcoal,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(Localfiles.introduction, fit: BoxFit.cover),
          // Victoria Falls is bright at the top and busy at the bottom, so a
          // charcoal gradient keeps the words and buttons legible over it.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.3, 0.55, 1.0],
                colors: [
                  LuxColors.charcoal.withValues(alpha: 0.55),
                  LuxColors.charcoal.withValues(alpha: 0.10),
                  LuxColors.charcoal.withValues(alpha: 0.45),
                  LuxColors.charcoal.withValues(alpha: 0.92),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    Localfiles.logoWhite,
                    width: 150,
                    semanticLabel: 'LuxSav',
                  ),
                  const Spacer(),
                  Text(
                    Loc.alized.best_hotel_deals,
                    style: TextStyles(context)
                        .heading(fontSize: 42)
                        .copyWith(color: LuxColors.white, height: 1.05),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    Loc.alized.welcome_subtitle,
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 16,
                      height: 1.45,
                      color: LuxColors.white.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: 28),
                  CommonButton(
                    buttonText: Loc.alized.plan_first_trip,
                    backgroundColor: LuxColors.gold,
                    textColor: LuxColors.charcoal,
                    onTap: () => Get.to(() => const PersonaliseScreen()),
                  ),
                  const SizedBox(height: 12),
                  _GhostButton(
                    label: Loc.alized.sign_in,
                    onTap: () => _logIn(context),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: LuxColors.white,
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: _browse,
                      child: Text(
                        Loc.alized.browse_first,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          decoration: TextDecoration.underline,
                          decorationColor: LuxColors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An outlined button that reads on a dark photo.
class _GhostButton extends StatelessWidget {
  const _GhostButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    width: double.infinity,
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: LuxColors.white,
        side: const BorderSide(color: LuxColors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LuxRadius.control),
        ),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          letterSpacing: 2.1,
        ),
      ),
    ),
  );
}
