import 'dart:async';
import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/phone_field.dart';

/// Signing in with a phone: LuxSav sends a six-digit code by WhatsApp (or,
/// until WhatsApp can reach them, to the email of their account), and the
/// code signs them in. A number new to LuxSav also gives a name and an email,
/// and gets an account. Closes with true once signed in.
class PhoneSignInSheet extends StatefulWidget {
  const PhoneSignInSheet({super.key});

  static Future<bool> show(BuildContext context) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppTheme.backgroundColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => const PhoneSignInSheet(),
      ) ??
      false;

  @override
  State<PhoneSignInSheet> createState() => _PhoneSignInSheetState();
}

class _PhoneSignInSheetState extends State<PhoneSignInSheet> {
  final _phone = PhoneInputController();
  final _code = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();

  PhoneCodeSent? _sent;
  bool _terms = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_phone, _code, _first, _last, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!_phone.looksComplete) {
        setState(() {
          _busy = false;
          _error = Loc.alized.phone_invalid;
        });
        return;
      }
      final sent = await CustomerApi.phoneStart(_phone.international);
      if (!mounted) return;
      setState(() {
        _sent = sent;
        _busy = false;
      });
    } on CustomerApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  /// Takes the six digits from whatever was copied (WhatsApp copies just the
  /// code, an email copy may carry words around it).
  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final match = RegExp(r'\b(\d{3})\s?(\d{3})\b').firstMatch(data?.text ?? '');
    if (match == null) {
      if (mounted) setState(() => _error = Loc.alized.phone_paste_none);
      return;
    }
    _code.text = '${match[1]}${match[2]}';
    setState(() => _error = null);
    if (!(_sent?.newAccount ?? true)) await _verify();
  }

  Future<void> _verify() async {
    final sent = _sent!;
    if (sent.newAccount &&
        (_first.text.trim().isEmpty ||
            _last.text.trim().isEmpty ||
            !_email.text.contains('@') ||
            !_terms)) {
      return setState(() => _error = Loc.alized.phone_details_needed);
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await CustomerApi.phoneVerify(
        _phone.international,
        _code.text.trim(),
        first: sent.newAccount ? _first.text.trim() : null,
        last: sent.newAccount ? _last.text.trim() : null,
        email: sent.newAccount ? _email.text.trim() : null,
        terms: sent.newAccount && _terms,
      );
      await Get.find<AccountController>().startSession(session);
      unawaited(
        sent.newAccount
            ? AnalyticsService.signUp('phone')
            : AnalyticsService.login('phone'),
      );
      TextInput.finishAutofillContext();
      if (mounted) Navigator.pop(context, true);
    } on CustomerApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(LuxRadius.control + 4),
      borderSide: BorderSide.none,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final sent = _sent;
    final style = TextStyles(context).regular().copyWith(fontSize: 16);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            Loc.alized.phone_title,
            style: TextStyles(context).heading(fontSize: 28),
          ),
          const SizedBox(height: 6),
          Text(
            sent == null
                ? Loc.alized.phone_intro
                : sent.channel == 'whatsapp'
                ? Loc.alized.phone_sent_whatsapp(sent.to)
                : Loc.alized.phone_sent_email(sent.to),
            style: TextStyles(context).description().copyWith(fontSize: 14.5),
          ),
          const SizedBox(height: 18),
          if (sent == null)
            PhoneField(
              controller: _phone,
              autofocus: true,
              style: style,
              decoration: _decoration(Loc.alized.phone_number_label),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _busy ? null : _send(),
            )
          else ...[
            TextField(
              controller: _code,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              style: style.copyWith(letterSpacing: 6, fontSize: 22),
              decoration: _decoration(Loc.alized.phone_code_label).copyWith(
                // WhatsApp's "Copy code" button puts it on the clipboard.
                suffixIcon: TextButton.icon(
                  onPressed: _paste,
                  icon: const Icon(Icons.content_paste, size: 18),
                  label: Text(Loc.alized.phone_paste_code),
                ),
              ),
              onChanged: (v) {
                // Six digits in: sign in without another tap (an existing
                // account; a new one still has its details to give).
                if (v.length == 6 && !_busy && !(_sent?.newAccount ?? true)) {
                  _verify();
                }
              },
            ),
            if (sent.newAccount) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _first,
                      textCapitalization: TextCapitalization.words,
                      style: style,
                      decoration: _decoration(Loc.alized.first_name),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _last,
                      textCapitalization: TextCapitalization.words,
                      style: style,
                      decoration: _decoration(Loc.alized.last_name),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                style: style,
                decoration: _decoration(Loc.alized.auth_email),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _terms,
                onChanged: (v) => setState(() => _terms = v ?? false),
                title: Text(
                  '${Loc.alized.auth_terms_agree} ${Loc.alized.auth_terms_link}'
                  ' ${Loc.alized.auth_terms_and} ${Loc.alized.auth_privacy_link}',
                  style: TextStyles(context).description(),
                ),
              ),
            ],
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: AppTheme.redErrorColor, fontSize: 14),
              ),
            ),
          ],
          const SizedBox(height: 16),
          CommonButton(
            buttonText: sent == null
                ? Loc.alized.phone_send_code
                : Loc.alized.auth_login_cta,
            isClickable: !_busy,
            onTap: _busy ? null : (sent == null ? _send : _verify),
          ),
          if (sent != null)
            Center(
              child: TextButton(
                onPressed: _busy ? null : _send,
                child: Text(Loc.alized.phone_send_again),
              ),
            ),
        ],
      ),
    );
  }
}
