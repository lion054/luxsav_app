import 'package:flutter/material.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/modules/auth/notification_primer.dart';
import 'package:luxsav_companion/modules/bottom_tab/bottom_tab_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// Booking confirmation: a reference the traveller can use to look the trip up
/// later, and the natural next step (open the trip).
class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({
    super.key,
    required this.title,
    required this.reference,
    required this.total,
    this.currency,
  });

  final String title;
  final String reference;
  final double total;

  /// Set when [total] is what the portal charged: shown exactly, unconverted.
  final String? currency;

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  String get title => widget.title;
  String get reference => widget.reference;
  double get total => widget.total;

  @override
  void initState() {
    super.initState();
    // The moment they have booked is when updates make sense to ask about.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) NotificationPrimer.maybeAsk(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  color: LuxColors.green,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: LuxColors.gold,
                  size: 46,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Booking confirmed',
                style: TextStyles(context).heading(fontSize: 30),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyles(context).description().copyWith(fontSize: 14),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(LuxRadius.card),
                  border: AppTheme.hairlineBorder,
                ),
                child: Column(
                  children: [
                    Text(
                      'Booking reference',
                      style: TextStyles(
                        context,
                      ).description().copyWith(fontSize: 12.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      reference,
                      style: TextStyles(context).price(fontSize: 24),
                    ),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: AppTheme.dividerColor),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total',
                          style: TextStyles(
                            context,
                          ).regular().copyWith(fontSize: 14),
                        ),
                        Text(
                          widget.currency == null
                              ? ServiceLabels.money(total)
                              : CurrencyController.charged(
                                  total,
                                  widget.currency!,
                                ),
                          style: TextStyles(context).regular().copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'A confirmation has been sent to your email. Your vouchers and pickup times will appear here.',
                textAlign: TextAlign.center,
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 12.5),
              ),
              const Spacer(),
              CommonButton(
                buttonText: 'View my trips',
                onTap: () {
                  Get.find<ShellController>().select(ShellTab.trips);
                  Get.offAll(() => const BottomTabScreen());
                },
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Get.offAll(() => const BottomTabScreen()),
                child: Text(
                  'Done',
                  style: TextStyles(
                    context,
                  ).regular().copyWith(color: AppTheme.secondaryTextColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
