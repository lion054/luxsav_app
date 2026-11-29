import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/modules/startup/catalogue_gate.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

/// Three quick taps to make the app fit the traveller: who they travel with,
/// what they love, and how they like to travel. Every question is optional and
/// Skip is always there. The answers seed Tanova's defaults and what Today
/// shows first; they never stand in the way of browsing.
class PersonaliseScreen extends StatefulWidget {
  const PersonaliseScreen({super.key});

  @override
  State<PersonaliseScreen> createState() => _PersonaliseScreenState();
}

class _PersonaliseScreenState extends State<PersonaliseScreen> {
  final _pages = PageController();
  int _page = 0;
  String? _group;
  final Set<String> _interests = {};
  String? _pace;

  static const _lastPage = 2;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _go(int page) async {
    setState(() => _page = page);
    await _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  Future<void> _finish({required bool skipped}) async {
    final profile = skipped
        ? null
        : TravelProfile(group: _group, interests: {..._interests}, pace: _pace);
    await Get.find<AccountController>().finishOnboarding(
      profile: profile == null || profile.isEmpty ? null : profile,
    );
    // A planner opened earlier keeps its old defaults; start it fresh.
    if (Get.isRegistered<TanovaController>()) {
      Get.delete<TanovaController>(force: true);
    }
    Get.find<ShellController>().tab = ShellTab.tanova;
    Get.offAll(() => const CatalogueGate(), transition: Transition.fadeIn);
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _lastPage;
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  if (_page > 0)
                    IconButton(
                      tooltip: Loc.alized.back_label,
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => _go(_page - 1),
                    )
                  else
                    const SizedBox(width: 48),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _finish(skipped: true),
                    child: Text(Loc.alized.skip_label),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _whoPage(context),
                  _lovePage(context),
                  _pacePage(context),
                ],
              ),
            ),
            SmoothPageIndicator(
              controller: _pages,
              count: 3,
              effect: WormEffect(
                activeDotColor: AppTheme.primaryColor,
                dotColor: AppTheme.dividerColor,
                dotHeight: 9,
                dotWidth: 9,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
              child: CommonButton(
                buttonText: last ? Loc.alized.pers_done : Loc.alized.next_label,
                onTap: last
                    ? () => _finish(skipped: false)
                    : () => _go(_page + 1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
    child: Text(text, style: TextStyles(context).heading(fontSize: 34)),
  );

  Widget _whoPage(BuildContext context) {
    final options = [
      ('solo', Loc.alized.group_solo, Icons.person_outline),
      ('couple', Loc.alized.group_couple, Icons.favorite_border),
      ('family', Loc.alized.group_family, Icons.family_restroom),
      ('friends', Loc.alized.group_friends, Icons.groups_outlined),
    ];
    return ListView(
      children: [
        _heading(context, Loc.alized.pers_who),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            // Taller cells for large text and narrow phones, so labels fit.
            childAspectRatio:
                (MediaQuery.sizeOf(context).width < 360 ? 1.0 : 1.15) /
                MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.8),
            children: [
              for (final (id, label, icon) in options)
                _Card(
                  selected: _group == id,
                  onTap: () =>
                      setState(() => _group = _group == id ? null : id),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        size: 34,
                        color: _group == id
                            ? AppTheme.onPrimaryColor
                            : AppTheme.primaryColor,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _group == id
                              ? AppTheme.onPrimaryColor
                              : AppTheme.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _lovePage(BuildContext context) {
    final options = [
      ('safari', Loc.alized.int_safari),
      ('adventure', Loc.alized.int_adventure),
      ('beach', Loc.alized.int_beach),
      ('culture', Loc.alized.int_culture),
      ('food', Loc.alized.int_food),
      ('relaxing', Loc.alized.int_relaxing),
    ];
    return ListView(
      children: [
        _heading(context, Loc.alized.pers_love),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (id, label) in options)
                Semantics(
                  button: true,
                  selected: _interests.contains(id),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(40),
                    onTap: () => setState(
                      () => _interests.contains(id)
                          ? _interests.remove(id)
                          : _interests.add(id),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _interests.contains(id)
                            ? AppTheme.primaryColor
                            : AppTheme.backgroundColor,
                        borderRadius: BorderRadius.circular(40),
                        border: Border.all(
                          color: _interests.contains(id)
                              ? AppTheme.primaryColor
                              : AppTheme.cardBorderColor,
                        ),
                      ),
                      child: Text(
                        label,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 15.5,
                          color: _interests.contains(id)
                              ? AppTheme.onPrimaryColor
                              : AppTheme.primaryTextColor,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pacePage(BuildContext context) {
    final options = [
      ('relaxed', Loc.alized.pace_relaxed, Loc.alized.pace_relaxed_desc),
      ('balanced', Loc.alized.pace_balanced, Loc.alized.pace_balanced_desc),
      ('packed', Loc.alized.pace_packed, Loc.alized.pace_packed_desc),
    ];
    return ListView(
      children: [
        _heading(context, Loc.alized.pers_pace),
        for (final (id, title, desc) in options)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: _Card(
              selected: _pace == id,
              onTap: () => setState(() => _pace = _pace == id ? null : id),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyles(context)
                          .cardName(fontSize: 22)
                          .copyWith(
                            color: _pace == id ? AppTheme.onPrimaryColor : null,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      style: TextStyles(context).description().copyWith(
                        fontSize: 13.5,
                        color: _pace == id
                            ? AppTheme.onPrimaryColor.withValues(alpha: 0.85)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          border: Border.all(
            color: selected ? AppTheme.primaryColor : AppTheme.cardBorderColor,
          ),
        ),
        child: child,
      ),
    ),
  );
}
