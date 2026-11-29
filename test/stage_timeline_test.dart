import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/discover/stage_timeline.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _show(WidgetTester tester, String serviceId) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: StageTimeline(item: Catalogue.service(serviceId)!),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> boot(WidgetTester tester) => tester.runAsync(() async {
    await Catalogue.load();
    if (!Get.isRegistered<Loc>()) {
      await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
      await Get.putAsync<ThemeController>(
        ThemeController.init,
        permanent: true,
      );
    }
  });

  testWidgets('hand-written stages show with clock times from the start', (
    tester,
  ) async {
    await boot(tester);
    await _show(tester, 'activity-7'); // Zipline, starts 08:30

    expect(find.text('How it runs'), findsOneWidget);
    expect(find.text('Starts at 08:30 · 1 hour'), findsOneWidget);
    expect(find.text('08:30'), findsOneWidget);
    expect(find.text('Meet at the bridge'), findsOneWidget);
    expect(find.text('08:40'), findsOneWidget); // +10 min
    expect(find.text('Safety briefing and harness fitting'), findsOneWidget);
    expect(find.text('09:25'), findsOneWidget); // +55 min, the last stage
    expect(find.text('Photos and certificate'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an activity with no written stages gets generic ones', (
    tester,
  ) async {
    await boot(tester);
    // Street art tour: 2 hours, easy => a welcome, not a safety briefing.
    await _show(tester, 'activity-54');
    expect(find.text('Meet your host'), findsOneWidget);
    expect(find.text('Welcome and introduction'), findsOneWidget);
    expect(find.text('Safety briefing'), findsNothing);
    expect(find.text('Finish'), findsOneWidget);
  });

  testWidgets('a thrill activity gets a safety briefing', (tester) async {
    await boot(tester);
    // Shark cage diving: 4 hours, a thrill; long enough for a break.
    await _show(tester, 'activity-63');
    expect(find.text('Safety briefing'), findsOneWidget);
    expect(find.text('Break'), findsOneWidget);
  });

  testWidgets('a day trip gets pick-up, lunch and drop-off', (tester) async {
    await boot(tester);
    await _show(tester, 'day_trip-52'); // 8 hours, full day, starts 07:00
    expect(find.text('Pick-up from your lodge'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Drop-off at your lodge'), findsOneWidget);
    expect(find.text('07:00'), findsOneWidget);
    expect(find.text('15:00'), findsOneWidget); // 8 h after the start
  });

  testWidgets('stays and transport show no stages', (tester) async {
    await boot(tester);
    await _show(tester, 'stay-1');
    expect(find.text('How it runs'), findsNothing);
    await _show(tester, 'transport-3');
    expect(find.text('How it runs'), findsNothing);
  });
}
