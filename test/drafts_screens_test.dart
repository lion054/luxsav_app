import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/plan_repository.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/profile/about_screen.dart';
import 'package:luxsav_companion/modules/profile/notifications_screen.dart';
import 'package:luxsav_companion/modules/saved/saved_section.dart';
import 'package:luxsav_companion/modules/trips/trip_import_screen.dart';
import 'package:luxsav_companion/modules/trips/trips_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repo implements PlanRepository {
  _Repo(this.plans);
  final List<TripPlan> plans;
  @override
  Future<List<TripPlan>> load() async => [...plans];
  @override
  Future<void> save(TripPlan plan) async {}
  @override
  Future<void> delete(String id) async {}
  @override
  Future<void> clear() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TripPlan draft;
  late TripPlan booked;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await SampleData.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    await Get.putAsync<SavedController>(SavedController.init, permanent: true);
    await Get.putAsync<CurrencyController>(
      CurrencyController.init,
      permanent: true,
    );
    Get.put(ShellController(), permanent: true);
    Get.put(AccountController(), permanent: true);
    final plans = [
      for (final j in SampleData.planJson)
        TripPlan.fromJson(j, known: SampleData.travellers),
    ];
    draft = plans.firstWhere((p) => p.id == 'sample-singapore-draft');
    booked = plans.firstWhere((p) => p.id == 'sample-zanzibar-family');
    Get.put(await PlansController.init(_Repo(plans)), permanent: true);
    TripImportScreen.cameraEnabled = false;
  });

  Future<void> show(
    WidgetTester tester,
    Widget Function(AnimationController) screen,
  ) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = AnimationController(
      vsync: tester,
      duration: const Duration(milliseconds: 400),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.getThemeData,
        home: Scaffold(body: screen(controller)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a draft is in Saved, not in Trips', (tester) async {
    await show(tester, (c) => TripsScreen(animationController: c));
    expect(find.text('Trips'), findsWidgets);
    expect(
      find.text(draft.title),
      findsNothing,
      reason: 'drafts are not trips',
    );
    expect(find.textContaining(booked.title), findsWidgets);

    await show(tester, (_) => const SavedSection());
    expect(find.text('Trip drafts'), findsOneWidget);
    expect(find.text(draft.title), findsOneWidget);
    expect(
      find.text(booked.title),
      findsNothing,
      reason: 'a booked trip is not a draft',
    );
  });

  testWidgets('a draft can be removed from Saved', (tester) async {
    await show(tester, (_) => const SavedSection());
    await tester.tap(find.text('Remove draft').first);
    await tester.pumpAndSettle();
    expect(find.text('Remove this draft?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text(draft.title), findsOneWidget, reason: 'cancel keeps it');
  });

  testWidgets('with only drafts, Trips points to them', (tester) async {
    final store = await PlansController.init(_Repo([draft]));
    Get.replace<PlansController>(store);
    await show(tester, (c) => TripsScreen(animationController: c));
    expect(find.text('No booked trips yet'), findsOneWidget);
    expect(find.text('See my drafts'), findsOneWidget);
    expect(find.text(draft.title), findsNothing);
    Get.replace<PlansController>(
      await PlansController.init(
        _Repo([
          for (final j in SampleData.planJson)
            TripPlan.fromJson(j, known: SampleData.travellers),
        ]),
      ),
    );
  });

  testWidgets('the inbox lists notifications, and reading clears the badge', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final inbox = NotificationsController();
    Get.put(inbox, permanent: true);
    addTearDown(() => Get.delete<NotificationsController>(force: true));
    await inbox.welcome();
    await inbox.bookingConfirmed(booked, 'LX-2026-0421');

    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.getThemeData,
        home: const NotificationsScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(find.text('Welcome to LuxSav'), findsOneWidget);
    expect(find.text('2 new'), findsOneWidget);
    expect(
      find.text('Choose what Tanova tells you, and when.'),
      findsNothing,
      reason: 'the inbox is notifications, not settings',
    );

    await tester.tap(find.byTooltip('Mark all as read'));
    await tester.pumpAndSettle();
    expect(inbox.unread, 0);
    expect(find.text('Earlier'.toUpperCase()), findsOneWidget);
  });

  testWidgets(
    'the inbox says so when it is empty, and settings are one tap away',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      Get.put(NotificationsController(), permanent: true);
      addTearDown(() => Get.delete<NotificationsController>(force: true));
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: const NotificationsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('You’re all caught up'), findsOneWidget);
      await tester.tap(find.byTooltip('Notification settings'));
      await tester.pumpAndSettle();
      expect(find.text('Trip updates'), findsOneWidget);
      expect(find.text('Reminders before pickup'), findsOneWidget);
    },
  );

  testWidgets('About shows the logos and the policies', (tester) async {
    tester.view.physicalSize = const Size(400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.getThemeData, home: const AboutScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('LuxSav'), findsWidgets);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName.endsWith('tsoka_logo.png'),
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName.endsWith('peachpy_logo.png'),
      ),
      findsOneWidget,
    );
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('What’s what'), findsOneWidget);
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.text('Your location'), findsOneWidget);
    expect(find.text('Your camera'), findsOneWidget);
  });
}
