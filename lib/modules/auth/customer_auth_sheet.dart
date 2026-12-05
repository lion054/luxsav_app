import 'dart:async';
import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/modules/auth/phone_sign_in_sheet.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/profile/policy_screen.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/lux_logo.dart';
import 'package:luxsav_companion/widgets/phone_field.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:luxsav_companion/services/social_sign_in.dart';

/// Log in or create an account, on the portal: an email and a password, and
/// for a new account a name and agreement to the terms. Resolves to true when
/// the traveller ends up signed in.
class CustomerAuthSheet extends StatefulWidget {
  const CustomerAuthSheet({super.key, this.reason});

  /// Why we are asking, e.g. "Sign in to book."
  final String? reason;

  @override
  State<CustomerAuthSheet> createState() => _CustomerAuthSheetState();
}

class _CustomerAuthSheetState extends State<CustomerAuthSheet> {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _first = TextEditingController();
  final _last = TextEditingController();
  final _emailField = TextEditingController();
  final _password = TextEditingController();
  final _phone = PhoneInputController();

  bool _signUp = false;
  bool _showPassword = false;
  bool _terms = false;
  bool _busy = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _emailField.dispose();
    _password.dispose();
    _phone.dispose();
    super.dispose();
  }

  /// What is wrong with the form before asking the portal, or null.
  String? get _problem {
    if (_signUp && (_first.text.trim().isEmpty || _last.text.trim().isEmpty)) {
      return Loc.alized.auth_name_needed;
    }
    if (!_email.hasMatch(_emailField.text.trim())) {
      return Loc.alized.auth_email_invalid;
    }
    if (_signUp && _password.text.length < 8) {
      return Loc.alized.auth_password_short;
    }
    if (!_signUp && _password.text.isEmpty) return Loc.alized.auth_password;
    if (_signUp && !_terms) return Loc.alized.auth_terms_needed;
    return null;
  }

  Future<void> _submit() async {
    final problem = _problem;
    if (problem != null) {
      setState(() {
        _error = problem;
        _notice = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final email = _emailField.text.trim();
      final session = _signUp
          ? await CustomerApi.register(
              first: _first.text.trim(),
              last: _last.text.trim(),
              email: email,
              password: _password.text,
              phone: _phone.international,
            )
          : await CustomerApi.login(email, _password.text);
      await Get.find<AccountController>().startSession(session);
      unawaited(
        _signUp
            ? AnalyticsService.signUp('email')
            : AnalyticsService.login('email'),
      );
      if (mounted) _finish();
    } on CustomerApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _forgot() async {
    final email = _emailField.text.trim();
    if (!_email.hasMatch(email)) {
      setState(() {
        _error = Loc.alized.auth_email_first;
        _notice = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await CustomerApi.forgotPassword(email);
      if (mounted) {
        setState(() {
          _busy = false;
          _notice = Loc.alized.auth_forgot_sent;
        });
      }
    } on CustomerApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  /// Closes the sheet. Anything they did as a guest (drafts, saved places) is
  /// already on this phone and is theirs now; say so.
  void _finish() {
    final messenger = ScaffoldMessenger.of(context);
    final drafts = Get.isRegistered<PlansController>()
        ? Get.find<PlansController>().plans
              .where((p) => p.status == PlanStatus.draft && !p.isFinished)
              .length
        : 0;
    final saved = Get.isRegistered<SavedController>()
        ? Get.find<SavedController>().items.length
        : 0;
    Navigator.pop(context, true);
    if (widget.reason == null && (drafts > 0 || saved > 0)) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(Loc.alized.kept_your_stuff(drafts, saved))),
        );
    }
  }

  InputDecoration _decoration(String hint, {Widget? suffix}) {
    final fill = AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyles(context).description().copyWith(fontSize: 17),
      filled: true,
      fillColor: fill,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LuxRadius.control + 4),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LuxRadius.control + 4),
        borderSide: BorderSide(color: AppTheme.primaryColor, width: 1.5),
      ),
    );
  }

  TextStyle get _input => TextStyles(context).regular().copyWith(fontSize: 17);

  Widget _tab(String label, bool selected, VoidCallback onTap) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: _busy ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: selected
                ? AppTheme.onPrimaryColor
                : AppTheme.primaryTextColor,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final muted = TextStyles(context).description().copyWith(fontSize: 12.5);
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context, false),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                24,
                0,
                24,
                24 + MediaQuery.of(context).viewInsets.bottom,
              ),
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: LuxLogo.mark(height: 40),
                ),
                const SizedBox(height: 14),
                Text(
                  Loc.alized.auth_title,
                  style: TextStyles(context).heading(fontSize: 32),
                ),
                if (widget.reason != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    widget.reason!,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 15),
                  ),
                ],
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.isLightMode
                        ? LuxColors.tint
                        : LuxColors.darkSurface,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Row(
                    children: [
                      _tab(
                        Loc.alized.auth_tab_login,
                        !_signUp,
                        () => setState(() {
                          _signUp = false;
                          _error = null;
                        }),
                      ),
                      _tab(
                        Loc.alized.auth_tab_signup,
                        _signUp,
                        () => setState(() {
                          _signUp = true;
                          _error = null;
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _SocialButtons(
                  busy: _busy,
                  onBusy: (b) => setState(() {
                    _busy = b;
                    if (b) _error = null;
                  }),
                  onError: (m) => setState(() => _error = m),
                  onDone: () {
                    if (mounted) _finish();
                  },
                ),
                if (_signUp) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _first,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.givenName],
                          textInputAction: TextInputAction.next,
                          style: _input,
                          decoration: _decoration(Loc.alized.first_name),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _last,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.familyName],
                          textInputAction: TextInputAction.next,
                          style: _input,
                          decoration: _decoration(Loc.alized.last_name),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _emailField,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  style: _input,
                  decoration: _decoration(Loc.alized.auth_email),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: !_showPassword,
                  autofillHints: [
                    _signUp
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  textInputAction: _signUp
                      ? TextInputAction.next
                      : TextInputAction.go,
                  onSubmitted: (_) => _signUp || _busy ? null : _submit(),
                  style: _input,
                  decoration: _decoration(
                    _signUp
                        ? Loc.alized.auth_password_new
                        : Loc.alized.auth_password,
                    suffix: IconButton(
                      tooltip: _showPassword
                          ? Loc.alized.auth_hide
                          : Loc.alized.auth_show,
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                ),
                if (_signUp) ...[
                  const SizedBox(height: 6),
                  Text(Loc.alized.auth_password_rule, style: muted),
                  const SizedBox(height: 12),
                  PhoneField(
                    controller: _phone,
                    style: _input,
                    decoration: _decoration(Loc.alized.auth_phone_optional),
                  ),
                  const SizedBox(height: 14),
                  _termsRow(context),
                ] else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 44),
                        foregroundColor: AppTheme.primaryColor,
                      ),
                      onPressed: _busy ? null : _forgot,
                      child: Text(Loc.alized.auth_forgot),
                    ),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: AppTheme.redErrorColor,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
                if (_notice != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _notice!,
                      style: TextStyle(
                        color: AppTheme.accentTextColor,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                CommonButton(
                  buttonText: _signUp
                      ? Loc.alized.auth_signup_cta
                      : Loc.alized.auth_login_cta,
                  buttonTextWidget: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: LuxColors.white,
                          ),
                        )
                      : null,
                  isClickable: !_busy,
                  onTap: _busy ? null : _submit,
                ),
                if (_signUp) ...[
                  const SizedBox(height: 14),
                  Text(Loc.alized.auth_signup_note, style: muted),
                ],
                const SizedBox(height: 6),
                Center(
                  child: TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (await PhoneSignInSheet.show(context) &&
                                mounted) {
                              _finish();
                            }
                          },
                    icon: const Icon(Icons.phone_iphone, size: 18),
                    label: Text(Loc.alized.phone_use_instead),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _termsRow(BuildContext context) {
    final link = TextStyle(
      color: AppTheme.primaryColor,
      decoration: TextDecoration.underline,
      fontSize: 14,
    );
    Widget words(String text, {VoidCallback? onTap}) => GestureDetector(
      onTap: onTap,
      child: Text(text, style: onTap == null ? null : link),
    );
    return InkWell(
      onTap: () => setState(() => _terms = !_terms),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: _terms,
            activeColor: AppTheme.primaryColor,
            checkColor: AppTheme.onPrimaryColor,
            onChanged: (v) => setState(() => _terms = v ?? false),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: DefaultTextStyle(
                style: TextStyles(context).regular().copyWith(fontSize: 14),
                child: Wrap(
                  spacing: 4,
                  children: [
                    Text(Loc.alized.auth_terms_agree),
                    words(
                      Loc.alized.auth_terms_link,
                      onTap: () => Get.to(
                        () => const PolicyScreen(kind: PolicyKind.terms),
                      ),
                    ),
                    Text(Loc.alized.auth_terms_and),
                    words(
                      Loc.alized.auth_privacy_link,
                      onTap: () => Get.to(
                        () => const PolicyScreen(kind: PolicyKind.privacy),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Continue with Apple" and "Continue with Google", above the email form, then
/// an "or". Shows nothing until LuxSav and this phone can both do them.
class _SocialButtons extends StatefulWidget {
  const _SocialButtons({
    required this.busy,
    required this.onBusy,
    required this.onError,
    required this.onDone,
  });

  final bool busy;
  final ValueChanged<bool> onBusy;
  final ValueChanged<String> onError;
  final VoidCallback onDone;

  @override
  State<_SocialButtons> createState() => _SocialButtonsState();
}

class _SocialButtonsState extends State<_SocialButtons> {
  late final Future<List<String>> _providers = SocialSignIn.providers();

  Future<void> _go(String provider) async {
    widget.onBusy(true);
    try {
      final session = await SocialSignIn.signIn(provider);
      if (session == null) {
        widget.onBusy(false);
        return;
      }
      await Get.find<AccountController>().startSession(
        session,
        via: provider == 'apple' ? SignInMethod.apple : SignInMethod.google,
      );
      unawaited(AnalyticsService.login(provider));
      widget.onDone();
    } on CustomerApiException catch (e) {
      widget.onBusy(false);
      widget.onError(e.message);
    } catch (_) {
      widget.onBusy(false);
      widget.onError(Loc.alized.social_failed);
    }
  }

  Widget _button(String provider) {
    final apple = provider == 'apple';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        height: 52,
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: widget.busy ? null : () => _go(provider),
          icon: FaIcon(
            apple ? FontAwesomeIcons.apple : FontAwesomeIcons.google,
            size: 20,
          ),
          label: Text(
            apple
                ? Loc.alized.social_continue_apple
                : Loc.alized.social_continue_google,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryTextColor,
            backgroundColor: AppTheme.backgroundColor,
            side: BorderSide(color: AppTheme.dividerColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(LuxRadius.control + 4),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: _providers,
      builder: (context, snap) {
        final providers = snap.data ?? const <String>[];
        if (providers.isEmpty) return const SizedBox.shrink();
        final muted = TextStyles(context).description().copyWith(fontSize: 13);
        return Column(
          children: [
            for (final p in providers) _button(p),
            Text(Loc.alized.social_terms, style: muted),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: Divider(color: AppTheme.dividerColor)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(Loc.alized.or_divider, style: muted),
                ),
                Expanded(child: Divider(color: AppTheme.dividerColor)),
              ],
            ),
            const SizedBox(height: 14),
          ],
        );
      },
    );
  }
}
