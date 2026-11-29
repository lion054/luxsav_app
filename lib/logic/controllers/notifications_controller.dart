import 'dart:convert';

import 'package:get/get.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum NotificationKind { booking, trip, pickup, tanova, occasion }

/// One thing the app told the traveller: a booking confirmed, a trip coming up,
/// a pickup to be ready for.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    this.planId,
    this.read = false,
  });

  /// Stable, so the same event is never added twice.
  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime at;

  /// The trip it is about, to open when tapped.
  final String? planId;
  final bool read;

  AppNotification markRead() => AppNotification(
    id: id,
    kind: kind,
    title: title,
    body: body,
    at: at,
    planId: planId,
    read: true,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'body': body,
    'at': at.toIso8601String(),
    if (planId != null) 'plan': planId,
    'read': read,
  };

  static AppNotification? fromJson(Map<String, dynamic> j) {
    try {
      return AppNotification(
        id: j['id'],
        kind: NotificationKind.values.byName(j['kind']),
        title: j['title'],
        body: j['body'],
        at: DateTime.parse(j['at']),
        planId: j['plan'],
        read: j['read'] ?? false,
      );
    } catch (_) {
      return null;
    }
  }
}

/// The notification inbox. Notifications come from what happens in the app:
/// a trip is booked, a booked trip is close, the first launch. Push
/// notifications from LuxSav's servers land here too once they exist. Kept on
/// the phone.
class NotificationsController extends GetxController {
  NotificationsController([SharedPreferences? prefs]) : _prefs = prefs;

  static const _key = 'luxsav_notifications_v1';
  static const _max = 60;

  SharedPreferences? _prefs;
  final List<AppNotification> _items = [];

  static Future<NotificationsController> init() async {
    final prefs = await SharedPreferences.getInstance();
    final c = NotificationsController(prefs);
    for (final raw in prefs.getStringList(_key) ?? const <String>[]) {
      try {
        final n = AppNotification.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        if (n != null) c._items.add(n);
      } catch (_) {
        // A notification saved by an older build: skip it.
      }
    }
    return c;
  }

  /// The controller, created on first use when the app hasn't registered one
  /// (a test, a screen opened on its own).
  static NotificationsController find() =>
      Get.isRegistered<NotificationsController>()
      ? Get.find<NotificationsController>()
      : Get.put(NotificationsController(), permanent: true);

  /// Newest first.
  List<AppNotification> get items => List.unmodifiable(_items);

  int get unread => _items.where((n) => !n.read).length;

  bool has(String id) => _items.any((n) => n.id == id);

  Future<void> add(AppNotification n) async {
    if (has(n.id)) return;
    _items
      ..add(n)
      ..sort((a, b) => b.at.compareTo(a.at));
    if (_items.length > _max) _items.removeRange(_max, _items.length);
    update();
    await _save();
  }

  Future<void> markRead(String id) async {
    final i = _items.indexWhere((n) => n.id == id);
    if (i < 0 || _items[i].read) return;
    _items[i] = _items[i].markRead();
    update();
    await _save();
  }

  Future<void> markAllRead() async {
    if (unread == 0) return;
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].markRead();
    }
    update();
    await _save();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((n) => n.id == id);
    update();
    await _save();
  }

  Future<void> clear() async {
    _items.clear();
    update();
    await _save();
  }

  Future<void> _save() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [
      for (final n in _items) jsonEncode(n.toJson()),
    ]);
  }

  /// A booking was confirmed.
  /// A notification LuxSav sent (through Tanova), kept in the inbox too.
  Future<void> fromPush({
    required String id,
    required String kind,
    required String title,
    required String body,
  }) => add(
    AppNotification(
      id: 'push:$id',
      kind: switch (kind) {
        'trip' => NotificationKind.pickup,
        'review' => NotificationKind.trip,
        _ => NotificationKind.booking,
      },
      title: title,
      body: body,
      at: DateTime.now(),
    ),
  );

  Future<void> bookingConfirmed(TripPlan plan, String reference) => add(
    AppNotification(
      id: 'booking:${plan.id}:$reference',
      kind: NotificationKind.booking,
      title: Loc.alized.notif_booking_title,
      body: Loc.alized.notif_booking_body(plan.title, reference),
      at: DateTime.now(),
      planId: plan.id,
    ),
  );

  /// Adds the reminders that are due for [plans]: a booked trip that starts
  /// within a week, and the morning of a trip day. Each is added once.
  Future<void> syncTrips(List<TripPlan> plans, {DateTime? now}) async {
    final today = now ?? DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    for (final p in plans) {
      if (p.status != PlanStatus.booked) continue;
      final start = DateTime(
        p.startDate.year,
        p.startDate.month,
        p.startDate.day,
      );
      final away = start.difference(day).inDays;
      if (away == 0) {
        await add(
          AppNotification(
            id: 'today:${p.id}',
            kind: NotificationKind.pickup,
            title: Loc.alized.notif_today_title(p.destination.name),
            body: Loc.alized.notif_today_body,
            at: today,
            planId: p.id,
          ),
        );
      } else if (away > 0 && away <= 7) {
        await add(
          AppNotification(
            id: 'soon:${p.id}',
            kind: NotificationKind.trip,
            title: Loc.alized.notif_soon_title(p.destination.name, away),
            body: Loc.alized.notif_soon_body,
            at: today,
            planId: p.id,
          ),
        );
      }
      for (final (traveller, date) in p.birthdaysDuring) {
        await add(
          AppNotification(
            id: 'birthday:${p.id}:${traveller.id}',
            kind: NotificationKind.occasion,
            title: Loc.alized.notif_birthday_title(traveller.firstName),
            body: Loc.alized.notif_birthday_body(
              PlanTexts.date(date),
              p.destination.name,
            ),
            at: today,
            planId: p.id,
          ),
        );
      }
    }
  }

  /// A public holiday or festival is coming up wherever the traveller is
  /// right now. One notification per occasion per date — asking again for the
  /// same one does nothing.
  Future<void> occasionNear(
    String occasionName,
    String countryName,
    DateTime date,
  ) => add(
    AppNotification(
      id: 'occasion:$countryName:${date.year}-${date.month}-${date.day}',
      kind: NotificationKind.occasion,
      title: Loc.alized.notif_occasion_title(occasionName),
      body: Loc.alized.notif_occasion_body(countryName, PlanTexts.date(date)),
      at: DateTime.now(),
    ),
  );

  /// The first thing in a new inbox.
  Future<void> welcome() => add(
    AppNotification(
      id: 'welcome',
      kind: NotificationKind.tanova,
      title: Loc.alized.notif_welcome_title,
      body: Loc.alized.notif_welcome_body,
      at: DateTime.now(),
    ),
  );
}
