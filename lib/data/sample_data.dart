import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:luxsav_companion/models/traveller.dart';

/// Dummy people and plans for the template, read from `assets/fixtures/`.
/// Live data replaces this behind the repositories.
class SampleData {
  SampleData._();

  static final Map<String, Traveller> _travellers = {};
  static final List<({String name, List<String> ids})> _groups = [];
  static final List<Map<String, dynamic>> _plans = [];
  static String _meId = '';
  static final List<Map<String, dynamic>> _accounts = [];
  static Map<String, dynamic> _codes = {};

  static Future<void> load() async {
    final people =
        jsonDecode(
              await rootBundle.loadString(
                'assets/fixtures/sample_travellers.json',
              ),
            )
            as Map<String, dynamic>;
    _meId = people['me'];
    _travellers
      ..clear()
      ..addAll({
        for (final t in people['travellers'])
          t['id'] as String: Traveller.fromJson(t as Map<String, dynamic>),
      });
    _groups
      ..clear()
      ..addAll([
        for (final g in people['groups'])
          (name: g['name'] as String, ids: List<String>.from(g['ids'])),
      ]);

    final accounts =
        jsonDecode(
              await rootBundle.loadString(
                'assets/fixtures/sample_accounts.json',
              ),
            )
            as Map<String, dynamic>;
    _accounts
      ..clear()
      ..addAll([
        for (final a in accounts['accounts']) a as Map<String, dynamic>,
      ]);
    _codes = Map<String, dynamic>.from(accounts['codes'] as Map);

    final plans =
        jsonDecode(
              await rootBundle.loadString('assets/fixtures/sample_plans.json'),
            )
            as Map<String, dynamic>;
    _plans
      ..clear()
      ..addAll([for (final p in plans['plans']) p as Map<String, dynamic>]);
  }

  /// Everyone in the signed-in traveller's circle, keyed by id.
  static Map<String, Traveller> get travellers => Map.unmodifiable(_travellers);

  /// The account holder.
  static Traveller get me => _travellers[_meId]!;

  /// The people they usually travel with (everyone but themselves).
  static List<Traveller> get companions => [
    for (final t in _travellers.values)
      if (t.id != _meId) t,
  ];

  static List<({String name, List<Traveller> people})> get groups => [
    for (final g in _groups)
      (
        name: g.name,
        people: [
          for (final id in g.ids)
            if (_travellers[id] case final t?) t,
        ],
      ),
  ];

  /// Travellers the dummy sign-in recognises.
  static List<Map<String, dynamic>> get accounts =>
      List.unmodifiable(_accounts);

  /// The two codes that show error states; every other 6 digits works.
  static String get wrongCode => _codes['wrong'] as String? ?? '000000';
  static String get expiredCode => _codes['expired'] as String? ?? '111111';

  /// Raw sample plans; read them with `TripPlan.fromJson`.
  static List<Map<String, dynamic>> get planJson => List.unmodifiable(_plans);
}
