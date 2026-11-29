import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/data/app_ready.dart';
import 'package:luxsav_companion/modules/bottom_tab/bottom_tab_screen.dart';
import 'package:luxsav_companion/modules/startup/catalogue_unavailable_screen.dart';
import 'package:luxsav_companion/widgets/lux_logo.dart';

/// The way into the tabs. Shows the app once the catalogue is loaded, a quiet
/// splash while it loads, and a retry screen when there is nothing saved and
/// no connection.
class CatalogueGate extends StatelessWidget {
  const CatalogueGate({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppReadiness>(
    valueListenable: AppReady.state,
    builder: (context, state, _) => switch (state) {
      AppReadiness.ready => const BottomTabScreen(),
      AppReadiness.loading => const _Loading(),
      AppReadiness.unavailable => CatalogueUnavailableScreen(
        onRetry: AppReady.retry,
      ),
    },
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: LuxColors.green,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LuxLogo.full(height: 64, onDark: true),
          SizedBox(height: 32),
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: LuxColors.gold,
            ),
          ),
        ],
      ),
    ),
  );
}
