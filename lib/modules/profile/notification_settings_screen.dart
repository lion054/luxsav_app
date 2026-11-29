import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What LuxSav may tell the traveller about. Kept on the phone until the
/// notification service is connected.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  static const _prefix = 'luxsav_notif_pref_';

  /// Preference id and its default.
  static const _defaults = {
    'trip_updates': true,
    'bookings': true,
    'pickup': true,
    'offers': false,
  };

  late final Map<String, bool> _prefs = {..._defaults};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        for (final k in _defaults.keys) {
          _prefs[k] = p.getBool('$_prefix$k') ?? _defaults[k]!;
        }
      });
    });
  }

  Future<void> _set(String id, bool v) async {
    setState(() => _prefs[id] = v);
    final p = await SharedPreferences.getInstance();
    await p.setBool('$_prefix$id', v);
  }

  String _label(String id) => switch (id) {
    'trip_updates' => Loc.alized.notif_pref_trip_updates,
    'bookings' => Loc.alized.notif_pref_bookings,
    'pickup' => Loc.alized.notif_pref_pickup,
    _ => Loc.alized.notif_pref_offers,
  };

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return LuxPage(
      title: Loc.alized.notif_settings,
      subtitle: Loc.alized.notif_settings_intro,
      children: [
        for (final e in _prefs.entries)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: b.surface,
              borderRadius: BorderRadius.circular(LuxRadius.card),
              border: b.hairlineBorder,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _label(e.key),
                    style: TextStyles(
                      context,
                    ).regular().copyWith(fontSize: 15.5),
                  ),
                ),
                Switch(
                  value: e.value,
                  activeThumbColor: b.primary,
                  onChanged: (v) => _set(e.key, v),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
