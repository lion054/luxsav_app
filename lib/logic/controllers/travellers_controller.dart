import 'dart:convert';

import 'package:get/get.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One of the traveller's own quick fills: a name ("The family") and who is in
/// it, by companion id ([TravellersController.meId] for the traveller).
class QuickFill {
  const QuickFill({required this.id, required this.name, required this.ids});

  final String id;
  final String name;
  final List<String> ids;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'ids': ids};

  factory QuickFill.fromJson(Map<String, dynamic> j) => QuickFill(
    id: '${j['id']}',
    name: '${j['name'] ?? ''}',
    ids: [for (final i in (j['ids'] as List? ?? const [])) '$i'],
  );
}

/// The people the traveller usually travels with. They fill a trip's party in
/// one tap and carry the children's ages that rates depend on. Also kept: the
/// traveller's own quick fills (named groups of them), and who they said they
/// are travelling with now, which every plan and booking then starts from.
///
/// Stored on the phone. The live app starts with nobody (the traveller adds
/// their own people); design builds start from the sample circle in
/// `sample_travellers.json`.
class TravellersController extends GetxController {
  static const _key = 'luxsav_companions_v1';
  static const _groupsKey = 'luxsav_quick_fills_v1';
  static const _withKey = 'luxsav_travelling_with_v1';

  /// The id the traveller themselves has in a quick fill or a party.
  static const meId = 'me';

  List<Traveller> _companions = [];
  List<QuickFill>? _groups;
  List<String>? _travellingWith;

  static bool get _sample => !TsokaTripService.isLive;

  static Future<TravellersController> init() async {
    final c = TravellersController();
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_key);
    if (saved == null) {
      c._companions = _sample ? List.of(SampleData.companions) : [];
    } else {
      c._companions = [
        for (final raw in saved)
          Traveller.fromJson(jsonDecode(raw) as Map<String, dynamic>),
      ];
    }
    final groups = prefs.getStringList(_groupsKey);
    if (groups != null) {
      c._groups = [
        for (final raw in groups)
          QuickFill.fromJson(jsonDecode(raw) as Map<String, dynamic>),
      ];
    }
    c._travellingWith = prefs.getStringList(_withKey);
    return c;
  }

  /// The account holder: their own name when signed in.
  Traveller get me {
    final account = Get.isRegistered<AccountController>()
        ? Get.find<AccountController>()
        : null;
    final name = account?.signedIn == true ? account!.name.trim() : '';
    if (_sample && name.isEmpty) return SampleData.me;
    return Traveller(
      id: meId,
      name: name,
      relation: 'Me',
      isLead: true,
    );
  }

  List<Traveller> get companions => List.unmodifiable(_companions);

  Traveller? byId(String id) => id == meId || (_sample && id == SampleData.me.id)
      ? me
      : _companions.firstWhereOrNull((c) => c.id == id);

  /// The traveller's quick fills, each with the people in it as they are now,
  /// so an edited or removed person is never stale in a group. Design builds
  /// with none saved show the sample ones.
  List<({String id, String name, List<Traveller> people})> get groups {
    final own =
        _groups ??
        (_sample
            ? [
                for (final (i, g) in SampleData.groups.indexed)
                  QuickFill(
                    id: 'sample$i',
                    name: g.name,
                    ids: [for (final t in g.people) t.id],
                  ),
              ]
            : const <QuickFill>[]);
    return [
      for (final g in own)
        (
          id: g.id,
          name: g.name,
          people: [
            for (final id in g.ids)
              if (byId(id) case final t?) t,
          ],
        ),
    ];
  }

  /// Who they said they are travelling with now, or null when they have not.
  Party? get travellingWith {
    final ids = _travellingWith;
    if (ids == null || ids.isEmpty) return null;
    final people = [
      for (final id in ids)
        if (byId(id) case final t?) t,
    ];
    if (people.isEmpty || !people.any((t) => !t.isChild)) return null;
    return Party(people.take(Party.maxSize).toList());
  }

  Future<void> save(Traveller t) async {
    final i = _companions.indexWhere((c) => c.id == t.id);
    i < 0 ? _companions.add(t) : _companions[i] = t;
    update();
    await _persist();
  }

  Future<void> remove(String id) async {
    _companions.removeWhere((c) => c.id == id);
    update();
    await _persist();
  }

  /// Keeps [ids] as a quick fill called [name] (replacing one of that id).
  Future<void> saveGroup(String name, List<String> ids, {String? id}) async {
    final all = List.of(groupsAsSaved);
    final g = QuickFill(
      id: id ?? 'g${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      ids: ids,
    );
    final i = all.indexWhere((x) => x.id == g.id);
    i < 0 ? all.add(g) : all[i] = g;
    _groups = all;
    update();
    await _persistGroups();
  }

  Future<void> removeGroup(String id) async {
    _groups = [for (final g in groupsAsSaved) if (g.id != id) g];
    update();
    await _persistGroups();
  }

  /// The quick fills as stored (the sample ones become the traveller's own
  /// the first time they change one).
  List<QuickFill> get groupsAsSaved => [
    for (final g in groups)
      QuickFill(id: g.id, name: g.name, ids: [for (final t in g.people) t.id]),
  ];

  /// Remembers who they are travelling with, so the next plan or booking
  /// starts from them. Strangers typed into a party (no saved companion) are
  /// counted but not remembered by name.
  Future<void> travelWith(Party party) async {
    final ids = [
      for (final t in party.travellers)
        if (t.id == meId || t.isLead || byId(t.id) != null)
          t.isLead ? meId : t.id,
    ];
    _travellingWith = ids.isEmpty ? null : ids;
    update();
    final prefs = await SharedPreferences.getInstance();
    ids.isEmpty
        ? await prefs.remove(_withKey)
        : await prefs.setStringList(_withKey, ids);
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [
      for (final c in _companions) jsonEncode(c.toJson()),
    ]);
  }

  Future<void> _persistGroups() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_groupsKey, [
      for (final g in _groups ?? const <QuickFill>[]) jsonEncode(g.toJson()),
    ]);
  }

  /// Forgets the traveller's people, quick fills and party, as after a fresh
  /// install (used when an account is deleted).
  Future<void> clearAll() async {
    _companions = _sample ? List.of(SampleData.companions) : [];
    _groups = null;
    _travellingWith = null;
    update();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.remove(_groupsKey);
    await prefs.remove(_withKey);
  }
}
