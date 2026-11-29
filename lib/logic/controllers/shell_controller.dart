import 'package:get/get.dart';

/// Home is today's status (the next trip, the weather, one thing to do);
/// Discover is everything to browse and what you've saved of it.
enum ShellTab { home, discover, tanova, trips, account }

/// Which bottom-bar tab is showing. Lets pushed screens (a destination page, a
/// service's "Plan with Tanova" button) switch tabs and return to the shell.
class ShellController extends GetxController {
  ShellTab tab = ShellTab.home;

  void select(ShellTab value) {
    if (tab == value) return;
    tab = value;
    update();
  }

  /// Close any pushed screens and show [value].
  void goTo(ShellTab value) {
    Get.until((route) => route.isFirst || route.settings.name == '/home');
    select(value);
  }
}
