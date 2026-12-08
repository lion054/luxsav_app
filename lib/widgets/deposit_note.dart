import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';

/// The refundable security deposit on a hired vehicle: how much, when it is
/// paid and when it comes back. Not part of the price; shown beside it.
class DepositNote extends StatelessWidget {
  const DepositNote({super.key, required this.amount, this.compact = false});

  final double amount;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(compact ? 12 : 16),
    decoration: BoxDecoration(
      color: LuxColors.tint,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: LuxColors.green.withValues(alpha: 0.25)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.shield_outlined, color: LuxColors.green, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      Loc.alized.deposit_title,
                      style: TextStyles(context).regular().copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: LuxColors.charcoal,
                      ),
                    ),
                  ),
                  Text(
                    ServiceLabels.money(amount),
                    style: TextStyles(context).regular().copyWith(
                      fontWeight: FontWeight.w700,
                      color: LuxColors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                compact ? Loc.alized.deposit_short : Loc.alized.deposit_body,
                style: TextStyles(context).description().copyWith(
                  fontSize: 12.5,
                  height: 1.4,
                  color: LuxColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
