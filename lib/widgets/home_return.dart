import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';

/// A small round Home button over every page opened on top of the tabs
/// (a listing, a booking, a destination…), where the bottom bar is out of
/// sight. One tap closes them all and shows Home.
///
/// It never shows before the tabs exist (onboarding, sign-in), over the tabs
/// themselves, or while a sheet, dialog or the keyboard is up.
class HomeReturn {
  HomeReturn._();

  static final observer = _Observer();
  static final ValueNotifier<bool> showing = ValueNotifier(false);

  static Route<dynamic>? _shell;
  static final List<Route<dynamic>> _stack = [];

  /// The tabs say which route holds them; called again if they are rebuilt
  /// in a new route (after a booking, for example).
  static void shellIs(Route<dynamic>? route) {
    _shell = route;
    _refresh();
  }

  static bool _queued = false;

  static void _refresh() {
    // Route changes land mid-build; work it out once, after the frame.
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      final shell = _shell;
      final top = _stack.lastOrNull;
      showing.value =
          shell != null &&
          _stack.contains(shell) &&
          top is PageRoute &&
          top != shell;
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  static void goHome() {
    HapticFeedback.selectionClick();
    final shell = _shell;
    final nav = observer.navigator;
    if (shell == null || nav == null) return;
    nav.popUntil((r) => r == shell);
    if (Get.isRegistered<ShellController>()) {
      Get.find<ShellController>().select(ShellTab.home);
    }
  }
}

class _Observer extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    HomeReturn._stack.add(route);
    HomeReturn._refresh();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    HomeReturn._stack.remove(route);
    HomeReturn._refresh();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    HomeReturn._stack.remove(route);
    HomeReturn._refresh();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : HomeReturn._stack.indexOf(oldRoute);
    if (newRoute != null) {
      if (i >= 0) {
        HomeReturn._stack[i] = newRoute;
      } else {
        HomeReturn._stack.add(newRoute);
      }
    } else if (i >= 0) {
      HomeReturn._stack.removeAt(i);
    }
    HomeReturn._refresh();
  }
}

/// Lays the Home button over the app; goes in [GetMaterialApp.builder].
class HomeReturnLayer extends StatelessWidget {
  const HomeReturnLayer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Stack(
      children: [
        child,
        ValueListenableBuilder<bool>(
          valueListenable: HomeReturn.showing,
          builder: (context, show, _) {
            final visible = show && media.viewInsets.bottom == 0;
            return PositionedDirectional(
              start: 14,
              // Clear of the Book / Pay bars that sit at the foot of pages.
              bottom: media.viewPadding.bottom + 104,
              child: IgnorePointer(
                ignoring: !visible,
                child: AnimatedScale(
                  scale: visible ? 1 : 0.6,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: visible ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const _HomeButton(),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _HomeButton extends StatelessWidget {
  const _HomeButton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: Loc.alized.home_tab,
      child: Material(
        color: LuxColors.green,
        shape: const CircleBorder(
          side: BorderSide(color: LuxColors.gold, width: 1.2),
        ),
        elevation: 6,
        shadowColor: Colors.black45,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: HomeReturn.goHome,
          child: const SizedBox(
            width: 48,
            height: 48,
            child: Icon(Icons.home_rounded, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }
}
