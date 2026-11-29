import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/add_to_plan_sheet.dart';
import 'package:luxsav_companion/widgets/trip_card.dart';

/// What the traveller is keeping for later: trip drafts (plans not booked
/// yet) and the places and services they have hearted. Lives inside Discover,
/// under everything to browse — it renders nothing at all when there is
/// nothing saved, so an empty account doesn't get a second "nothing here yet"
/// message right below the one Discover already shows.
class SavedSection extends StatefulWidget {
  const SavedSection({super.key});

  @override
  State<SavedSection> createState() => _SavedSectionState();
}

class _SavedSectionState extends State<SavedSection> {
  Future<void> _removeDraft(BuildContext context, TripPlan plan) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(Loc.alized.saved_remove_draft_title),
        content: Text(Loc.alized.saved_remove_draft_body(plan.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(Loc.alized.saved_remove_draft),
          ),
        ],
      ),
    );
    if (ok == true) await Get.find<PlansController>().delete(plan.id);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PlansController>(
      builder: (plans) => GetBuilder<SavedController>(
        builder: (saved) {
          final items = saved.items;
          final drafts = plans.drafts;
          if (items.isEmpty && drafts.isEmpty) return const SizedBox.shrink();

          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (drafts.isNotEmpty) ...[
                  SectionHeader(
                    title: Loc.alized.saved_drafts_title,
                    subtitle: Loc.alized.saved_drafts_sub,
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        for (final p in drafts) ...[
                          TripCard(plan: p),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _removeDraft(context, p),
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: Text(Loc.alized.saved_remove_draft),
                              style: TextButton.styleFrom(
                                foregroundColor: context.brand.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (items.isNotEmpty) ...[
                  if (drafts.isNotEmpty) const SizedBox(height: 14),
                  SectionHeader(
                    title: Loc.alized.saved_places_title,
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        for (final category in ServiceCategory.values)
                          if (items.where((s) => s.category == category)
                              case final group when group.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Eyebrow(
                                ServiceLabels.category(category),
                                color: AppTheme.accentTextColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final s in group) ...[
                              ServiceRowCard(item: s),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () =>
                                      AddToPlanSheet.show(context, s),
                                  icon: const Icon(
                                    Icons.event_available_outlined,
                                    size: 18,
                                  ),
                                  label: Text(Loc.alized.add_to_trip),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.primaryColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                            ],
                          ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
