import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Crash reports from travellers' phones, to Firebase Crashlytics in LuxSav's
/// own Firebase project ("luxsavcom", the one analytics and push use), so a
/// crash in the store build is seen and fixed. Store (release) builds only;
/// no names, emails or bookings are attached, only the stack and the device.
///
/// Called after Firebase has started. Works alongside Sentry when a build
/// also passes a SENTRY_DSN: both get every error.
class CrashReports {
  CrashReports._();

  static Future<void> start() async {
    if (Firebase.apps.isEmpty) return; // Firebase did not start: nothing to do
    try {
      final c = FirebaseCrashlytics.instance;
      await c.setCrashlyticsCollectionEnabled(kReleaseMode);
      if (!kReleaseMode) return;

      final flutterBefore = FlutterError.onError;
      FlutterError.onError = (details) {
        c.recordFlutterFatalError(details);
        flutterBefore?.call(details);
      };
      final platformBefore = PlatformDispatcher.instance.onError;
      PlatformDispatcher.instance.onError = (error, stack) {
        c.recordError(error, stack, fatal: true);
        return platformBefore?.call(error, stack) ?? true;
      };
    } catch (e) {
      debugPrint('crash reports: $e');
    }
  }
}
