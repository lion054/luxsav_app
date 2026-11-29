import 'dart:async';

import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/lux_logo.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/auth/customer_auth_sheet.dart';
import 'package:luxsav_companion/services/auth_service.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// Sign-in is asked for at the moment it is needed (saving a trip, booking,
/// opening Wallet), never to browse. Wrap that moment in [AuthGate.run]: if the
/// traveller is signed in the action runs at once; otherwise the sheet opens
/// and the action runs when they finish, so they carry on where they were.
class AuthGate {
  AuthGate._();

  static bool get signedIn =>
      Get.isRegistered<AccountController>() &&
      Get.find<AccountController>().signedIn;

  static Future<void> run(
    BuildContext context, {
    required String reason,
    required VoidCallback action,
  }) async {
    if (signedIn) {
      action();
      return;
    }
    final ok = await AuthSheet.show(context, reason: reason);
    if (ok && context.mounted) action();
  }
}

enum _Step { identify, code, details, biometrics }

/// Country codes for phone numbers, where LuxSav's travellers are from.
const _countries = <(String, String, String)>[
  ('🇿🇼', 'Zimbabwe', '+263'),
  ('🇿🇦', 'South Africa', '+27'),
  ('🇦🇪', 'United Arab Emirates', '+971'),
  ('🇹🇿', 'Tanzania', '+255'),
  ('🇿🇲', 'Zambia', '+260'),
  ('🇸🇬', 'Singapore', '+65'),
  ('🇬🇧', 'United Kingdom', '+44'),
  ('🇺🇸', 'United States', '+1'),
];

/// Log in or sign up, in one place: a phone number or email, a 6-digit code,
/// then (for someone new) their name. Google, Apple and a passkey are one tap.
/// Resolves to true when the traveller ends up signed in.
class AuthSheet extends StatefulWidget {
  const AuthSheet({super.key, this.reason});

  /// Why we are asking, e.g. "Sign in to save your trip."
  final String? reason;

  static Future<bool> show(BuildContext context, {String? reason}) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.92,
        // Against the portal it is a real account; without one (design builds
        // and tests) the mock sign-in below.
        child: TsokaTripService.isLive
            ? CustomerAuthSheet(reason: reason)
            : AuthSheet(reason: reason),
      ),
    );
    return ok ?? false;
  }

  @override
  State<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<AuthSheet> {
  static const _codeLength = 6;
  static const _resendAfter = 30;
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _identifier = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();

  _Step _step = _Step.identify;
  (String, String, String) _country = _countries.first;
  String _contact = '';
  AuthAccount? _account;
  SignInMethod _method = SignInMethod.phoneOrEmail;
  CodeResult? _error;
  bool _busy = false;
  bool _marketing = false;
  Timer? _timer;
  int _secondsLeft = 0;

  AuthService get _auth => AuthService.current;
  AccountController get _me => Get.find<AccountController>();

  @override
  void dispose() {
    _timer?.cancel();
    _identifier.dispose();
    _code.dispose();
    _codeFocus.dispose();
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  bool get _looksPhone {
    final t = _identifier.text.trim();
    return t.isNotEmpty && RegExp(r'^[+0-9 ()-]+$').hasMatch(t);
  }

  bool get _validIdentifier {
    final t = _identifier.text.trim();
    if (_email.hasMatch(t)) return true;
    return _looksPhone && t.replaceAll(RegExp(r'[^0-9]'), '').length >= 7;
  }

  /// What we send the code to: the email, or the number with its country code.
  String get _composedContact {
    final t = _identifier.text.trim();
    if (!_looksPhone) return t;
    if (t.startsWith('+')) return '+${t.replaceAll(RegExp(r'[^0-9]'), '')}';
    final digits = t
        .replaceAll(RegExp(r'[^0-9]'), '')
        .replaceFirst(RegExp(r'^0+'), '');
    return '${_country.$3}$digits';
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendAfter);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      if (mounted) setState(() => _secondsLeft--);
    });
  }

  Future<void> _sendCode() async {
    setState(() => _busy = true);
    _contact = _composedContact;
    _account = await _auth.lookup(_contact);
    await _auth.sendCode(_contact);
    if (!mounted) return;
    _method = SignInMethod.phoneOrEmail;
    _code.clear();
    setState(() {
      _busy = false;
      _error = null;
      _step = _Step.code;
    });
    _startTimer();
  }

  Future<void> _resend() async {
    await _auth.sendCode(_contact);
    if (!mounted) return;
    _code.clear();
    setState(() => _error = null);
    _startTimer();
  }

  Future<void> _verify() async {
    setState(() => _busy = true);
    final result = await _auth.verify(_contact, _code.text);
    if (!mounted) return;
    if (result != CodeResult.ok) {
      _code.clear();
      setState(() {
        _busy = false;
        _error = result;
      });
      _codeFocus.requestFocus();
      return;
    }
    setState(() => _busy = false);
    await _afterVerified();
  }

  /// A returning traveller is in; someone new gives their name first.
  Future<void> _afterVerified() async {
    final account = _account!;
    if (account.returning) {
      await _complete('${account.first} ${account.last}');
    } else {
      setState(() => _step = _Step.details);
    }
  }

  Future<void> _social(SignInMethod method) async {
    setState(() => _busy = true);
    final account = await _auth.signInWith(method);
    if (!mounted) return;
    _method = method;
    _account = account;
    _contact = account.contact;
    setState(() => _busy = false);
    if (account.returning) {
      await _complete('${account.first} ${account.last}');
    } else {
      setState(() => _step = _Step.details);
    }
  }

  Future<void> _complete(String name) async {
    await _me.completeSignIn(
      via: _method,
      contact: _contact,
      name: name,
      marketing: _marketing,
    );
    if (!mounted) return;
    // A passkey already proves it's them; otherwise offer Face ID once.
    if (_method != SignInMethod.passkey && !_me.biometrics) {
      setState(() => _step = _Step.biometrics);
    } else {
      _finish();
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
    // When sign-in was opened for an action (saving, booking), that action
    // gives its own feedback; the note would only queue ahead of it.
    if (widget.reason == null && (drafts > 0 || saved > 0)) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(Loc.alized.kept_your_stuff(drafts, saved))),
        );
    }
  }

  Future<void> _pickCountry() async {
    final picked = await showModalBottomSheet<(String, String, String)>(
      context: context,
      backgroundColor: AppTheme.backgroundColor,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            for (final c in _countries)
              ListTile(
                leading: Text(c.$1, style: const TextStyle(fontSize: 22)),
                title: Text(c.$2),
                trailing: Text(c.$3),
                selected: c == _country,
                onTap: () => Navigator.pop(ctx, c),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _country = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: Loc.alized.cancel,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context, false),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: switch (_step) {
                    _Step.identify => _identify(context),
                    _Step.code => _codeStep(context),
                    _Step.details => _details(context),
                    _Step.biometrics => _biometrics(context),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoration(BuildContext context, String hint) {
    final fill = AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyles(context).description().copyWith(fontSize: 17),
      filled: true,
      fillColor: fill,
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

  Widget _identify(BuildContext context) {
    final showCountry = _looksPhone && !_identifier.text.trim().startsWith('+');
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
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
            style: TextStyles(context).description().copyWith(fontSize: 15),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            if (showCountry) ...[
              Semantics(
                button: true,
                label: Loc.alized.country_code_label,
                child: InkWell(
                  borderRadius: BorderRadius.circular(LuxRadius.control + 4),
                  onTap: _pickCountry,
                  child: Container(
                    height: 54,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.isLightMode
                          ? LuxColors.tint
                          : LuxColors.darkSurface,
                      borderRadius: BorderRadius.circular(
                        LuxRadius.control + 4,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(_country.$1, style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 6),
                        Text(
                          _country.$3,
                          style: TextStyles(
                            context,
                          ).regular().copyWith(fontSize: 16),
                        ),
                        Icon(
                          Icons.expand_more,
                          color: AppTheme.secondaryTextColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: TextField(
                controller: _identifier,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [
                  AutofillHints.email,
                  AutofillHints.telephoneNumber,
                ],
                textInputAction: TextInputAction.go,
                onSubmitted: (_) =>
                    _validIdentifier && !_busy ? _sendCode() : null,
                onChanged: (_) => setState(() {}),
                style: TextStyles(context).regular().copyWith(fontSize: 17),
                decoration: _decoration(
                  context,
                  Loc.alized.phone_or_email_hint,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Opacity(
          opacity: _validIdentifier ? 1 : 0.45,
          child: CommonButton(
            buttonText: Loc.alized.continue_btn,
            isClickable: _validIdentifier && !_busy,
            onTap: _validIdentifier && !_busy ? _sendCode : null,
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(child: Divider(color: AppTheme.dividerColor)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                Loc.alized.or_divider,
                style: TextStyles(context).description(),
              ),
            ),
            Expanded(child: Divider(color: AppTheme.dividerColor)),
          ],
        ),
        const SizedBox(height: 22),
        _ProviderButton(
          icon: FontAwesomeIcons.google,
          label: Loc.alized.continue_google,
          background: Colors.white,
          foreground: LuxColors.charcoal,
          border: LuxColors.border,
          onTap: _busy ? null : () => _social(SignInMethod.google),
        ),
        const SizedBox(height: 12),
        _ProviderButton(
          icon: FontAwesomeIcons.apple,
          label: Loc.alized.continue_apple,
          background: Colors.black,
          foreground: Colors.white,
          onTap: _busy ? null : () => _social(SignInMethod.apple),
        ),
        const SizedBox(height: 12),
        _ProviderButton(
          icon: Icons.fingerprint,
          label: Loc.alized.use_passkey,
          background: AppTheme.backgroundColor,
          foreground: AppTheme.primaryColor,
          border: AppTheme.primaryColor,
          onTap: _busy ? null : () => _social(SignInMethod.passkey),
        ),
        const SizedBox(height: 22),
        Text(
          Loc.alized.auth_fine_print,
          style: TextStyles(context).description().copyWith(fontSize: 12.5),
        ),
        const SizedBox(height: 10),
        Text(
          Loc.alized.preview_signin_note,
          style: TextStyles(context).description().copyWith(
            fontSize: 12,
            color: AppTheme.accentTextColor,
          ),
        ),
      ],
    );
  }

  String? get _errorText => switch (_error) {
    CodeResult.wrong => Loc.alized.code_wrong,
    CodeResult.expired => Loc.alized.code_expired,
    CodeResult.locked => Loc.alized.code_locked,
    _ => null,
  };

  Widget _codeStep(BuildContext context) {
    final code = _code.text;
    final needsNew =
        _error == CodeResult.expired || _error == CodeResult.locked;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      children: [
        Text(
          Loc.alized.enter_code_title,
          style: TextStyles(context).heading(fontSize: 32),
        ),
        const SizedBox(height: 6),
        Text(
          Loc.alized.code_sent_to(_contact),
          style: TextStyles(context).description().copyWith(fontSize: 15),
        ),
        const SizedBox(height: 24),
        // One hidden field drives the boxes, so paste and SMS autofill work.
        Stack(
          children: [
            Opacity(
              opacity: 0,
              child: TextField(
                controller: _code,
                focusNode: _codeFocus,
                autofocus: true,
                enabled: !needsNew,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(_codeLength),
                ],
                onChanged: (v) {
                  setState(() => _error = null);
                  if (v.length == _codeLength && !_busy) _verify();
                },
              ),
            ),
            GestureDetector(
              onTap: () => _codeFocus.requestFocus(),
              child: Row(
                children: [
                  for (var i = 0; i < _codeLength; i++)
                    Container(
                      width: 46,
                      height: 58,
                      margin: EdgeInsets.only(
                        right: i == _codeLength - 1 ? 0 : 8,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.isLightMode
                            ? LuxColors.tint
                            : LuxColors.darkSurface,
                        borderRadius: BorderRadius.circular(
                          LuxRadius.control + 2,
                        ),
                        border: Border.all(
                          color: _error != null
                              ? AppTheme.redErrorColor
                              : i == code.length
                              ? AppTheme.primaryColor
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        i < code.length ? code[i] : '',
                        style: TextStyles(context).price(fontSize: 28),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.error_outline,
                size: 18,
                color: AppTheme.redErrorColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _errorText!,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 14,
                    color: AppTheme.redErrorColor,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        if (needsNew)
          CommonButton(buttonText: Loc.alized.send_new_code, onTap: _resend)
        else
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                foregroundColor: AppTheme.primaryColor,
              ),
              onPressed: _secondsLeft > 0 ? null : _resend,
              child: Text(
                _secondsLeft > 0
                    ? Loc.alized.resend_code_in(_secondsLeft)
                    : Loc.alized.resend_code,
              ),
            ),
          ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: AppTheme.secondaryTextColor,
            ),
            onPressed: () {
              _timer?.cancel();
              setState(() {
                _step = _Step.identify;
                _error = null;
              });
            },
            child: Text(Loc.alized.change_contact),
          ),
        ),
      ],
    );
  }

  Widget _details(BuildContext context) {
    final ok = _firstName.text.trim().isNotEmpty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      children: [
        Text(
          Loc.alized.about_you_title,
          style: TextStyles(context).heading(fontSize: 32),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _firstName,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.givenName],
          onChanged: (_) => setState(() {}),
          style: TextStyles(context).regular().copyWith(fontSize: 17),
          decoration: _decoration(context, Loc.alized.first_name),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _lastName,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.familyName],
          style: TextStyles(context).regular().copyWith(fontSize: 17),
          decoration: _decoration(context, Loc.alized.last_name),
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _marketing,
          activeColor: AppTheme.primaryColor,
          onChanged: (v) => setState(() => _marketing = v ?? false),
          title: Text(
            Loc.alized.marketing_optin,
            style: TextStyles(context).regular().copyWith(fontSize: 14),
          ),
        ),
        const SizedBox(height: 8),
        Opacity(
          opacity: ok ? 1 : 0.45,
          child: CommonButton(
            buttonText: Loc.alized.continue_btn,
            isClickable: ok,
            onTap: ok
                ? () => _complete(
                    '${_firstName.text.trim()} ${_lastName.text.trim()}',
                  )
                : null,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          Loc.alized.auth_fine_print,
          style: TextStyles(context).description().copyWith(fontSize: 12.5),
        ),
      ],
    );
  }

  Widget _biometrics(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.face_retouching_natural,
          size: 44,
          color: AppTheme.primaryColor,
        ),
        const SizedBox(height: 16),
        Text(
          Loc.alized.biometrics_title,
          style: TextStyles(context).heading(fontSize: 32),
        ),
        const SizedBox(height: 8),
        Text(
          Loc.alized.biometrics_body,
          style: TextStyles(context).description().copyWith(fontSize: 15),
        ),
        const Spacer(),
        CommonButton(
          buttonText: Loc.alized.turn_on,
          onTap: () async {
            await _me.setBiometrics(true);
            if (mounted) _finish();
          },
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _finish,
            child: Text(Loc.alized.not_now),
          ),
        ),
      ],
    ),
  );
}

/// Google, Apple and passkey buttons follow the providers' own styles: white
/// with a border for Google, black for Apple.
class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.border,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color? border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: background,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LuxRadius.control + 4),
      side: border != null ? BorderSide(color: border!) : BorderSide.none,
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.control + 4),
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FaIcon(icon, color: foreground, size: 20),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles(context).regular().copyWith(
                  color: foreground,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
