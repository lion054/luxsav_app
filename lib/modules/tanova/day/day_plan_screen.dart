import 'package:get/get.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/modules/plan/day_context.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/services/day_planner.dart';

/// The day itself: the plan editor with a map above it, travel between the
/// stops, and a swap for any stop that rain would spoil. Everything the editor
/// does (who's going, move, swap, undo, re-plan, book) works here too.
class DayPlanScreen {
  DayPlanScreen._();

  static void open(DayOption option, {bool whiteLabel = false}) {
    final near = Get.isRegistered<NearYouController>()
        ? Get.find<NearYouController>()
        : null;
    PlanEditorScreen.open(
      option.plan,
      whiteLabel: whiteLabel,
      day: DayContext(
        weather: near?.weather,
        placeNow: near?.placeNow,
        me: near?.position,
      ),
    );
  }
}
