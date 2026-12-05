import 'package:flutter/widgets.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asks for a store rating at a good moment only: right after the traveller
/// gave their trip four or five stars (never on top of another prompt, such
/// as the notifications one after booking), never in their first days with
/// the app, at most every four months and three times in
/// all. The store's own sheet is used (Apple and Google also limit how often
/// it shows), so it is never a nag that leaves the app.
class ReviewPrompt {
  ReviewPrompt._();

  static const _first = 'review_prompt_first_seen';
  static const _last = 'review_prompt_last_asked';
  static const _count = 'review_prompt_count';

  /// Off in widget tests, which have no store.
  static bool get enabled => !WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  /// Notes the first launch, so a new traveller is not asked straight away.
  static Future<void> noteLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_first)) {
      await prefs.setInt(_first, DateTime.now().millisecondsSinceEpoch);
    }
  }

  /// A good moment happened: maybe ask.
  static Future<void> goodMoment() async {
    if (!enabled) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      DateTime at(String k) =>
          DateTime.fromMillisecondsSinceEpoch(prefs.getInt(k) ?? 0);
      final first = prefs.getInt(_first);
      if (first == null || now.difference(at(_first)).inDays < 3) return;
      if ((prefs.getInt(_count) ?? 0) >= 3) return;
      if (now.difference(at(_last)).inDays < 120) return;

      final review = InAppReview.instance;
      if (!await review.isAvailable()) return;
      await prefs.setInt(_last, now.millisecondsSinceEpoch);
      await prefs.setInt(_count, (prefs.getInt(_count) ?? 0) + 1);
      await review.requestReview();
    } catch (_) {
      // A rating prompt is never worth an error.
    }
  }
}
