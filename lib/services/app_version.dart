import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Whether this version must be updated before it can be used.
@immutable
class UpdateNeed {
  const UpdateNeed({this.required = false, this.store});

  final bool required;

  /// The store page for this phone, when luxsav.com names one.
  final String? store;
}

/// Asks luxsav.com which app versions it still serves. LuxSav raises the
/// minimum (LUXSAV_APP_MIN_VERSION) only when an old version would book or
/// pay wrongly; then that version shows a page asking to update instead of
/// failing. Without a connection nothing changes.
class AppVersion {
  AppVersion._();

  static final need = ValueNotifier<UpdateNeed>(const UpdateNeed());

  static DateTime? _checked;

  /// Checks at most every 30 minutes.
  static Future<void> check() async {
    if (!TsokaTripService.isLive) return;
    final now = DateTime.now();
    if (_checked != null && now.difference(_checked!).inMinutes < 30) return;
    _checked = now;
    try {
      final info = await CustomerApi.appConfig();
      final mine = (await PackageInfo.fromPlatform()).version;
      need.value = UpdateNeed(
        required: isOlder(mine, info.minVersion),
        store: Platform.isIOS ? info.iosStore : info.androidStore,
      );
    } catch (_) {
      _checked = null; // try again when the connection is back
    }
  }

  /// Whether version [a] ("3.0.0") is older than [b]; parts compare as
  /// numbers, and anything that is not a number counts as 0.
  static bool isOlder(String a, String b) {
    List<int> parts(String v) => [
      for (final p in v.split('+').first.split('.')) int.tryParse(p) ?? 0,
    ];
    final x = parts(a), y = parts(b);
    for (var i = 0; i < 3; i++) {
      final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
      if (p != q) return p < q;
    }
    return false;
  }
}
