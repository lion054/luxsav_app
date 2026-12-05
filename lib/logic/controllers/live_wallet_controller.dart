import 'dart:convert';

import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/voucher.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The traveller's real tickets: one voucher per paid Tanova booking, whose
/// QR is that booking's own code (what LuxSav's team scans at check-in).
///
/// The last list is kept on the phone, so the wallet opens with no signal at
/// a gate or a lodge; it is refreshed from the portal whenever possible.
class LiveWalletController extends GetxController {
  static const _key = 'luxsav_live_wallet_v1';

  List<PortalBooking> _bookings = const [];
  bool loaded = false;
  bool refreshing = false;

  /// Tickets still to use (from yesterday on), soonest first.
  List<Voucher> get vouchers {
    final today = DateTime.now();
    final from = DateTime(today.year, today.month, today.day - 1);
    final out = [
      for (final b in _bookings)
        if (b.voucher != null &&
            b.status != BookingStatus.cancelled &&
            !(b.endDate ?? b.startDate ?? today).isBefore(from))
          Voucher.fromBooking(b),
    ]..sort((a, b) => (a.at ?? today).compareTo(b.at ?? today));
    return out;
  }

  static LiveWalletController find() => Get.isRegistered<LiveWalletController>()
      ? Get.find<LiveWalletController>()
      : Get.put(LiveWalletController(), permanent: true);

  /// The saved list, at once.
  Future<void> load() async {
    if (loaded) return;
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      if (saved != null) {
        _bookings = [
          for (final j in jsonDecode(saved) as List)
            PortalBooking.fromJson(Map<String, dynamic>.from(j as Map)),
        ];
      }
    } catch (_) {
      // A damaged copy is replaced on the next refresh.
    }
    loaded = true;
    update();
  }

  /// The portal's list; the saved one stays when it cannot be reached.
  Future<void> fetch(String token) async {
    refreshing = true;
    update();
    try {
      final list = await CustomerApi.bookings(token);
      _bookings = list;
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode([for (final b in list) b.raw]),
      );
    } on CustomerApiException {
      // Offline: keep what we have.
    } finally {
      refreshing = false;
      loaded = true;
      update();
    }
  }

  /// The ticket whose code is [code] (as a gate scans it), if it is one of
  /// the traveller's.
  Voucher? byCode(String code) {
    final raw = code.trim();
    final c = raw.toUpperCase();
    final ref = ticketRefOf(raw);
    String bare(String s) => s.replaceAll('-', '').toUpperCase();
    for (final b in _bookings) {
      final v = b.voucher;
      if (v == null) continue;
      if (v.code.toUpperCase() == c ||
          (v.ticketUrl != null && v.ticketUrl == raw) ||
          (v.ref != null && bare(v.ref!) == bare(ref ?? raw))) {
        return Voucher.fromBooking(b);
      }
    }
    return null;
  }

  /// The booking a scanned text names: the short reference in a ticket's
  /// link (".../t/KDR4821/x7Qe2xLp9a"), a bare reference ("KDR-4821"), or
  /// null when it is neither (then it may still be a long booking code).
  static String? ticketRefOf(String text) {
    final link = RegExp(
      r'/t/([A-Za-z]{3}-?[0-9]{4}|[a-fA-F0-9]{32})/[A-Za-z0-9]{10}',
    ).firstMatch(text);
    if (link != null) return link[1];
    final ref = RegExp(r'^[A-Za-z]{3}-?[0-9]{4}$').firstMatch(text.trim());
    return ref?[0];
  }

  /// Takes in one booking read from the portal (found by its code), so its
  /// ticket shows at once, before the next refresh.
  Future<void> adopt(PortalBooking booking) async {
    _bookings = [
      booking,
      for (final b in _bookings)
        if (b.code != booking.code) b,
    ];
    update();
    await (await SharedPreferences.getInstance()).setString(
      _key,
      jsonEncode([for (final b in _bookings) b.raw]),
    );
  }

  /// Forgets everything (signed out).
  Future<void> clear() async {
    _bookings = const [];
    await (await SharedPreferences.getInstance()).remove(_key);
    update();
  }

  /// The ticket for a planned stop: the paid booking of that listing on that
  /// day, or null.
  Voucher? forService(ServiceItem s, DateTime day) {
    final id = RegExp(r'-(\d+)$').firstMatch(s.id)?.group(1);
    if (id == null) return null;
    for (final b in _bookings) {
      final d = b.startDate;
      if (b.voucher == null || d == null || b.serviceId != int.parse(id)) {
        continue;
      }
      if (d.year == day.year && d.month == day.month && d.day == day.day) {
        return Voucher.fromBooking(b);
      }
    }
    return null;
  }
}
