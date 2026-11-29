import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
  });

  test('a score is only read with real reviews behind it', () {
    expect(ServiceRating.fromJson({'score': 4.8, 'count': 23})?.count, 23);
    expect(ServiceRating.fromJson(null), isNull);
    expect(ServiceRating.fromJson({'score': 5, 'count': 0}), isNull);
    expect(ServiceRating.fromJson({'score': '5'}), isNull);
  });

  testWidgets('shows the score and how many reviews', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: RatingLine(ServiceRating(4.8, 23))),
      ),
    );
    expect(find.text('4.8'), findsOneWidget);
    expect(find.text(' · 23 reviews'), findsOneWidget);
  });
}
