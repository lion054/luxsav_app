import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/saved/saved_section.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// Everything the traveller is keeping for later, on one page: trip drafts,
/// then what they have hearted, by kind. Reached from the heart in Discover
/// and the Saved count in Account. Signed in, the list is the account's, so
/// it is the same on every phone.
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  static void open() => Get.to(() => const SavedScreen());

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PlansController>(
      builder: (plans) => GetBuilder<SavedController>(
        builder: (saved) {
          final empty = saved.items.isEmpty && plans.drafts.isEmpty;
          return LuxPage(
            title: Loc.alized.saved_tab,
            subtitle: Loc.alized.saved_subtitle,
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 40),
            children: [
              if (empty)
                EmptyState(
                  icon: Icons.favorite_border,
                  title: Loc.alized.saved_empty_title,
                  message: Loc.alized.saved_empty_desc,
                  action: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: CommonButton(
                      buttonText: Loc.alized.saved_explore,
                      onTap: () {
                        Get.back<void>();
                        Get.find<ShellController>().select(ShellTab.discover);
                      },
                    ),
                  ),
                )
              else
                const SavedSection(),
            ],
          );
        },
      ),
    );
  }
}
