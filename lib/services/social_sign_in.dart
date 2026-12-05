import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:luxsav_companion/config/app_config.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// One-tap sign-in with Google or Apple. The phone asks the provider for an
/// ID token and luxsav.com (the portal behind it) checks it, so the app never
/// sees a password and the server never trusts the phone's word.
///
/// A button only shows when it can work end to end: LuxSav has set up the
/// provider on the portal (Integrations > App sign-in), and this build has
/// what the provider needs (Google's client ids; Apple on iOS).
class SocialSignIn {
  SocialSignIn._();

  static Set<String>? _offered;
  static bool _googleReady = false;

  /// The providers to show, best first: Apple on iPhones (Apple asks for it
  /// to be offered at least as prominently as Google), then Google.
  static Future<List<String>> providers() async {
    if (!TsokaTripService.isLive || kIsWeb) return const [];
    try {
      _offered ??= await CustomerApi.signInOptions();
    } catch (_) {
      return const [];
    }
    final out = <String>[];
    if (_offered!.contains('apple') &&
        Platform.isIOS &&
        await SignInWithApple.isAvailable()) {
      out.add('apple');
    }
    if (_offered!.contains('google') && _googleConfigured) out.add('google');
    return out;
  }

  static bool get _googleConfigured =>
      AppConfig.googleServerClientId.isNotEmpty &&
      (!Platform.isIOS || AppConfig.googleIosClientId.isNotEmpty);

  /// Signs in with [provider]. Null when the traveller closed the provider's
  /// sheet; throws [CustomerApiException] when LuxSav refused the sign-in.
  static Future<CustomerSession?> signIn(String provider) =>
      provider == 'apple' ? _apple() : _google();

  static Future<CustomerSession?> _google() async {
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      await google.initialize(
        clientId: Platform.isIOS ? AppConfig.googleIosClientId : null,
        serverClientId: AppConfig.googleServerClientId,
      );
      _googleReady = true;
    }
    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw const CustomerApiException(
        'google_failed',
        'Google sign-in did not work on this phone. Try email or phone instead.',
      );
    }
    final token = account.authentication.idToken;
    if (token == null) {
      throw const CustomerApiException(
        'google_failed',
        'Google did not confirm your account. Please try again.',
      );
    }
    final parts = (account.displayName ?? '').trim().split(RegExp(r'\s+'));
    return CustomerApi.social(
      'google',
      token,
      first: parts.isEmpty ? null : parts.first,
      last: parts.length > 1 ? parts.skip(1).join(' ') : null,
    );
  }

  static Future<CustomerSession?> _apple() async {
    final AuthorizationCredentialAppleID cred;
    try {
      cred = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      throw const CustomerApiException(
        'apple_failed',
        'Apple sign-in did not work. Try email or phone instead.',
      );
    }
    final token = cred.identityToken;
    if (token == null) {
      throw const CustomerApiException(
        'apple_failed',
        'Apple did not confirm your account. Please try again.',
      );
    }
    return CustomerApi.social(
      'apple',
      token,
      first: cred.givenName,
      last: cred.familyName,
    );
  }

  /// Forgets the Google account on this phone, so the next sign-in can pick
  /// another one. Apple keeps no session in the app.
  static Future<void> signOut() async {
    if (!_googleReady) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
