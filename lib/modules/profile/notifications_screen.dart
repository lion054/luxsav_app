import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/profile/notification_settings_screen.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// The inbox: what LuxSav has told the traveller, newest first. Preferences
/// (what to be told about) live behind the gear.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static IconData iconFor(NotificationKind k) => switch (k) {
    NotificationKind.booking => Icons.verified_outlined,
    NotificationKind.trip => Icons.luggage_outlined,
    NotificationKind.pickup => Icons.alarm,
    NotificationKind.tanova => Icons.auto_awesome_outlined,
    NotificationKind.occasion => Icons.celebration_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final store = NotificationsController.find();
    return GetBuilder<NotificationsController>(
      init: store,
      builder: (c) {
        final items = c.items;
        final fresh = [
          for (final n in items)
            if (!n.read) n,
        ];
        final earlier = [
          for (final n in items)
            if (n.read) n,
        ];
        return LuxPage(
          title: Loc.alized.notif_inbox_title,
          subtitle: fresh.isEmpty ? null : Loc.alized.notif_n_new(fresh.length),
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
          actions: [
            if (fresh.isNotEmpty)
              MorphAction(
                icon: Icons.done_all,
                tooltip: Loc.alized.notif_mark_all_read,
                onPressed: c.markAllRead,
              ),
            MorphAction(
              icon: Icons.tune,
              tooltip: Loc.alized.notif_settings,
              onPressed: () => Get.to(() => const NotificationSettingsScreen()),
            ),
          ],
          children: [
            if (items.isEmpty)
              EmptyState(
                icon: Icons.notifications_none,
                title: Loc.alized.notif_empty_title,
                message: Loc.alized.notif_empty_body,
                action: TextButton(
                  onPressed: () =>
                      Get.to(() => const NotificationSettingsScreen()),
                  child: Text(Loc.alized.notif_settings),
                ),
              ),
            if (fresh.isNotEmpty) ...[
              _Heading(Loc.alized.notif_new),
              for (final n in fresh) _Row(notification: n),
            ],
            if (earlier.isNotEmpty) ...[
              _Heading(Loc.alized.notif_earlier),
              for (final n in earlier) _Row(notification: n),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: c.clear,
                  child: Text(Loc.alized.notif_clear_all),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8),
    child: Text(
      text.toUpperCase(),
      style: TextStyles(context).description().copyWith(
        fontSize: 11.5,
        letterSpacing: 1.5,
        fontWeight: FontWeight.w600,
        color: context.brand.accentText,
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.notification});

  final AppNotification notification;

  String _when() {
    final now = DateTime.now();
    final at = notification.at;
    final sameDay =
        at.year == now.year && at.month == now.month && at.day == now.day;
    return sameDay
        ? DateFormat('HH:mm').format(at)
        : DateFormat('d MMM').format(at);
  }

  void _open() {
    final c = NotificationsController.find();
    c.markRead(notification.id);
    final id = notification.planId;
    if (id == null || !Get.isRegistered<PlansController>()) return;
    final plan = Get.find<PlansController>().byId(id);
    if (plan != null) PlanEditorScreen.open(plan);
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    final unread = !notification.read;
    return Dismissible(
      key: ValueKey(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: b.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(LuxRadius.card),
        ),
        child: Icon(Icons.delete_outline, color: b.error),
      ),
      onDismissed: (_) =>
          NotificationsController.find().remove(notification.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: b.surface,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          border: Border.all(
            color: unread ? b.primary.withValues(alpha: 0.35) : b.hairline,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          onTap: _open,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: b.fill,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    NotificationsScreen.iconFor(notification.kind),
                    size: 21,
                    color: b.accentText,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: styles.regular().copyWith(
                                fontSize: 15,
                                fontWeight: unread
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _when(),
                            style: styles.description().copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        notification.body,
                        style: styles.description().copyWith(
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (unread)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 6),
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: b.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
