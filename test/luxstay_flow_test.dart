import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_checkout_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_reserve_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_sample.dart';
import 'package:luxsav_companion/modules/luxstay/luxstays_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
  });

  /// [height] is tall enough for the whole page to be laid out at once.
  Future<void> show(
    WidgetTester tester,
    Widget page, {
    double height = 1600,
  }) async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    tester.view.physicalSize = Size(390, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.getThemeData, home: page),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('all lodges: search by place, then narrow with a place', (
    tester,
  ) async {
    await show(tester, const LuxStaysScreen(stays: LuxStaySample.all));
    expect(find.text('5 lodges'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zimbabwe');
    await tester.pumpAndSettle();
    expect(find.text('2 of 5 lodges'), findsOneWidget);
    expect(find.text('Kalunda River Reserve'), findsOneWidget);
    expect(find.text('Rimal Dunes Retreat'), findsNothing);

    expect(find.text('Nyangani Ridge Lodge'), findsOneWidget);
    await tester.tap(find.text('Victoria Falls'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 5 lodges'), findsOneWidget);
    expect(find.text('Nyangani Ridge Lodge'), findsNothing);

    await tester.enterText(find.byType(TextField), 'nowhere');
    await tester.pumpAndSettle();
    expect(find.text('No lodge matches'), findsOneWidget);
    await tester.tap(find.text('SHOW ALL LODGES'));
    await tester.pumpAndSettle();
    expect(find.text('5 lodges'), findsOneWidget);
  });

  testWidgets('a party too big for the suite cannot continue', (tester) async {
    await show(tester, const LuxStayReserveScreen(stay: LuxStaySample.kalunda));
    expect(find.text('Choose a suite that fits your party'), findsNothing);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.bySemanticsLabel('One more adult'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Choose a suite that fits your party'), findsOneWidget);
  });

  StayDraft kalunda() => StayDraft(
    stay: LuxStaySample.kalunda,
    suite: LuxStaySample.kalunda.suites.first,
    checkIn: DateTime(2027, 7, 10),
    nights: 2,
    party: const StayParty(),
  );

  testWidgets('review: a deposit or in full goes with the request', (
    tester,
  ) async {
    final draft = kalunda();
    await show(tester, LuxStayCheckoutScreen(draft: draft), height: 3200);
    // A deposit leaves a balance, due within a day of the lodge confirming.
    expect(
      find.text('deposit now · US\$7,300 after confirmation'),
      findsOneWidget,
    );
    expect(find.text('You pay the balance within 24 hours'), findsOneWidget);
    expect(find.textContaining('before you arrive'), findsNothing);

    await tester.tap(find.text('Pay in full'));
    await tester.pumpAndSettle();
    expect(draft.payment, StayPayment.full);
    expect(find.text('in full, with your request'), findsOneWidget);
    expect(find.text('You pay the balance within 24 hours'), findsNothing);
    // Paid in full, it still waits for the lodge.
    expect(find.text('The lodge confirms your dates'), findsOneWidget);

    await tester.tap(find.text('SEND REQUEST'));
    await tester.pumpAndSettle();
    expect(find.text('Request preview'), findsOneWidget);
    expect(find.text('Awaiting confirmation'), findsOneWidget);
    expect(find.text('US\$7,600 in full'), findsOneWidget);
    expect(find.text('Balance within 24 hours'), findsNothing);
    // A sample lodge says plainly that nothing was sent.
    expect(find.textContaining('was not sent'), findsOneWidget);
  });

  testWidgets('requested with a deposit: the balance is due in 24 hours', (
    tester,
  ) async {
    await show(tester, LuxStayRequestedScreen(draft: kalunda()));
    expect(find.text('With your deposit of US\$300.'), findsOneWidget);
    expect(find.text('Awaiting confirmation'), findsOneWidget);
    expect(find.text('Balance within 24 hours'), findsOneWidget);
    expect(
      find.text('US\$7,300 within 24 hours of confirmation'),
      findsOneWidget,
    );
  });
}
