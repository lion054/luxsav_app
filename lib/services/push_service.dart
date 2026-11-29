import 'package:luxsav_companion/services/payment_sync.dart';
import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/services/customer_api.dart';

/// LuxSav's notifications about the traveller's own bookings: payment
/// received, the evening before, a pick-up coming up, checked in, how was it.
/// They are sent by Tanova with LuxSav's own Firebase project.
///
/// * Permission is asked after the first booking, never at first launch.
/// * The phone is registered with the traveller's account, and removed when
///   they sign out.
/// * Every notification also lands in the in-app inbox; tapping one opens
///   what it is about.
class PushService {
  PushService._();

  static bool _started = false;
  static String? _token;

  /// What to open when a notification is tapped: set by the app shell.
  static void Function(Map<String, dynamic> data)? onOpen;

  static FirebaseMessaging? get _fm {
    try {
      return FirebaseMessaging.instance;
    } catch (_) {
      return null; // Firebase did not start (no config in this build).
    }
  }

  /// Listens for notifications. Called once at start-up, after Firebase.
  static Future<void> start() async {
    if (_started || kIsWeb) return;
    final fm = _fm;
    if (fm == null) return;
    _started = true;
    try {
      FirebaseMessaging.onMessage.listen(_inbox);
      FirebaseMessaging.onMessageOpenedApp.listen((m) {
        _inbox(m);
        onOpen?.call(m.data);
      });
      final first = await fm.getInitialMessage();
      if (first != null) {
        _inbox(first);
        // After the first frame, so the shell can navigate.
        scheduleMicrotask(() => onOpen?.call(first.data));
      }
    } catch (e) {
      debugPrint('push: $e');
    }
  }

  /// After a booking: asks once, then registers this phone with the account.
  static Future<void> askAndRegister(String accountToken) async {
    final fm = _fm;
    if (fm == null || kIsWeb) return;
    try {
      final s = await fm.requestPermission();
      if (s.authorizationStatus == AuthorizationStatus.denied) return;
      await register(accountToken);
    } catch (e) {
      debugPrint('push: $e');
    }
  }

  /// Registers this phone if notifications are already allowed (on sign-in).
  static Future<void> register(String accountToken) async {
    final fm = _fm;
    if (fm == null || kIsWeb) return;
    try {
      final s = await fm.getNotificationSettings();
      if (s.authorizationStatus != AuthorizationStatus.authorized &&
          s.authorizationStatus != AuthorizationStatus.provisional) {
        return;
      }
      // The registration token Tanova's sender targets (FCM HTTP v1
      // `message.token`). firebase_messaging 17 offers register()/onRegistered
      // with installation ids for its newer direct send; move to it together
      // with the portal's sender (Modules\Vendor\Services\GuestPush).
      // ignore: deprecated_member_use
      final token = await fm.getToken();
      if (token == null) return;
      _token = token;
      await CustomerApi.registerDevice(
        accountToken,
        token,
        platform: defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
      );
      // ignore: deprecated_member_use
      fm.onTokenRefresh.listen((t) {
        _token = t;
        CustomerApi.registerDevice(accountToken, t).ignore();
      });
    } catch (e) {
      debugPrint('push: $e');
    }
  }

  /// Signing out: this phone stops receiving the account's notifications.
  static Future<void> forget(String accountToken) async {
    final t = _token;
    if (t == null) return;
    try {
      await CustomerApi.forgetDevice(accountToken, t);
    } catch (_) {
      // The portal forgets a token Firebase reports gone anyway.
    }
    _token = null;
  }

  static void _inbox(RemoteMessage m) {
    // A payment confirmed by LuxSav (a bank transfer, say) turns its trip booked.
    unawaited(PaymentSync.now());
    final n = m.notification;
    if (n == null || !Get.isRegistered<NotificationsController>()) return;
    NotificationsController.find().fromPush(
      id: m.messageId ?? '${m.data['kind']}:${m.data['code']}',
      kind: '${m.data['kind'] ?? ''}',
      title: n.title ?? '',
      body: n.body ?? '',
    );
  }
}
