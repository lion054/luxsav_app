import 'package:luxsav_companion/services/payment_sync.dart';
import 'dart:convert';

import 'dart:async';
import 'package:luxsav_companion/services/push_service.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/logic/controllers/live_wallet_controller.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/scanned_passes_controller.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/services/auth_service.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/social_sign_in.dart';
import 'package:luxsav_companion/services/token_store.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:luxsav_companion/services/auth_service.dart' show SignInMethod;

/// What the traveller told us in the quick "make it yours" questions. It
/// seeds Tanova's defaults (who is coming, the pace) and what Today shows first.
class TravelProfile {
  const TravelProfile({this.group, this.interests = const {}, this.pace});

  /// solo · couple · family · friends
  final String? group;

  /// safari · adventure · beach · culture · food · relaxing
  final Set<String> interests;

  /// relaxed · balanced · packed
  final String? pace;

  bool get isEmpty => group == null && interests.isEmpty && pace == null;

  Map<String, dynamic> toJson() => {
    if (group != null) 'group': group,
    'interests': interests.toList(),
    if (pace != null) 'pace': pace,
  };

  factory TravelProfile.fromJson(Map<String, dynamic> j) => TravelProfile(
    group: j['group'] as String?,
    interests: {for (final i in (j['interests'] as List? ?? const [])) '$i'},
    pace: j['pace'] as String?,
  );
}

/// Who is signed in, and the first-run state. Kept on the phone, so a
/// traveller stays signed in across launches and returning users skip
/// onboarding. Against the portal, signing in makes a real account there
/// (see [CustomerApi]) and the phone keeps its token in secure storage; in a
/// design build there is no server and [AuthService] is a mock.
class AccountController extends GetxController {
  static const _sessionKey = 'luxsav_session_v1';
  static const _onboardingKey = 'luxsav_onboarding_done_v1';
  static const _profileKey = 'luxsav_profile_v1';
  static const _askedKey = 'luxsav_notifications_asked_v1';

  bool signedIn = false;

  /// The portal's token for this traveller; null in a design build.
  String? token;
  String first = '';
  String last = '';
  String contact = '';
  String phone = '';
  SignInMethod? method;
  bool marketing = false;
  bool biometrics = false;
  bool passkey = false;

  /// Set once the traveller has been through (or skipped) the welcome screens.
  bool onboardingDone = false;
  bool notificationsAsked = false;
  TravelProfile profile = const TravelProfile();

  String get name => '$first $last'.trim();

  /// [party] with the signed-in traveller as its first traveller, by name:
  /// whoever has the account is always on the booking. Unchanged when no one
  /// is signed in (booking asks them to sign in first).
  static Party withAccountLead(Party party) {
    if (!Get.isRegistered<AccountController>()) return party;
    final a = Get.find<AccountController>();
    return a.signedIn ? party.withLead(a.name) : party;
  }

  String get initials {
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  static Future<AccountController> init() async {
    final c = AccountController();
    final prefs = await SharedPreferences.getInstance();
    c.onboardingDone = prefs.getBool(_onboardingKey) ?? false;
    c.notificationsAsked = prefs.getBool(_askedKey) ?? false;
    final profile = prefs.getString(_profileKey);
    if (profile != null) {
      c.profile = TravelProfile.fromJson(
        jsonDecode(profile) as Map<String, dynamic>,
      );
    }
    final session = prefs.getString(_sessionKey);
    // Against the portal a session is only real with its token. A copy of the
    // details without one (or a token that can't be read) is signed out.
    if (TsokaTripService.isLive) {
      c.token = await TokenStore.current.read();
    }
    if (session != null && (!TsokaTripService.isLive || c.token != null)) {
      try {
        final s = jsonDecode(session) as Map<String, dynamic>;
        c.signedIn = true;
        c.first = s['first'] ?? '';
        c.last = s['last'] ?? '';
        c.contact = s['contact'] ?? '';
        c.method = SignInMethod.values.byName(s['method'] ?? 'phoneOrEmail');
        c.marketing = s['marketing'] ?? false;
        c.biometrics = s['biometrics'] ?? false;
        c.passkey = s['passkey'] ?? false;
      } catch (_) {
        // A session from an older build that no longer reads: start signed out.
      }
    }
    if (TsokaTripService.isLive && !c.signedIn && session != null) {
      await prefs.remove(_sessionKey);
    }
    // Check the details still hold, without holding up the launch.
    if (c.signedIn && c.token != null) c.refreshProfile();
    return c;
  }

  /// Reads the account again from the portal: a name changed elsewhere shows
  /// here, and a token the portal no longer accepts signs the traveller out.
  /// Silent when there is no connection.
  Future<void> refreshProfile() async {
    final t = token;
    if (t == null) return;
    try {
      final p = await CustomerApi.me(t);
      first = p.first;
      last = p.last;
      contact = p.email;
      phone = p.phone;
      await _save();
    } on CustomerApiException catch (e) {
      if (e.isSignedOut) await signOut();
    } catch (_) {}
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, onboardingDone);
    await prefs.setBool(_askedKey, notificationsAsked);
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    if (signedIn) {
      await prefs.setString(
        _sessionKey,
        jsonEncode({
          'first': first,
          'last': last,
          'contact': contact,
          'method': (method ?? SignInMethod.phoneOrEmail).name,
          'marketing': marketing,
          'biometrics': biometrics,
          'passkey': passkey,
        }),
      );
    } else {
      await prefs.remove(_sessionKey);
    }
  }

  Future<void> _save() {
    update();
    return _persist();
  }

  Future<void> completeSignIn({
    required SignInMethod via,
    required String contact,
    String? name,
    bool marketing = false,
  }) {
    method = via;
    this.contact = contact;
    final parts = (name ?? '').trim().split(RegExp(r'\s+'));
    first = parts.first;
    last = parts.skip(1).join(' ');
    this.marketing = marketing;
    passkey = via == SignInMethod.passkey;
    signedIn = true;
    onboardingDone = true;
    return _save();
  }

  /// Signs in with what the portal gave back after a sign-in or sign-up.
  Future<void> startSession(
    CustomerSession s, {
    SignInMethod via = SignInMethod.phoneOrEmail,
  }) async {
    token = s.token;
    await TokenStore.current.write(s.token);
    first = s.profile.first;
    last = s.profile.last;
    contact = s.profile.email;
    phone = s.profile.phone;
    method = via;
    signedIn = true;
    onboardingDone = true;
    await _save();
    // Booking news reaches this phone if notifications are already allowed.
    unawaited(PushService.register(s.token));
    // Trips waiting for their payment catch up on this phone.
    unawaited(PaymentSync.now());
    // What they hearted on this phone joins what their account already has.
    if (Get.isRegistered<SavedController>()) {
      unawaited(Get.find<SavedController>().attach(s.token));
    }
    // So are the people they travel with, so a new phone has them back.
    if (Get.isRegistered<TravellersController>()) {
      unawaited(Get.find<TravellersController>().attach(s.token));
    }
    // A #LuxuryClub bought on this phone joins the account, and one joined
    // on another phone counts here.
    unawaited(LuxuryClubController.maybe?.attach(s.token));
  }

  Future<void> signOut() async {
    final t = token;
    if (t != null) await PushService.forget(t);
    signedIn = false;
    token = null;
    first = last = contact = phone = '';
    method = null;
    biometrics = passkey = marketing = false;
    // Only an account made on the portal has a token to forget.
    if (t != null) await TokenStore.current.clear();
    // Their tickets leave the phone with them.
    if (Get.isRegistered<LiveWalletController>()) {
      await Get.find<LiveWalletController>().clear();
    }
    // Their saved places stay with the account, not on a phone they left.
    if (t != null && Get.isRegistered<SavedController>()) {
      await Get.find<SavedController>().detach();
    }
    if (t != null && Get.isRegistered<TravellersController>()) {
      await Get.find<TravellersController>().detach();
    }
    LuxuryClubController.maybe?.detach();
    unawaited(SocialSignIn.signOut());
    await _save();
    // Tell the portal too, so the token stops working; the phone is already
    // signed out whether or not that reaches it.
    if (t != null) {
      try {
        await CustomerApi.logout(t);
      } catch (_) {}
    }
  }

  Future<void> updateName(String first, String last) async {
    final t = token;
    if (t != null) {
      // The portal first: a name the portal refused must not show as saved.
      final p = await CustomerApi.updateProfile(
        t,
        first: first.trim(),
        last: last.trim(),
      );
      this.first = p.first;
      this.last = p.last;
      return _save();
    }
    this.first = first.trim();
    this.last = last.trim();
    return _save();
  }

  Future<void> setBiometrics(bool on) {
    biometrics = on;
    return _save();
  }

  Future<void> setPasskey(bool on) {
    passkey = on;
    return _save();
  }

  Future<void> setMarketing(bool on) {
    marketing = on;
    return _save();
  }

  Future<void> finishOnboarding({TravelProfile? profile}) {
    onboardingDone = true;
    if (profile != null) this.profile = profile;
    return _save();
  }

  Future<void> markNotificationsAsked() {
    notificationsAsked = true;
    return _save();
  }

  /// Deletes the account and everything kept on this phone: the session,
  /// profile, companions, saved places and the traveller's own trips. The app
  /// then starts again from the welcome screen, as after a fresh install.
  ///
  /// Against the portal the account is deleted there first, which needs the
  /// password; that throws a [CustomerApiException] if it is refused, and
  /// nothing is deleted on the phone.
  Future<void> deleteAccount({String? password}) async {
    final t = token;
    if (t != null) {
      await CustomerApi.deleteAccount(t, password ?? '');
      unawaited(SocialSignIn.signOut());
    }
    if (t != null) await TokenStore.current.clear();
    token = null;
    signedIn = false;
    first = last = contact = phone = '';
    method = null;
    biometrics = passkey = marketing = false;
    onboardingDone = false;
    notificationsAsked = false;
    profile = const TravelProfile();

    final prefs = await SharedPreferences.getInstance();
    for (final key in [_sessionKey, _onboardingKey, _profileKey, _askedKey]) {
      await prefs.remove(key);
    }
    if (Get.isRegistered<SavedController>()) {
      await Get.find<SavedController>().clearAll();
    }
    if (Get.isRegistered<TravellersController>()) {
      await Get.find<TravellersController>().clearAll();
    }
    if (Get.isRegistered<PlansController>()) {
      await Get.find<PlansController>().clearAll();
    }
    await ScannedPassesController.find().clear();
    if (Get.isRegistered<NotificationsController>()) {
      await Get.find<NotificationsController>().clear();
    }
    update();
  }
}
