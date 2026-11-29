import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// Choose a display currency. Prices convert approximately; bookings are
/// always charged in the platform's currency.
class CurrencyScreen extends StatelessWidget {
  const CurrencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<CurrencyController>(
      builder: (c) => LuxPage(
        title: Loc.alized.currency,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: 16 + MediaQuery.of(context).padding.bottom,
            ),
            sliver: SliverList.separated(
              itemCount: CurrencyController.currencies.length,
              separatorBuilder: (_, _) => const Padding(
                padding: EdgeInsets.only(left: 24, right: 24),
                child: Divider(height: 1),
              ),
              itemBuilder: (_, i) {
                final currency = CurrencyController.currencies[i];
                final selected = c.currency.code == currency.code;
                return InkWell(
                  onTap: () => c.select(currency),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            currency.name,
                            style: TextStyles(context).regular().copyWith(
                              fontSize: 16,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        Text(
                          currency.code,
                          style: TextStyles(
                            context,
                          ).description().copyWith(fontSize: 15),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          selected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          size: 20,
                          color: selected
                              ? AppTheme.primaryColor
                              : AppTheme.secondaryTextColor,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
