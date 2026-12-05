import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/modules/onboarding/welcome_screen.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// How the traveller signs in, and the two things to do with an account when
/// they are done: sign out, or delete it (and everything kept on this phone).
class LoginSecurityScreen extends StatelessWidget {
  const LoginSecurityScreen({super.key});

  String _method(AccountController a) => switch (a.method) {
    SignInMethod.google => Loc.alized.signed_in_with('Google'),
    SignInMethod.apple => Loc.alized.signed_in_with('Apple'),
    SignInMethod.passkey => Loc.alized.passkey_label,
    _ =>
      a.token != null
          ? Loc.alized.signed_in_email
          : Loc.alized.phone_or_email_hint,
  };

  Future<void> _delete(BuildContext context, AccountController a) async {
    // Against the portal the account is deleted there, confirmed with the
    // password, or the account's email for someone who signs in with phone,
    // Google or Apple and never chose a password.
    final live = a.token != null;
    final password = TextEditingController();
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: Text(
          Loc.alized.delete_account_title,
          style: TextStyles(ctx).heading(fontSize: 26),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Loc.alized.delete_account_body),
            if (live) ...[
              const SizedBox(height: 14),
              TextField(
                controller: password,
                obscureText: a.method == SignInMethod.phoneOrEmail,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: a.method == SignInMethod.phoneOrEmail
                      ? Loc.alized.delete_account_password
                      : Loc.alized.delete_account_email,
                  helperText: a.method == SignInMethod.phoneOrEmail
                      ? Loc.alized.delete_account_email_hint
                      : null,
                  helperMaxLines: 3,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(Loc.alized.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.redErrorColor,
            ),
            onPressed: () {
              if (live && password.text.isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: Text(Loc.alized.delete_confirm),
          ),
        ],
      ),
    );
    if (sure != true) return;
    try {
      await a.deleteAccount(password: password.text);
    } on CustomerApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }
    Get.offAll(() => const WelcomeScreen(), transition: Transition.fadeIn);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AccountController>(
      builder: (a) => LuxPage(
        title: Loc.alized.login_security,
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: AppTheme.hairlineBorder,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Loc.alized.signed_in_as,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 2),
                Text(
                  a.contact,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _method(a),
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Passkeys, Face ID and marketing choices are not connected to the
          // portal's accounts, so a real account doesn't show them.
          if (a.token == null) ...[
            _Toggle(
              title: Loc.alized.passkey_label,
              value: a.passkey,
              onChanged: a.setPasskey,
            ),
            _Toggle(
              title: Loc.alized.face_id_label,
              value: a.biometrics,
              onChanged: a.setBiometrics,
            ),
            _Toggle(
              title: Loc.alized.marketing_label,
              value: a.marketing,
              onChanged: a.setMarketing,
            ),
          ],
          const SizedBox(height: 24),
          TextButton(
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: EdgeInsets.zero,
              foregroundColor: AppTheme.primaryColor,
            ),
            onPressed: () async {
              await a.signOut();
              Get.back();
            },
            child: Text(
              Loc.alized.sign_out,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: EdgeInsets.zero,
              foregroundColor: AppTheme.redErrorColor,
            ),
            onPressed: () => _delete(context, a),
            child: Text(
              Loc.alized.delete_account,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final Future<void> Function(bool) onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(
      title,
      style: TextStyles(context).regular().copyWith(fontSize: 16),
    ),
    value: value,
    activeThumbColor: AppTheme.onPrimaryColor,
    activeTrackColor: AppTheme.primaryColor,
    onChanged: (v) => onChanged(v),
  );
}
