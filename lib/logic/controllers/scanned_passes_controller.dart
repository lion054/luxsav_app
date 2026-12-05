import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A ticket the traveller added by scanning it: a flight's boarding pass, a
/// park entry, a train seat. Its barcode is kept exactly as read (the same
/// symbology and value), so the wallet shows a code the gate can scan.
class ScannedPass {
  const ScannedPass({
    required this.id,
    required this.title,
    required this.value,
    required this.format,
    required this.added,
  });

  final String id;
  final String title;

  /// What the barcode holds, as read.
  final String value;

  /// The symbology, by name: qrCode, code128, pdf417, aztec, ean13…
  final String format;
  final DateTime added;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'value': value,
    'format': format,
    'added': added.toIso8601String(),
  };

  factory ScannedPass.fromJson(Map<String, dynamic> j) => ScannedPass(
    id: '${j['id']}',
    title: '${j['title'] ?? ''}',
    value: '${j['value'] ?? ''}',
    format: '${j['format'] ?? 'qrCode'}',
    added: DateTime.tryParse('${j['added']}') ?? DateTime.now(),
  );
}

/// The tickets the traveller scanned in, kept on the phone only (they are not
/// LuxSav's to know), newest first.
class ScannedPassesController extends GetxController {
  static const _key = 'luxsav_scanned_passes_v1';

  List<ScannedPass> _passes = [];
  bool _loaded = false;

  List<ScannedPass> get passes => List.unmodifiable(_passes);

  static ScannedPassesController find() =>
      Get.isRegistered<ScannedPassesController>()
      ? Get.find<ScannedPassesController>()
      : Get.put(ScannedPassesController(), permanent: true);

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final saved = (await SharedPreferences.getInstance()).getStringList(_key);
      _passes = [
        for (final raw in saved ?? const <String>[])
          ScannedPass.fromJson(jsonDecode(raw) as Map<String, dynamic>),
      ];
    } catch (_) {
      _passes = [];
    }
    update();
  }

  /// The pass already holding [value], if it was scanned before.
  ScannedPass? byValue(String value) =>
      _passes.firstWhereOrNull((p) => p.value == value);

  Future<ScannedPass> add({
    required String title,
    required String value,
    required String format,
  }) async {
    final existing = byValue(value);
    if (existing != null) return existing;
    final p = ScannedPass(
      id: 'p${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      value: value,
      format: format,
      added: DateTime.now(),
    );
    _passes = [p, ..._passes];
    update();
    await _persist();
    return p;
  }

  Future<void> rename(String id, String title) async {
    _passes = [
      for (final p in _passes)
        p.id == id
            ? ScannedPass(
                id: p.id,
                title: title.trim(),
                value: p.value,
                format: p.format,
                added: p.added,
              )
            : p,
    ];
    update();
    await _persist();
  }

  Future<void> remove(String id) async {
    _passes = [
      for (final p in _passes)
        if (p.id != id) p,
    ];
    update();
    await _persist();
  }

  /// Forgets them all (the account was deleted).
  Future<void> clear() async {
    _passes = [];
    update();
    await (await SharedPreferences.getInstance()).remove(_key);
  }

  Future<void> _persist() async {
    await (await SharedPreferences.getInstance()).setStringList(_key, [
      for (final p in _passes) jsonEncode(p.toJson()),
    ]);
  }
}
