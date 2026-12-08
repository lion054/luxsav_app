import 'dart:async';

import 'package:luxsav_companion/modules/club/luxury_club_sheet.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/modules/today/near_you_card.dart';
import 'package:luxsav_companion/modules/today/near_you_text.dart';
import 'package:luxsav_companion/modules/tanova/day/day_building_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/day_text.dart';
import 'package:luxsav_companion/modules/tanova/day/occasion_widgets.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';

/// Plan my day: the few things Tanova needs, all filled in so that one tap
/// builds the day.
class PlanMyDayScreen extends StatelessWidget {
  const PlanMyDayScreen({super.key, this.whiteLabel = false});

  /// Opened from a LuxSav page (Today): Tanova works inside LuxSav's own
  /// colours and type, as a white-label feature. Opened from the Tanova tab it
  /// keeps Tanova's black and white.
  final bool whiteLabel;

  static Future<void>? open({bool whiteLabel = false}) =>
      Get.to(() => PlanMyDayScreen(whiteLabel: whiteLabel));

  /// In Tanova's colours. Each Tanova page is its own type (not a bare
  /// TanovaScope), because GetX refuses to push a route with the same name as
  /// the current one.
  @override
  Widget build(BuildContext context) => whiteLabel
      ? const _PlanMyDay(whiteLabel: true)
      : const TanovaScope(child: _PlanMyDay(whiteLabel: false));
}

class _PlanMyDay extends StatefulWidget {
  const _PlanMyDay({required this.whiteLabel});

  final bool whiteLabel;

  @override
  State<_PlanMyDay> createState() => _PlanMyDayState();
}

class _PlanMyDayState extends State<_PlanMyDay> {
  late final NearYouController _near = Get.isRegistered<NearYouController>()
      ? Get.find<NearYouController>()
      : Get.put(NearYouController(), permanent: true);
  final _budget = TextEditingController();

  late bool _tomorrow;
  DayWhen _when = DayWhen.rest;
  DayTheme? _theme;
  late Party _party;
  late Set<String> _vibes;
  double? _budgetUsd;

  static const _interestKeys = [
    'safari',
    'adventure',
    'beach',
    'culture',
    'food',
    'relaxing',
  ];

  @override
  void initState() {
    super.initState();
    final w = _near.weather;
    _tomorrow = w != null && NearYouService.isTomorrow(w, _near.placeNow);
    _party = Get.isRegistered<TanovaController>()
        ? Get.find<TanovaController>().party
        : TanovaController.defaultParty();
    _vibes = {
      if (Get.isRegistered<AccountController>())
        ...Get.find<AccountController>().profile.interests.where(
          _interestKeys.contains,
        ),
    };
  }

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  String _vibeLabel(String k) => switch (k) {
    'safari' => Loc.alized.int_safari,
    'adventure' => Loc.alized.int_adventure,
    'beach' => Loc.alized.int_beach,
    'culture' => Loc.alized.int_culture,
    'food' => Loc.alized.int_food,
    _ => Loc.alized.int_relaxing,
  };

  /// Whether this part of the day still has room (today only).
  bool _open(DayWhen w) {
    final wx = _near.weather;
    if (wx == null) return false;
    return DayPlanner.windowFor(
          weather: wx,
          placeNow: _near.placeNow,
          when: w,
          tomorrow: _tomorrow,
        ) !=
        null;
  }

  void _setTomorrow(bool v) => setState(() {
    _tomorrow = v;
    if (!_open(_when)) _when = DayWhen.rest;
  });

  /// An occasion tends to belong to a time of day: dinner is in the evening.
  /// If that part of today has gone, plan tomorrow's instead.
  void _pickTheme(DayTheme t) => setState(() {
    _theme = _theme == t ? null : t;
    final picked = _theme;
    if (picked == null) return;
    if (!_open(picked.when) && !_tomorrow && _near.weather?.tomorrow != null) {
      _tomorrow = true;
    }
    if (_open(picked.when)) _when = picked.when;
  });

  Future<void> _build() async {
    final dest = _near.destination;
    if (dest == null || _near.weather == null) return;
    // Free travellers build seven day plans a week; #LuxuryClub, any number.
    if (!await clubAllows(context, PlanKind.day) || !mounted) return;
    unawaited(LuxuryClubController.maybe?.recordPlan(PlanKind.day));
    final usd = _budgetUsd;
    final request = DayRequest(
      destination: dest,
      party: _party,
      tomorrow: _tomorrow,
      when: _when,
      interests: _vibes,
      budget: usd != null && usd > 0 ? usd : null,
      from: _near.position,
      title: DayText.title(_when, _tomorrow, dest.name, theme: _theme),
      theme: _theme,
    );
    Get.to(
      () => DayBuildingScreen(request: request, whiteLabel: widget.whiteLabel),
    );
  }

  /// Redrawn when the place or its weather arrives (or is chosen here).
  @override
  Widget build(BuildContext context) => GetBuilder<NearYouController>(
    init: _near,
    builder: (_) => _page(context),
  );

  Widget _page(BuildContext context) {
    final b = context.brand;
    final dest = _near.destination;
    final wx = _near.weather;
    return Scaffold(
      backgroundColor: b.scaffold,
      appBar: LuxAppBar(title: Loc.alized.dp_title),
      body: dest == null || wx == null
          ? _unavailable(context)
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                      children: [
                        _context(context, dest, wx),
                        const SizedBox(height: 24),
                        _label(context, Loc.alized.dp_day_label),
                        _dayToggle(context, wx),
                        const SizedBox(height: 22),
                        _label(context, Loc.alized.dp_occasion_label),
                        Text(
                          Loc.alized.dp_occasion_hint,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        _occasions(context),
                        const SizedBox(height: 22),
                        _label(context, Loc.alized.dp_when_label),
                        _whenChips(context),
                        const SizedBox(height: 22),
                        _label(context, Loc.alized.dp_who_label),
                        PartySummaryCard(
                          party: _party,
                          compact: true,
                          onTap: () async {
                            final edited = await PartySheet.show(
                              context,
                              _party,
                            );
                            if (edited != null) setState(() => _party = edited);
                          },
                        ),
                        const SizedBox(height: 22),
                        _label(context, Loc.alized.dp_vibe_label),
                        Text(
                          Loc.alized.dp_vibe_hint,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final k in _interestKeys)
                              _Chip(
                                label: _vibeLabel(k),
                                selected: _vibes.contains(k),
                                onTap: () => setState(
                                  () => _vibes.contains(k)
                                      ? _vibes.remove(k)
                                      : _vibes.add(k),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        _label(context, Loc.alized.dp_budget_label),
                        _budgetField(context),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CommonButton(
                          buttonText: Loc.alized.dp_build,
                          onTap: _build,
                        ),
                        const ClubAllowance(kind: PlanKind.day),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// No place, or no forecast for it: say which, and offer the way on.
  /// Never a page with nothing to do on it.
  Widget _unavailable(BuildContext context) {
    final b = context.brand;
    final status = _near.status;
    if (status == NearYouStatus.idle || status == NearYouStatus.loading) {
      return Center(child: CircularProgressIndicator(color: b.primary));
    }
    final dest = _near.destination;
    final noPlace = dest == null;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              noPlace ? Icons.place_outlined : Icons.wb_sunny_outlined,
              size: 40,
              color: b.accentText,
            ),
            const SizedBox(height: 14),
            Text(
              noPlace
                  ? Loc.alized.pmd_place_title
                  : Loc.alized.pmd_weather_title,
              textAlign: TextAlign.center,
              style: TextStyles(context).heading(fontSize: 26),
            ),
            const SizedBox(height: 6),
            Text(
              noPlace
                  ? Loc.alized.pmd_place_body
                  : Loc.alized.pmd_weather_body(dest.name),
              textAlign: TextAlign.center,
              style: TextStyles(
                context,
              ).description().copyWith(fontSize: 14.5, height: 1.45),
            ),
            const SizedBox(height: 24),
            CommonButton(
              buttonText: noPlace
                  ? Loc.alized.nu_use_location
                  : Loc.alized.nu_try_again,
              onTap: noPlace ? _near.useMyLocation : () => _near.load(),
            ),
            const SizedBox(height: 12),
            CommonButton(
              isOutlined: true,
              buttonText: noPlace
                  ? Loc.alized.home_pick_place
                  : Loc.alized.pmd_other_place,
              onTap: () => showPlacePicker(context, _near),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: TextStyles(context).bold().copyWith(fontSize: 15)),
  );

  /// Place, date, time and weather in one line, so it is clear what is being
  /// planned.
  Widget _context(BuildContext context, Destination dest, wx) {
    final use24 = MediaQuery.alwaysUse24HourFormatOf(context);
    final now = _near.placeNow;
    final date = DateFormat('EEE d MMM').format(now);
    return Semantics(
      container: true,
      child: Row(
        children: [
          Icon(
            WeatherGlyph.of(wx.condition, isDay: wx.isDay),
            size: 22,
            color: context.brand.text,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${dest.name} · $date · ${NearYouText.clock(now, use24: use24)} · ${wx.tempC.round()}°',
              style: TextStyles(context).description().copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayToggle(BuildContext context, wx) {
    final canTomorrow = wx.tomorrow != null;
    final todayOpen =
        DayPlanner.windowFor(
          weather: wx,
          placeNow: _near.placeNow,
          when: DayWhen.rest,
          tomorrow: false,
        ) !=
        null;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Chip(
          label: Loc.alized.dp_today,
          selected: !_tomorrow,
          enabled: todayOpen,
          onTap: () => _setTomorrow(false),
        ),
        _Chip(
          label: Loc.alized.dp_tomorrow,
          selected: _tomorrow,
          enabled: canTomorrow,
          onTap: () => _setTomorrow(true),
        ),
      ],
    );
  }

  Widget _occasions(BuildContext context) => OccasionGrid(
    selected: _theme,
    onPick: (t) => t == null ? setState(() => _theme = null) : _pickTheme(t),
  );

  Widget _whenChips(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final w in DayWhen.values)
        _Chip(
          label: DayText.when(w, tomorrow: _tomorrow),
          selected: _when == w,
          enabled: _open(w),
          disabledLabel: Loc.alized.dp_when_past(
            DayText.when(w, tomorrow: _tomorrow),
          ),
          onTap: () => setState(() => _when = w),
        ),
    ],
  );

  Widget _budgetField(BuildContext context) {
    final currency = Get.find<CurrencyController>();
    final b = context.brand;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: b.surface,
        borderRadius: BorderRadius.circular(LuxRadius.card),
        border: b.hairlineBorder,
      ),
      child: Row(
        children: [
          Text(currency.symbol, style: TextStyles(context).price(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _budget,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (v) {
                final local = double.tryParse(v);
                setState(
                  () => _budgetUsd = local == null || local <= 0
                      ? null
                      : currency.toUsd(local),
                );
              },
              style: TextStyles(context).price(fontSize: 22),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: Loc.alized.dp_budget_optional,
                hintStyle: TextStyles(
                  context,
                ).description().copyWith(fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
    this.disabledLabel,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final String? disabledLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: enabled ? label : disabledLabel ?? label,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: enabled ? onTap : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? b.primary : b.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: selected ? b.primary : b.hairline),
              ),
              child: Text(
                label,
                style: TextStyles(context).regular().copyWith(
                  fontSize: 14,
                  color: selected ? b.onPrimary : b.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
