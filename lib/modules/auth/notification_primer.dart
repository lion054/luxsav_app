import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// Asks about notifications once, at the moment they make sense (a trip has
/// just been booked), with the reason, instead of a bare system prompt at
/// launch. In the template the answer is only remembered; a live build would
/// follow "Allow" with the system permission request.
class NotificationPrimer {
  NotificationPrimer._();

  static Future<void> maybeAsk(BuildContext context) async {
    if (!Get.isRegistered<AccountController>()) return;
    final account = Get.find<AccountController>();
    if (account.notificationsAsked) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.notifications_active_outlined,
                size: 36,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(height: 12),
              Text(
                Loc.alized.notif_title,
                style: TextStyles(ctx).heading(fontSize: 30),
              ),
              const SizedBox(height: 6),
              Text(
                Loc.alized.notif_body,
                style: TextStyles(ctx).description().copyWith(fontSize: 15),
              ),
              const SizedBox(height: 20),
              CommonButton(
                buttonText: Loc.alized.allow_notifications,
                onTap: () => Navigator.pop(ctx),
              ),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(Loc.alized.not_now),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // Either answer counts: we only ask once.
    await account.markNotificationsAsked();
  }
}
