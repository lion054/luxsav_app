import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/destination_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';

/// A country: the essentials a traveller needs, then every LuxSav destination in it.
class CountryScreen extends StatelessWidget {
  const CountryScreen({super.key, required this.country});

  final Country country;

  @override
  Widget build(BuildContext context) {
    final destinations = Catalogue.destinationsIn(country.name);
    final image = Catalogue.countryImage(country.name);
    // Only the facts the portal records: a country with none shows no card.
    final all = <(IconData, String, String?)>[
      (
        Icons.account_balance_outlined,
        Loc.alized.country_capital,
        country.capital,
      ),
      (Icons.payments_outlined, Loc.alized.country_currency, country.currency),
      (Icons.translate, Loc.alized.country_languages, country.languages),
      (Icons.schedule, Loc.alized.country_time_zone, country.timeZone),
      (
        Icons.call_outlined,
        Loc.alized.country_dialling_code,
        country.diallingCode,
      ),
    ];
    final facts = <(IconData, String, String)>[
      for (final (icon, label, value) in all)
        if (value != null && value.trim().isNotEmpty) (icon, label, value),
    ];

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            stretch: true,
            backgroundColor: LuxColors.green,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            leading: const Padding(
              padding: EdgeInsets.all(8),
              child: PhotoBackButton(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: false,
              stretchModes: const [StretchMode.zoomBackground],
              titlePadding: const EdgeInsetsDirectional.only(
                start: 64,
                bottom: 14,
                end: 24,
              ),
              title: Text(
                country.name,
                style: TextStyles(
                  context,
                ).heading(fontSize: 28).copyWith(color: LuxColors.white),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (image != null) AdaptiveImage(image, fit: BoxFit.cover),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.4, 1],
                        colors: [
                          Colors.transparent,
                          LuxColors.charcoal.withValues(alpha: 0.75),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
            sliver: SliverList.list(
              children: [
                Text(
                  country.summary,
                  style: TextStyles(
                    context,
                  ).heading(fontSize: 23).copyWith(height: 1.3),
                ),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(LuxRadius.card),
                    border: AppTheme.hairlineBorder,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < facts.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            color: AppTheme.dividerColor,
                            indent: 50,
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                facts[i].$1,
                                size: 20,
                                color: AppTheme.accentTextColor,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      facts[i].$2,
                                      style: TextStyles(
                                        context,
                                      ).description().copyWith(fontSize: 12.5),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      facts[i].$3,
                                      style: TextStyles(
                                        context,
                                      ).regular().copyWith(fontSize: 15),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                SectionHeader(
                  title: Loc.alized.destinations_in(country.name),
                  padding: const EdgeInsets.only(bottom: 12),
                ),
                for (final d in destinations) ...[
                  _DestinationCard(destination: d),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({required this.destination});

  final Destination destination;

  @override
  Widget build(BuildContext context) {
    final counts = [
      for (final c in ServiceCategory.values)
        if (Catalogue.count(destination.id, c) > 0)
          '${Catalogue.count(destination.id, c)} ${ServiceLabels.category(c).toLowerCase()}',
    ].join(' · ');

    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: () => Get.to(() => DestinationScreen(destination: destination)),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(LuxRadius.card),
          border: AppTheme.hairlineBorder,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'destination-photo-${destination.id}',
              child: ServicePhoto(
                image: destination.image,
                category: ServiceCategory.activity,
                height: 160,
                width: double.infinity,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          destination.name,
                          style: TextStyles(context).cardName(fontSize: 24),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          counts,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward, color: AppTheme.primaryColor),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
