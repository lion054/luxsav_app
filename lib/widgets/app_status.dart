import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/services/app_version.dart';
import 'package:url_launcher/url_launcher.dart';

/// What sits above every screen: a quiet bar when the phone has no
/// connection (the app keeps working from what it saved), and, when this
/// version is too old for LuxSav to serve, a page asking to update.
class AppStatus extends StatefulWidget {
  const AppStatus({super.key, required this.child});

  final Widget child;

  /// Off in widget tests, which have no platform to ask.
  static bool get enabled => !WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  @override
  State<AppStatus> createState() => _AppStatusState();
}

class _AppStatusState extends State<AppStatus> {
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    if (!AppStatus.enabled) return;
    final c = Connectivity();
    c.checkConnectivity().then(_set, onError: (_) {});
    _sub = c.onConnectivityChanged.listen(_set, onError: (_) {});
    unawaited(AppVersion.check());
  }

  void _set(List<ConnectivityResult> r) {
    final offline = r.isEmpty || r.every((e) => e == ConnectivityResult.none);
    if (offline != _offline && mounted) setState(() => _offline = offline);
    // Back online: a version check that could not run may run now.
    if (!offline) unawaited(AppVersion.check());
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UpdateNeed>(
      valueListenable: AppVersion.need,
      builder: (context, need, _) {
        if (need.required) return _UpdateRequired(store: need.store);
        return Stack(
          children: [
            widget.child,
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: IgnorePointer(
                child: AnimatedSlide(
                  offset: _offline ? Offset.zero : const Offset(0, -1),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOut,
                  child: _OfflineBar(visible: _offline),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OfflineBar extends StatelessWidget {
  const _OfflineBar({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LuxColors.charcoal,
      child: SafeArea(
        bottom: false,
        child: Semantics(
          liveRegion: visible,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.wifi_off, size: 16, color: LuxColors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    Loc.alized.offline_bar,
                    style: const TextStyle(
                      color: LuxColors.white,
                      fontSize: 13,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// This version can no longer book or pay: the only way on is the store.
class _UpdateRequired extends StatelessWidget {
  const _UpdateRequired({this.store});

  final String? store;

  @override
  Widget build(BuildContext context) {
    final storeUrl =
        store ??
        (Platform.isIOS
            ? null
            : 'https://play.google.com/store/apps/details?id=com.tsoka');
    return Material(
      color: LuxColors.white,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.system_update_outlined,
                size: 48,
                color: LuxColors.green,
              ),
              const SizedBox(height: 18),
              Text(
                Loc.alized.update_title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'CormorantGaramond',
                  fontSize: 32,
                  fontWeight: FontWeight.w500,
                  color: LuxColors.charcoal,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                Loc.alized.update_body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  height: 1.45,
                  color: LuxColors.muted,
                ),
              ),
              const SizedBox(height: 28),
              if (storeUrl != null)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: LuxColors.green,
                      foregroundColor: LuxColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          LuxRadius.control + 4,
                        ),
                      ),
                    ),
                    onPressed: () => launchUrl(
                      Uri.parse(storeUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text(
                      Loc.alized.update_cta,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
