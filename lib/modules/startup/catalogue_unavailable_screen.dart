import 'package:flutter/material.dart';
import 'package:luxsav_companion/widgets/lux_logo.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// Shown, in place of the tabs, on a first launch with no connection: the app
/// has nothing to show yet, and says so plainly instead of opening empty.
class CatalogueUnavailableScreen extends StatefulWidget {
  const CatalogueUnavailableScreen({super.key, required this.onRetry});

  /// Tries to load again. The gate swaps this screen out when it works.
  final Future<void> Function() onRetry;

  @override
  State<CatalogueUnavailableScreen> createState() =>
      _CatalogueUnavailableScreenState();
}

class _CatalogueUnavailableScreenState
    extends State<CatalogueUnavailableScreen> {
  bool _trying = false;

  Future<void> _retry() async {
    setState(() => _trying = true);
    await widget.onRetry();
    if (mounted) setState(() => _trying = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.scaffoldBackgroundColor,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LuxLogo.full(height: 40),
            const SizedBox(height: 40),
            Icon(
              PhosphorIconsLight.wifiSlash,
              size: 44,
              color: AppTheme.accentTextColor,
            ),
            const SizedBox(height: 18),
            Text(
              Loc.alized.boot_offline_title,
              style: TextStyles(context).heading(fontSize: 28),
            ),
            const SizedBox(height: 10),
            Text(
              Loc.alized.boot_offline_body,
              style: TextStyles(
                context,
              ).description().copyWith(fontSize: 15, height: 1.5),
            ),
            const SizedBox(height: 30),
            CommonButton(
              buttonText: Loc.alized.boot_retry,
              buttonTextWidget: _trying
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: LuxColors.white,
                      ),
                    )
                  : null,
              isClickable: !_trying,
              onTap: _retry,
            ),
          ],
        ),
      ),
    ),
  );
}
