import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:luxsav_companion/widgets/common_card.dart';

/// A searchable, accordion help centre. Questions live in the localization
/// files; each expands to its answer in place.
class HeplCenterScreen extends StatefulWidget {
  const HeplCenterScreen({super.key});

  @override
  State<HeplCenterScreen> createState() => _HeplCenterScreenState();
}

class _FaqItem {
  const _FaqItem(this.question, this.answer);
  final String question;
  final String answer;
}

class _FaqSection {
  const _FaqSection(this.title, this.items);
  final String title;
  final List<_FaqItem> items;
}

class _HeplCenterScreenState extends State<HeplCenterScreen> {
  String _query = '';

  List<_FaqSection> _sections() {
    // The cancellation answer is assembled from the step-by-step copy the
    // product already wrote, rather than a separate blob of text.
    final cancel = [
      Loc.alized.you_can_cancel,
      Loc.alized.go_to_trips_and_choose_yotr_trip,
      Loc.alized.you_be_taken_to,
      Loc.alized.if_you_cancel_your,
    ].join(' ');
    return [
      _FaqSection(Loc.alized.paying_for_a_reservation, [
        _FaqItem(
          Loc.alized.what_methods,
          Loc.alized.faq_payment_methods_answer,
        ),
        _FaqItem(
          Loc.alized.when_am_i_charged,
          Loc.alized.faq_when_charged_answer,
        ),
        _FaqItem(Loc.alized.how_do_i_edit, Loc.alized.faq_edit_payment_answer),
      ]),
      _FaqSection(Loc.alized.bookings_changes, [
        _FaqItem(Loc.alized.how_do_i, cancel),
        _FaqItem(Loc.alized.can_i_change, Loc.alized.faq_change_booking_answer),
        _FaqItem(
          Loc.alized.how_do_i_cancel,
          Loc.alized.faq_cancel_request_answer,
        ),
      ]),
      _FaqSection(Loc.alized.trust_and_safety, [
        _FaqItem(Loc.alized.i_m_a_guest_what, Loc.alized.faq_safety_answer),
      ]),
      _FaqSection(Loc.alized.contact_us, [
        _FaqItem(Loc.alized.what_is_the, Loc.alized.faq_contact_answer),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final sections = _sections();

    // Search flattens the sections into a single list of matches.
    final matches = q.isEmpty
        ? const <_FaqItem>[]
        : [
            for (final s in sections)
              for (final item in s.items)
                if (item.question.toLowerCase().contains(q) ||
                    item.answer.toLowerCase().contains(q))
                  item,
          ];

    return LuxPage(
      title: Loc.alized.how_can_help_you,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 40),
      children: [
        _searchField(context),
        const SizedBox(height: 16),
        if (q.isNotEmpty && matches.isEmpty)
          _noMatches(context, _query.trim())
        else if (q.isNotEmpty)
          _faqCard(context, matches)
        else
          for (final s in sections) _section(context, s),
      ],
    );
  }

  Widget _searchField(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(LuxRadius.control + 6),
        border: AppTheme.hairlineBorder,
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: AppTheme.primaryTextColor),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: TextStyles(context).regular().copyWith(fontSize: 15.5),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: Loc.alized.search_help_artical,
                hintStyle: TextStyles(
                  context,
                ).description().copyWith(fontSize: 15.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, _FaqSection section) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.title,
            style: TextStyles(context).cardName(fontSize: 22),
          ),
          const SizedBox(height: 8),
          _faqCard(context, section.items),
        ],
      ),
    );
  }

  Widget _faqCard(BuildContext context, List<_FaqItem> items) {
    return CommonCard(
      color: AppTheme.backgroundColor,
      radius: LuxRadius.card,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppTheme.dividerColor),
            _tile(context, items[i]),
          ],
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, _FaqItem item) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: AppTheme.accentTextColor,
        collapsedIconColor: AppTheme.secondaryTextColor,
        title: Text(
          item.question,
          style: TextStyles(
            context,
          ).regular().copyWith(fontSize: 15.5, fontWeight: FontWeight.w500),
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              item.answer,
              style: TextStyles(context).regular().copyWith(
                fontSize: 14.5,
                height: 1.5,
                color: AppTheme.secondaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _noMatches(BuildContext context, String query) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 40, color: AppTheme.accentTextColor),
          const SizedBox(height: 12),
          Text(
            Loc.alized.no_results_for(query),
            textAlign: TextAlign.center,
            style: TextStyles(context).heading(fontSize: 24),
          ),
          const SizedBox(height: 6),
          Text(
            Loc.alized.no_results_desc,
            textAlign: TextAlign.center,
            style: TextStyles(context).description().copyWith(fontSize: 14),
          ),
        ],
      ),
    );
  }
}
