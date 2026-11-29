import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';

/// Google Analytics for the app (Firebase project "luxsavcom", app id com.tsoka), in the same
/// Analytics property as luxsav.com.
///
/// It records which screens are opened, nothing typed and no guest details. If Firebase cannot start
/// (no network, a build without the config files) the app carries on without analytics.
class AnalyticsService {
  AnalyticsService._();

  static FirebaseAnalytics? _fa;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      _fa = FirebaseAnalytics.instance;
      await _fa!.setAnalyticsCollectionEnabled(true);
    } catch (e) {
      _fa = null;
      debugPrint('analytics: $e');
    }
  }

  /// Sends a screen view each time a screen is opened. Empty when analytics did not start.
  static List<NavigatorObserver> get observers {
    final fa = _fa;
    return fa == null ? const [] : [FirebaseAnalyticsObserver(analytics: fa)];
  }
}
