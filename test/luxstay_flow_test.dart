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

  testWidgets('all lodges: search, then show them all again', (tester) async {
    await show(tester, const LuxStaysScreen(stays: LuxStaySample.all));
    expect(find.text('4 lodges'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'treehouse');
    await tester.pumpAndSettle();
    expect(find.text('1 of 4 lodges'), findsOneWidget);
    expect(find.text('The Dove’s Nest'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nowhere');
    await tester.pumpAndSettle();
    expect(find.text('No lodge matches'), findsOneWidget);
    await tester.tap(find.text('SHOW ALL LODGES'));
    await tester.pumpAndSettle();
    expect(find.text('4 lodges'), findsOneWidget);
  });

  testWidgets('a party too big for the suite cannot continue', (tester) async {
    await show(
      tester,
      const LuxStayReserveScreen(stay: LuxStaySample.mainCamp),
    );
    expect(find.text('Choose a suite that fits your party'), findsNothing);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.bySemanticsLabel('One more adult'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Choose a suite that fits your party'), findsOneWidget);
  });

  StayDraft kalunda() => StayDraft(
    stay: LuxStaySample.mainCamp,
    suite: LuxStaySample.mainCamp.suites.first,
    checkIn: DateTime(2027, 7, 10),
    nights: 2,
    party: const StayParty(),
  );

  testWidgets('review: hold it for the fee, or book in full', (tester) async {
    final draft = kalunda();
    await show(tester, LuxStayCheckoutScreen(draft: draft), height: 3400);
    // Two peak nights for two: 3,340, and 176 in park fees.
    expect(
      find.text('hold now · US\$3,316 after confirmation'),
      findsOneWidget,
    );
    expect(find.text('We secure it for you'), findsOneWidget);

    await tester.tap(find.text('Book in full'));
    await tester.pumpAndSettle();
    expect(draft.payment, StayPayment.full);
    expect(
      find.text('nothing now · within 24 hours of confirmation'),
      findsOneWidget,
    );
    expect(find.text('The lodge confirms your dates'), findsOneWidget);

    await tester.tap(find.text('SEND BOOKING'));
    await tester.pumpAndSettle();
    expect(find.text('Request preview'), findsOneWidget);
    expect(find.text('Awaiting confirmation'), findsOneWidget);
    expect(find.text('Nothing yet'), findsOneWidget);
    expect(find.text('US\$3,516 within 24 hours'), findsOneWidget);
    // A sample lodge says plainly that nothing was sent.
    expect(find.textContaining('was not sent'), findsOneWidget);
  });

  testWidgets('held: the fee is paid and the balance follows confirmation', (
    tester,
  ) async {
    await show(tester, LuxStayRequestedScreen(draft: kalunda()));
    expect(
      find.text('With your hold fee of US\$200, credited to the stay.'),
      findsOneWidget,
    );
    expect(find.text('We are securing it'), findsOneWidget);
    expect(find.text('US\$200 hold fee'), findsOneWidget);
    expect(find.text('US\$3,316 within 24 hours'), findsOneWidget);
  });
}
