import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/services/customer_api.dart';

/// A booking step by step, as the business recorded it: paid, the guide (name
/// and photo), the brief the evening before, the driver on the way, checked
/// in, finished, review and tip. Done steps are green, the next one gold, the
/// rest quiet; a step that passed unrecorded is greyed out. Below it, the parts
/// of the trip other companies deliver. Nothing is guessed here: the portal
/// decides each step's state.
class BookingTimeline extends StatelessWidget {
  const BookingTimeline({super.key, required this.voucher});

  final BookingVoucher voucher;

  static bool shows(BookingVoucher? v) =>
      v != null && (v.timeline.isNotEmpty || v.partners.isNotEmpty);

  String _time(DateTime d) => DateFormat('EEE d MMM, HH:mm').format(d);

  /// What a step says, and its smaller second line.
  (String, String?, String?) _text(TimelineStep s) {
    final l = Loc.alized;
    final v = voucher;
    final guide = v.team.where((t) => t.kind == 'guide').firstOrNull;
    final driver = v.team.where((t) => t.kind == 'driver').firstOrNull;
    switch (s.key) {
      case 'paid':
        return (l.tl_paid, null, null);
      case 'team':
        if (guide != null) {
          return (l.tl_guide(guide.name), null, guide.photoUrl);
        }
        if (driver != null) {
          return (l.tl_driver(driver.name), null, driver.photoUrl);
        }
        return (l.tl_team_wait, null, null);
      case 'brief':
        final detail = [?v.startTime, ?v.pickup].join(' · ');
        return (l.tl_brief, detail.isEmpty ? null : detail, null);
      case 'on_the_way':
        return s.done
            ? (
                l.tl_on_the_way_done,
                v.onTheWay ?? (s.at != null ? _time(s.at!) : null),
                null,
              )
            : (l.tl_on_the_way, null, null);
      case 'checked_in':
        if (s.state == 'missed') return (l.tl_missed, null, null);
        return s.done
            ? (l.tl_checked_in, s.at != null ? _time(s.at!) : null, null)
            : (l.tl_check_in, null, null);
      case 'finished':
        return (l.tl_finished, s.at != null ? _time(s.at!) : null, null);
      case 'review':
        return (s.done ? l.tl_reviewed : l.tl_review, null, null);
    }
    return (s.key, null, null);
  }

  @override
  Widget build(BuildContext context) {
    final steps = voucher.timeline;
    final label = TextStyles(context).description().copyWith(fontSize: 12.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (steps.isNotEmpty) ...[
          Text(
            Loc.alized.timeline_title.toUpperCase(),
            style: label.copyWith(
              letterSpacing: 1.1,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          for (final (i, s) in steps.indexed)
            _Step(step: s, last: i == steps.length - 1, text: _text(s)),
        ],
        if (voucher.partners.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            Loc.alized.tl_partners.toUpperCase(),
            style: label.copyWith(
              letterSpacing: 1.1,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          for (final p in voucher.partners)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    p.status == 'checked_in'
                        ? Icons.check_circle
                        : Icons.event_outlined,
                    size: 18,
                    color: p.status == 'checked_in'
                        ? LuxColors.green
                        : AppTheme.secondaryTextColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.by == null
                              ? p.service
                              : Loc.alized.tl_partner_by(p.service, p.by!),
                          style: TextStyles(context).description().copyWith(
                            fontSize: 13.5,
                            color: AppTheme.primaryTextColor,
                          ),
                        ),
                        if (p.date != null)
                          Text(
                            [
                              DateFormat('EEE d MMM').format(p.date!),
                              ?p.time,
                            ].join(' · '),
                            style: label,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.step, required this.last, required this.text});

  final TimelineStep step;
  final bool last;
  final (String, String?, String?) text;

  @override
  Widget build(BuildContext context) {
    final state = step.state;
    final quiet = state == 'next' || state == 'skipped';
    final line = AppTheme.isLightMode ? LuxColors.border : LuxColors.darkBorder;
    final (title, sub, photo) = text;
    final Widget dot = switch (state) {
      'done' => const CircleAvatar(
        radius: 9,
        backgroundColor: LuxColors.green,
        child: Icon(Icons.check, size: 12, color: LuxColors.white),
      ),
      'now' => Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: LuxColors.gold, width: 3),
        ),
      ),
      'missed' => CircleAvatar(
        radius: 9,
        backgroundColor: AppTheme.redErrorColor,
        child: const Icon(Icons.close, size: 12, color: LuxColors.white),
      ),
      _ => Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: line, width: 2),
        ),
        child: state == 'skipped'
            ? Center(child: Container(width: 8, height: 2, color: line))
            : null,
      ),
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                dot,
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: step.done ? LuxColors.green : line,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 12),
              child: Row(
                children: [
                  if (photo != null && step.done) ...[
                    CircleAvatar(
                      radius: 14,
                      backgroundImage: NetworkImage(photo),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyles(context).description().copyWith(
                            fontSize: 14,
                            fontWeight: state == 'now'
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: quiet
                                ? AppTheme.secondaryTextColor
                                : (state == 'missed'
                                      ? AppTheme.redErrorColor
                                      : AppTheme.primaryTextColor),
                          ),
                        ),
                        if (sub != null)
                          Text(
                            sub,
                            style: TextStyles(
                              context,
                            ).description().copyWith(fontSize: 12.5),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
