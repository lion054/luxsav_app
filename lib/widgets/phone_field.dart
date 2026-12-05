import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/dial_codes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';

/// A country, for a phone number.
class DialCountry {
  const DialCountry(this.iso, this.code, this.name, this.example);

  final String iso;
  final String code;
  final String name;
  final String example;

  /// The flag, from the two regional-indicator letters of [iso].
  String get flag =>
      String.fromCharCodes(iso.codeUnits.map((c) => 0x1F1E6 + c - 0x41));

  static final List<DialCountry> all = [
    for (final (iso, code, name, example) in kDialCodes)
      DialCountry(iso, code, name, example),
  ];

  static DialCountry? byIso(String? iso) {
    if (iso == null) return null;
    final up = iso.toUpperCase();
    for (final c in all) {
      if (c.iso == up) return c;
    }
    return null;
  }

  /// The phone's own country (its region setting), else South Africa, where
  /// LuxSav's own number is.
  static DialCountry get fromDevice =>
      byIso(ui.PlatformDispatcher.instance.locale.countryCode) ?? byIso('ZA')!;

  /// The country of a full international number ("+263 77…"), by the longest
  /// calling code it starts with; null when none fits.
  static DialCountry? ofInternational(String digits, {DialCountry? prefer}) {
    if (prefer != null && digits.startsWith(prefer.code)) return prefer;
    DialCountry? best;
    for (final c in all) {
      if (digits.startsWith(c.code) &&
          (best == null || c.code.length > best.code.length)) {
        best = c;
      }
    }
    return best;
  }
}

/// What a [PhoneField] holds: a country and the number within it.
class PhoneInputController extends ChangeNotifier {
  PhoneInputController({DialCountry? country})
    : _country = country ?? DialCountry.fromDevice {
    text.addListener(notifyListeners);
  }

  final TextEditingController text = TextEditingController();
  DialCountry _country;

  DialCountry get country => _country;
  set country(DialCountry c) {
    _country = c;
    notifyListeners();
  }

  /// The number in full international form ("+263771234567"), whatever the
  /// traveller typed: a local number with its leading 0, or a full number
  /// starting with + or 00 (which also sets the country). Empty when nothing
  /// was typed.
  String get international {
    final raw = text.text.trim();
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (raw.startsWith('+') || raw.startsWith('00')) {
      if (raw.startsWith('00')) digits = digits.substring(2);
      return '+$digits';
    }
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    return '+${_country.code}$digits';
  }

  /// Long enough to be a real number (8 to 15 digits with the country code).
  bool get looksComplete {
    final n = international.length - 1;
    return n >= 8 && n <= 15;
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }
}

/// A phone number with its country: the flag and calling code sit in front
/// and open a searchable list, and the number is typed the way it is written
/// at home (a leading 0 is fine). A full "+…" number typed or pasted picks its
/// own country.
class PhoneField extends StatefulWidget {
  const PhoneField({
    super.key,
    required this.controller,
    required this.decoration,
    this.style,
    this.onSubmitted,
    this.textInputAction,
    this.autofocus = false,
  });

  final PhoneInputController controller;
  final InputDecoration decoration;
  final TextStyle? style;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool autofocus;

  @override
  State<PhoneField> createState() => _PhoneFieldState();
}

class _PhoneFieldState extends State<PhoneField> {
  PhoneInputController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_follow);
  }

  @override
  void dispose() {
    c.removeListener(_follow);
    super.dispose();
  }

  /// A full number pasted in: show its country.
  void _follow() {
    final raw = c.text.text.trim();
    if (raw.startsWith('+') || raw.startsWith('00')) {
      var digits = raw.replaceAll(RegExp(r'\D'), '');
      if (raw.startsWith('00')) digits = digits.substring(2);
      final found = DialCountry.ofInternational(digits, prefer: c.country);
      if (found != null && found != c.country) {
        c.country = found;
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _pick() async {
    final picked = await showModalBottomSheet<DialCountry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CountrySheet(selected: c.country),
    );
    if (picked != null) c.country = picked;
  }

  @override
  Widget build(BuildContext context) {
    final country = c.country;
    return TextField(
      controller: c.text,
      autofocus: widget.autofocus,
      keyboardType: TextInputType.phone,
      autofillHints: const [AutofillHints.telephoneNumber],
      textInputAction: widget.textInputAction,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9+()\-\s]')),
        LengthLimitingTextInputFormatter(22),
      ],
      style: widget.style,
      onSubmitted: widget.onSubmitted,
      decoration: widget.decoration.copyWith(
        hintText: country.example.isEmpty ? null : country.example,
        prefixIcon: Semantics(
          button: true,
          label: Loc.alized.phone_country_label(country.name),
          child: InkWell(
            onTap: _pick,
            borderRadius: BorderRadius.circular(LuxRadius.control),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 6, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(country.flag, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 6),
                  Text('+${country.code}', style: widget.style),
                  const Icon(Icons.arrow_drop_down, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.selected});

  final DialCountry selected;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase().replaceFirst('+', '');
    final list = q.isEmpty
        ? DialCountry.all
        : [
            for (final c in DialCountry.all)
              if (c.name.toLowerCase().contains(q) ||
                  c.code.startsWith(q) ||
                  c.iso.toLowerCase() == q)
                c,
          ];
    final height = MediaQuery.sizeOf(context).height * 0.8;
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: Loc.alized.phone_country_search,
                  filled: true,
                  fillColor: AppTheme.isLightMode
                      ? LuxColors.tint
                      : LuxColors.darkSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(LuxRadius.control + 4),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final c = list[i];
                  final selected = c.iso == widget.selected.iso;
                  return ListTile(
                    leading: Text(c.flag, style: const TextStyle(fontSize: 24)),
                    title: Text(
                      c.name,
                      style: TextStyles(context).regular().copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    trailing: Text(
                      '+${c.code}',
                      style: TextStyles(context).description(),
                    ),
                    selected: selected,
                    onTap: () => Navigator.pop(context, c),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
