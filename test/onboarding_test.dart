import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/auth/notification_primer.dart';
import 'package:luxsav_companion/modules/bottom_tab/bottom_tab_screen.dart';
import 'package:luxsav_companion/modules/onboarding/launch_gate.dart';
import 'package:luxsav_companion/modules/onboarding/luxsav_intro_screen.dart';
import 'package:luxsav_companion/modules/onboarding/personalise_screen.dart';
import 'package:luxsav_companion/modules/onboarding/welcome_screen.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/profile/login_security_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/services/auth_service.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/services/location_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_weather.dart';

AccountController get _me => Get.find<AccountController>();

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// CommonButton clicks 280 ms after the tap, so wait it out.
Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(find.text(label.toUpperCase()));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await SampleData.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    await Get.putAsync<CurrencyController>(
      CurrencyController.init,
      permanent: true,
    );
    Get.put(ShellController(), permanent: true);
  });

  /// A clean phone: nothing saved, every controller fresh.
  Future<void> freshPhone(
    WidgetTester? tester, {
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    Future<void> body() async {
      Get.delete<AccountController>(force: true);
      Get.delete<SavedController>(force: true);
      Get.delete<TravellersController>(force: true);
      Get.delete<PlansController>(force: true);
      Get.delete<TanovaController>(force: true);
      Get.put(await AccountController.init(), permanent: true);
      Get.put(await SavedController.init(), permanent: true);
      Get.put(await TravellersController.init(), permanent: true);
      Get.put(await PlansController.init(), permanent: true);
      AuthService.current = MockAuthService();
      // Today's Near You card: no location, nothing to wait for.
      Get.delete<NearYouController>(force: true);
      final near = NearYouController(
        location: FakeLocationService(
          const LocationFix(LocationStatus.serviceOff),
        ),
        weather: FakeWeatherService(null),
      );
      Get.put(near, permanent: true);
      await near.ensureLoaded();
    }

    if (tester != null) {
      await tester.runAsync(body);
    } else {
      await body();
    }
  }

  group('the dummy sign-in service', () {
    final auth = MockAuthService();

    test(
      'knows a returning traveller however they type their details',
      () async {
        for (final id in [
          'amanda@luxsav.com',
          '  Amanda@LuxSav.com ',
          '+263770000000',
          '+263 77 000 0000',
          '263770000000',
          '0770000000',
        ]) {
          final a = await auth.lookup(id);
          expect(a.returning, isTrue, reason: id);
          expect(a.first, 'Amanda');
          expect(a.last, 'Moyo');
        }
      },
    );

    test('treats anyone else as new', () async {
      for (final id in ['new@person.com', '+263771234567', '0779999999']) {
        expect((await auth.lookup(id)).returning, isFalse, reason: id);
      }
    });

    test('accepts any six digits except the two that show errors', () async {
      final a = MockAuthService();
      expect(await a.verify('x@y.com', '123456'), CodeResult.ok);
      expect(await a.verify('x@y.com', '000000'), CodeResult.wrong);
      expect(await a.verify('x@y.com', '111111'), CodeResult.expired);
      expect(
        await a.verify('x@y.com', '12345'),
        CodeResult.wrong,
        reason: 'too short',
      );
    });

    test('locks after three wrong codes until a new one is sent', () async {
      final a = MockAuthService();
      expect(await a.verify('x@y.com', '000000'), CodeResult.wrong);
      expect(await a.verify('x@y.com', '000000'), CodeResult.wrong);
      expect(await a.verify('x@y.com', '000000'), CodeResult.locked);
      expect(
        await a.verify('x@y.com', '123456'),
        CodeResult.locked,
        reason: 'even a good code',
      );
      await a.sendCode('x@y.com');
      expect(await a.verify('x@y.com', '123456'), CodeResult.ok);
    });

    test('a good code clears earlier mistakes', () async {
      final a = MockAuthService();
      await a.verify('x@y.com', '000000');
      await a.verify('x@y.com', '000000');
      expect(await a.verify('x@y.com', '123456'), CodeResult.ok);
      expect(
        await a.verify('x@y.com', '000000'),
        CodeResult.wrong,
        reason: 'count restarted',
      );
    });

    test(
      'Google and passkey are the returning traveller; Apple is new',
      () async {
        expect((await auth.signInWith(SignInMethod.google)).returning, isTrue);
        expect((await auth.signInWith(SignInMethod.passkey)).first, 'Amanda');
        final apple = await auth.signInWith(SignInMethod.apple);
        expect(apple.returning, isFalse);
        expect(apple.contact, contains('privaterelay'));
      },
    );
  });

  group('the account is kept between launches', () {
    test('starts signed out and not yet welcomed', () async {
      await freshPhone(null);
      expect(_me.signedIn, isFalse);
      expect(_me.onboardingDone, isFalse);
      expect(_me.profile.isEmpty, isTrue);
    });

    test('a sign-in survives a restart, with the name they gave', () async {
      await freshPhone(null);
      await _me.completeSignIn(
        via: SignInMethod.phoneOrEmail,
        contact: '+263771234567',
        name: 'Tariro Chikwanha',
        marketing: true,
      );
      final again = await AccountController.init();
      expect(again.signedIn, isTrue);
      expect(again.name, 'Tariro Chikwanha');
      expect(again.initials, 'TC');
      expect(again.contact, '+263771234567');
      expect(again.method, SignInMethod.phoneOrEmail);
      expect(again.marketing, isTrue);
      expect(
        again.onboardingDone,
        isTrue,
        reason: 'signing in counts as welcomed',
      );
    });

    test('a single name is fine', () async {
      await freshPhone(null);
      await _me.completeSignIn(
        via: SignInMethod.google,
        contact: 'g',
        name: 'Sam',
      );
      expect(_me.first, 'Sam');
      expect(_me.last, '');
      expect(_me.name, 'Sam');
    });

    test('signing out is kept too, but the welcome is not repeated', () async {
      await freshPhone(null);
      await _me.completeSignIn(
        via: SignInMethod.google,
        contact: 'g',
        name: 'A B',
      );
      await _me.signOut();
      final again = await AccountController.init();
      expect(again.signedIn, isFalse);
      expect(again.name, '');
      expect(again.onboardingDone, isTrue);
    });

    test('the profile and the settings are kept', () async {
      await freshPhone(null);
      await _me.finishOnboarding(
        profile: const TravelProfile(
          group: 'family',
          interests: {'safari', 'food'},
          pace: 'relaxed',
        ),
      );
      await _me.completeSignIn(
        via: SignInMethod.google,
        contact: 'g',
        name: 'A B',
      );
      await _me.setBiometrics(true);
      await _me.setPasskey(true);
      final again = await AccountController.init();
      expect(again.profile.group, 'family');
      expect(again.profile.interests, {'safari', 'food'});
      expect(again.profile.pace, 'relaxed');
      expect(again.biometrics, isTrue);
      expect(again.passkey, isTrue);
    });

    test('skipping the questions still counts as welcomed', () async {
      await freshPhone(null);
      await _me.finishOnboarding();
      expect((await AccountController.init()).onboardingDone, isTrue);
      expect(_me.profile.isEmpty, isTrue);
    });

    test(
      'a session an older build left behind does not stop the app opening',
      () async {
        await freshPhone(null, prefs: {'luxsav_session_v1': '{not json'});
        expect(_me.signedIn, isFalse);
      },
    );

    test('deleting the account clears everything kept on the phone', () async {
      await freshPhone(null);
      await _me.completeSignIn(
        via: SignInMethod.google,
        contact: 'g',
        name: 'A B',
      );
      await _me.finishOnboarding(profile: const TravelProfile(group: 'solo'));
      final saved = Get.find<SavedController>();
      await saved.toggle(Catalogue.service('activity-7')!);
      final travellers = Get.find<TravellersController>();
      await travellers.remove('t_priya');
      final plans = Get.find<PlansController>();
      await plans.save(
        plans.byId('sample-vf-friends')!.copyWith(title: 'Edited'),
      );
      expect(saved.items, hasLength(1));

      await _me.deleteAccount();

      expect(_me.signedIn, isFalse);
      expect(_me.onboardingDone, isFalse);
      expect(_me.profile.isEmpty, isTrue);
      expect(saved.items, isEmpty);
      expect(
        travellers.companions.any((t) => t.id == 't_priya'),
        isTrue,
        reason: 'back to the sample circle',
      );
      expect(
        plans.byId('sample-vf-friends')!.title,
        'Victoria Falls with friends',
      );

      // And it stays gone after a restart.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where((k) => k.startsWith('luxsav_')), isEmpty);
      expect((await AccountController.init()).signedIn, isFalse);
      expect((await SavedController.init()).items, isEmpty);
    });
  });

  group('what they tell us seeds the app', () {
    Future<void> withProfile(TravelProfile p) async {
      await freshPhone(null);
      await _me.finishOnboarding(profile: p);
    }

    test('who is coming sets the planner\'s starting party', () async {
      for (final (group, adults, children) in [
        ('solo', 1, 0),
        ('couple', 2, 0),
        ('family', 2, 2),
        ('friends', 4, 0),
        (null, 1, 0), // nothing said: one adult
      ]) {
        await withProfile(TravelProfile(group: group));
        final party = TanovaController().party;
        expect(party.adults, adults, reason: '$group');
        expect(party.children, children, reason: '$group');
      }
      await withProfile(const TravelProfile(group: 'family'));
      expect(
        TanovaController().party.travellers
            .where((t) => t.isChild)
            .map((t) => t.age),
        [8, 5],
      );
    });

    test('how they like to travel decides which option leads', () async {
      List<TanovaOption> build(PlanStyle? preferred) => TanovaPlanner.build(
        destination: Catalogue.destinations.first,
        days: 4,
        party: Party.adults(2),
        budget: 5000,
        start: DateTime(2027, 3, 1),
        preferred: preferred,
      );

      // No preference: the order it always was.
      final usual = build(null);
      expect(usual.map((o) => o.style), TanovaPlanner.styles);
      expect(usual.first.badge, PackageBadge.topPick);
      expect(usual[1].badge, PackageBadge.bestValue);

      final relaxed = build(PlanStyle.relaxed);
      expect(relaxed.first.style, PlanStyle.relaxed);
      expect(relaxed.first.badge, PackageBadge.topPick);
      expect(relaxed.map((o) => o.number), [1, 2, 3, 4, 5]);
      expect(
        relaxed.where((o) => o.badge == PackageBadge.bestValue).single.style,
        PlanStyle.value,
      );
      expect(
        relaxed.map((o) => o.style).toSet(),
        hasLength(5),
        reason: 'still all five',
      );

      // From the profile: relaxed → relaxed, packed → adventure, balanced → none.
      await withProfile(const TravelProfile(pace: 'packed'));
      final c = TanovaController()
        ..destination = Catalogue.destinations.first
        ..dateRange = DateTimeRange(
          start: DateTime(2027, 3, 1),
          end: DateTime(2027, 3, 4),
        );
      expect(c.buildPackages().first.style, PlanStyle.adventure);
      await withProfile(const TravelProfile(pace: 'balanced'));
      expect(
        (TanovaController()
              ..destination = Catalogue.destinations.first
              ..dateRange = DateTimeRange(
                start: DateTime(2027, 3, 1),
                end: DateTime(2027, 3, 4),
              ))
            .buildPackages()
            .first
            .style,
        PlanStyle.balanced,
      );
    });

    test('what they love comes first on Today', () {
      final plain = Catalogue.featured;
      expect(
        Catalogue.featuredFor({}).map((s) => s.id),
        plain.map((s) => s.id),
      );

      final food = Catalogue.featuredFor({'food'});
      expect(food, hasLength(10));
      expect(
        food.first.name + food.first.type,
        matches(
          RegExp(
            r'culinary|food|wine|cooking|market|tasting',
            caseSensitive: false,
          ),
        ),
      );

      final safari = Catalogue.featuredFor({'safari'});
      expect(safari.first.id, isNot(food.first.id));
      expect(safari.every((s) => s.image != null), isTrue);
      // Two interests lift things that match either.
      final both = Catalogue.featuredFor({'safari', 'food'});
      expect(
        both.take(3).map((s) => s.id).toSet().intersection({
          ...safari.take(3).map((s) => s.id),
          ...food.take(3).map((s) => s.id),
        }),
        isNotEmpty,
      );
    });
  });

  group('first launch', () {
    Future<void> pump(WidgetTester tester, Widget home) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(theme: AppTheme.getThemeData, home: home),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'a first run goes from the LuxSav mark to the onboarding films',
      (tester) async {
        await freshPhone(tester);
        await pump(tester, const LaunchGate());
        // The mark shows first; nothing to tap, and it moves on by itself.
        expect(find.byType(LaunchGate), findsOneWidget);
        expect(find.byType(LuxSavIntroScreen), findsNothing);
        await tester.pump(LaunchGate.hold + const Duration(milliseconds: 100));
        await tester.pumpAndSettle();
        expect(find.byType(LuxSavIntroScreen), findsOneWidget);
        expect(find.text('Elegance at\nevery mile'), findsOneWidget);
        expect(find.text('CONTINUE'), findsOneWidget);
        // Skip goes to the last page, where the three ways in are.
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        expect(find.text('PLAN MY FIRST TRIP'), findsOneWidget);
        expect(find.text('SIGN IN'), findsOneWidget);
        expect(find.text('Browse first'), findsOneWidget);
      },
    );

    testWidgets('someone who has been here before goes straight in', (
      tester,
    ) async {
      await freshPhone(tester);
      await tester.runAsync(() => _me.finishOnboarding());
      await pump(tester, const LaunchGate());
      await tester.pump(LaunchGate.hold + const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(BottomTabScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
    });

    testWidgets('Browse first goes in without signing up, and is remembered', (
      tester,
    ) async {
      await freshPhone(tester);
      await pump(tester, const WelcomeScreen());
      await _tap(tester, find.text('Browse first'));
      expect(find.byType(BottomTabScreen), findsOneWidget);
      expect(_me.signedIn, isFalse);
      expect(_me.onboardingDone, isTrue);
      expect(
        (await tester.runAsync(AccountController.init))!.onboardingDone,
        isTrue,
      );
    });

    testWidgets('Sign in on the welcome screen opens the sign-in sheet', (
      tester,
    ) async {
      await freshPhone(tester);
      await pump(tester, const WelcomeScreen());
      await _tapButton(tester, 'Sign in');
      expect(find.byType(AuthSheet), findsOneWidget);
      expect(find.text('Log in or sign up'), findsOneWidget);
      await _tap(tester, find.byIcon(Icons.close));
      expect(find.byType(WelcomeScreen), findsOneWidget);
    });

    testWidgets('three taps make the app theirs, and they land on Tanova', (
      tester,
    ) async {
      await freshPhone(tester);
      await pump(tester, const PersonaliseScreen());

      expect(find.text('Who do you usually travel with?'), findsOneWidget);
      await _tap(tester, find.text('Family with kids'));
      await _tapButton(tester, 'Next');

      expect(find.text('What do you love?'), findsOneWidget);
      await _tap(tester, find.text('Safari'));
      await _tap(tester, find.text('Food and wine'));
      await _tapButton(tester, 'Next');

      expect(find.text('How do you like to travel?'), findsOneWidget);
      await _tap(tester, find.text('Relaxed'));
      await _tapButton(tester, 'Start planning');

      expect(_me.onboardingDone, isTrue);
      expect(_me.profile.group, 'family');
      expect(_me.profile.interests, {'safari', 'food'});
      expect(_me.profile.pace, 'relaxed');
      expect(Get.find<ShellController>().tab, ShellTab.tanova);
      expect(find.byType(BottomTabScreen), findsOneWidget);
    });

    testWidgets('every question can be skipped, and Back works', (
      tester,
    ) async {
      await freshPhone(tester);
      await pump(tester, const PersonaliseScreen());
      await _tapButton(tester, 'Next');
      expect(find.text('What do you love?'), findsOneWidget);
      await _tap(tester, find.byIcon(Icons.arrow_back));
      expect(find.text('Who do you usually travel with?'), findsOneWidget);

      await _tap(tester, find.text('Skip'));
      expect(_me.onboardingDone, isTrue);
      expect(_me.profile.isEmpty, isTrue);
      expect(find.byType(BottomTabScreen), findsOneWidget);
    });

    testWidgets('a choice can be taken back', (tester) async {
      await freshPhone(tester);
      await pump(tester, const PersonaliseScreen());
      await _tap(tester, find.text('Just me'));
      await _tap(tester, find.text('Just me'));
      await _tap(tester, find.text('Skip'));
      expect(_me.profile.group, isNull);
    });
  });

  group('signing in', () {
    Future<void> open(
      WidgetTester tester, {
      String? reason,
      void Function(bool)? onResult,
    }) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    // (Awaited first: `onResult?.call(await …)` would skip the
                    // await, and never open the sheet, when there is no callback.)
                    final ok = await AuthSheet.show(context, reason: reason);
                    onResult?.call(ok);
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> typeContact(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      await _tapButton(tester, 'Continue');
    }

    Future<void> typeCode(WidgetTester tester, String code) async {
      await tester.enterText(find.byType(TextField), code);
      await tester.pumpAndSettle();
    }

    testWidgets(
      'a returning traveller: number or email, a code, and they are in',
      (tester) async {
        await freshPhone(tester);
        bool? result;
        await open(
          tester,
          reason: 'Sign in to save your trip.',
          onResult: (r) => result = r,
        );
        expect(find.text('Sign in to save your trip.'), findsOneWidget);

        await typeContact(tester, 'amanda@luxsav.com');
        expect(find.text('Enter the 6-digit code'), findsOneWidget);
        expect(find.text('Sent to amanda@luxsav.com'), findsOneWidget);
        // The code goes in on the last digit, with no button to press.
        await typeCode(tester, '482913');

        // Amanda is recognised, so no name is asked for; Face ID is offered once.
        expect(find.text('Turn on Face ID?'), findsOneWidget);
        expect(_me.signedIn, isTrue);
        expect(_me.name, 'Amanda Moyo');
        await _tap(tester, find.text('Not now'));

        expect(result, isTrue);
        expect(_me.biometrics, isFalse);
        expect(find.byType(AuthSheet), findsNothing);
        // They came to do something, so no extra note gets in the way of it.
        expect(find.textContaining('Kept'), findsNothing);
      },
    );

    testWidgets('a plain sign-in says what they kept from before', (
      tester,
    ) async {
      await freshPhone(tester);
      await open(tester);
      await tester.tap(find.text('Use a passkey'));
      await tester.pumpAndSettle();
      // What they did as a guest is theirs now: the two sample drafts.
      expect(find.text('Kept 2 drafts and 0 saved places.'), findsOneWidget);
    });

    testWidgets('saved places count in the message that nothing was lost', (
      tester,
    ) async {
      await freshPhone(tester);
      await tester.runAsync(
        () => Get.find<SavedController>().toggle(
          Catalogue.service('activity-7')!,
        ),
      );
      await open(tester);
      await tester.tap(find.text('Use a passkey'));
      await tester.pumpAndSettle();
      expect(find.text('Kept 2 drafts and 1 saved place.'), findsOneWidget);
    });

    testWidgets('a wrong code says so, and the right one still works', (
      tester,
    ) async {
      await freshPhone(tester);
      await open(tester);
      await typeContact(tester, 'amanda@luxsav.com');
      await typeCode(tester, '000000');
      expect(
        find.text('That code isn’t right. Check it and try again.'),
        findsOneWidget,
      );
      expect(_me.signedIn, isFalse);
      await typeCode(tester, '123456');
      expect(_me.signedIn, isTrue);
      await _tap(tester, find.text('Not now'));
    });

    testWidgets('an expired code offers a new one', (tester) async {
      await freshPhone(tester);
      await open(tester);
      await typeContact(tester, 'amanda@luxsav.com');
      await typeCode(tester, '111111');
      expect(find.text('That code has expired.'), findsOneWidget);
      await _tapButton(tester, 'Send a new code');
      expect(find.text('That code has expired.'), findsNothing);
      await typeCode(tester, '123456');
      expect(_me.signedIn, isTrue);
      await _tap(tester, find.text('Not now'));
    });

    testWidgets('three wrong codes lock it until a new one is sent', (
      tester,
    ) async {
      await freshPhone(tester);
      await open(tester);
      await typeContact(tester, 'amanda@luxsav.com');
      await typeCode(tester, '000000');
      await typeCode(tester, '000000');
      await typeCode(tester, '000000');
      expect(
        find.text('Too many tries. Send a new code to try again.'),
        findsOneWidget,
      );
      expect(_me.signedIn, isFalse);
      await _tapButton(tester, 'Send a new code');
      await typeCode(tester, '123456');
      expect(_me.signedIn, isTrue);
      await _tap(tester, find.text('Not now'));
    });

    testWidgets('a wrong address can be changed from the code step', (
      tester,
    ) async {
      await freshPhone(tester);
      await open(tester);
      await typeContact(tester, 'typo@luxsav.com');
      expect(find.text('Sent to typo@luxsav.com'), findsOneWidget);
      await _tap(tester, find.text('Wrong number or email? Change it'));
      expect(find.text('Log in or sign up'), findsOneWidget);
      await _tap(tester, find.byIcon(Icons.close));
    });

    testWidgets('someone new gives their name, then is in', (tester) async {
      await freshPhone(tester);
      await open(tester);
      // A local number: the country picker appears, and the number is sent with it.
      await tester.enterText(find.byType(TextField), '0771234567');
      await tester.pump();
      expect(find.text('+263'), findsOneWidget);
      await _tapButton(tester, 'Continue');
      expect(find.text('Sent to +263771234567'), findsOneWidget);
      await typeCode(tester, '246810');

      expect(find.text('Nice to meet you'), findsOneWidget);
      expect(
        _me.signedIn,
        isFalse,
        reason: 'not until they have said who they are',
      );
      // First name is needed, last name isn't; marketing is off unless they tick it.
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(
                    of: find.text('CONTINUE'),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        lessThan(1),
      );
      await tester.enterText(find.byType(TextField).at(0), 'Tariro');
      await tester.enterText(find.byType(TextField).at(1), 'Chikwanha');
      await tester.pump();
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse,
      );
      await _tapButton(tester, 'Continue');

      expect(_me.signedIn, isTrue);
      expect(_me.name, 'Tariro Chikwanha');
      expect(_me.contact, '+263771234567');
      expect(_me.marketing, isFalse);
      // Face ID, turned on this time.
      await _tapButton(tester, 'Turn on');
      expect(_me.biometrics, isTrue);
      expect(find.byType(AuthSheet), findsNothing);
    });

    testWidgets('an international number keeps its own country code', (
      tester,
    ) async {
      await freshPhone(tester);
      await open(tester);
      await tester.enterText(find.byType(TextField), '+44 7700 900123');
      await tester.pump();
      expect(
        find.text('+263'),
        findsNothing,
        reason: 'no picker when the code is typed',
      );
      await _tapButton(tester, 'Continue');
      expect(find.text('Sent to +447700900123'), findsOneWidget);
      await _tap(tester, find.byIcon(Icons.close));
    });

    testWidgets(
      'Continue waits for something that looks like a number or email',
      (tester) async {
        await freshPhone(tester);
        await open(tester);
        for (final bad in ['abc', '12345', 'a@b', '']) {
          await tester.enterText(find.byType(TextField), bad);
          await tester.pump();
          await tester.tap(find.text('CONTINUE'));
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            find.text('Enter the 6-digit code'),
            findsNothing,
            reason: '"$bad"',
          );
        }
        await _tap(tester, find.byIcon(Icons.close));
      },
    );

    testWidgets('Google is one tap for a returning traveller', (tester) async {
      await freshPhone(tester);
      await open(tester);
      await _tap(tester, find.text('Continue with Google'));
      expect(_me.signedIn, isTrue);
      expect(_me.method, SignInMethod.google);
      expect(_me.name, 'Amanda Moyo');
      await _tap(tester, find.text('Not now'));
    });

    testWidgets('Apple is new, so it asks for a name', (tester) async {
      await freshPhone(tester);
      await open(tester);
      await _tap(tester, find.text('Continue with Apple'));
      expect(find.text('Nice to meet you'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'Sam');
      await tester.pump();
      await _tapButton(tester, 'Continue');
      expect(_me.method, SignInMethod.apple);
      expect(_me.name, 'Sam');
      await _tap(tester, find.text('Not now'));
    });

    testWidgets('a passkey signs in with no code and no Face ID question', (
      tester,
    ) async {
      await freshPhone(tester);
      bool? result;
      await open(tester, onResult: (r) => result = r);
      await _tap(tester, find.text('Use a passkey'));
      expect(result, isTrue);
      expect(_me.signedIn, isTrue);
      expect(_me.passkey, isTrue);
      expect(find.text('Turn on Face ID?'), findsNothing);
    });

    testWidgets('closing the sheet signs nobody in', (tester) async {
      await freshPhone(tester);
      bool? result;
      await open(tester, onResult: (r) => result = r);
      await _tap(tester, find.byIcon(Icons.close));
      expect(result, isFalse);
      expect(_me.signedIn, isFalse);
    });

    testWidgets('Face ID is not offered again to someone who has it on', (
      tester,
    ) async {
      await freshPhone(tester);
      await tester.runAsync(() => _me.setBiometrics(true));
      await open(tester);
      await _tap(tester, find.text('Continue with Google'));
      expect(find.text('Turn on Face ID?'), findsNothing);
      expect(_me.signedIn, isTrue);
    });
  });

  group('sign-in when it is needed', () {
    Future<void> pumpButton(
      WidgetTester tester,
      VoidCallback onDone, {
      String reason = 'Sign in to book your trip.',
    }) async {
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      AuthGate.run(context, reason: reason, action: onDone),
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('signed in, it just happens', (tester) async {
      await freshPhone(tester);
      await tester.runAsync(
        () => _me.completeSignIn(
          via: SignInMethod.google,
          contact: 'g',
          name: 'A B',
        ),
      );
      var ran = 0;
      await pumpButton(tester, () => ran++);
      await _tap(tester, find.text('go'));
      expect(ran, 1);
      expect(find.byType(AuthSheet), findsNothing);
    });

    testWidgets(
      'signed out, they sign in and carry on with what they were doing',
      (tester) async {
        await freshPhone(tester);
        var ran = 0;
        await pumpButton(tester, () => ran++);
        await _tap(tester, find.text('go'));
        expect(ran, 0, reason: 'not yet');
        expect(find.text('Sign in to book your trip.'), findsOneWidget);

        await _tap(tester, find.text('Use a passkey'));
        expect(ran, 1);
      },
    );

    testWidgets('and if they change their mind, nothing happens', (
      tester,
    ) async {
      await freshPhone(tester);
      var ran = 0;
      await pumpButton(tester, () => ran++);
      await _tap(tester, find.text('go'));
      await _tap(tester, find.byIcon(Icons.close));
      expect(ran, 0);
    });

    testWidgets('saving a trip asks them to sign in, then saves it', (
      tester,
    ) async {
      await freshPhone(tester);
      tester.view.physicalSize = const Size(1000, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final draft = TanovaPlanner.build(
        destination: Catalogue.destinations.first,
        days: 3,
        party: Party.adults(2),
        budget: 5000,
        start: DateTime(2027, 3, 1),
      ).first.plan;
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.getThemeData,
          home: PlanEditorScreen(plan: draft),
        ),
      );
      await tester.pumpAndSettle();
      final plans = Get.find<PlansController>();
      expect(plans.byId(draft.id), isNull);

      await _tap(tester, find.text('Save plan'));
      expect(find.text('Sign in to save your trip.'), findsOneWidget);
      expect(
        plans.byId(draft.id),
        isNull,
        reason: 'not before they have signed in',
      );

      await _tap(tester, find.text('Use a passkey'));
      expect(plans.byId(draft.id), isNotNull);
      expect(find.text('Saved to your trips'), findsOneWidget);
    });
  });

  group('the account screens', () {
    Future<void> pump(WidgetTester tester, Widget home) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(theme: AppTheme.getThemeData, home: home),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'Login and security shows how they signed in, and settings stick',
      (tester) async {
        await freshPhone(tester);
        await tester.runAsync(
          () => _me.completeSignIn(
            via: SignInMethod.google,
            contact: 'amanda@luxsav.com',
            name: 'Amanda Moyo',
          ),
        );
        await pump(tester, const LoginSecurityScreen());
        expect(find.text('amanda@luxsav.com'), findsOneWidget);
        expect(find.text('Signed in with Google'), findsOneWidget);

        await _tap(tester, find.text('Face ID'));
        expect(_me.biometrics, isTrue);
        await _tap(tester, find.text('Trip ideas and offers'));
        expect(_me.marketing, isTrue);
        await _tap(tester, find.text('Face ID'));
        expect(_me.biometrics, isFalse);
      },
    );

    testWidgets('Sign out signs out, and goes back', (tester) async {
      await freshPhone(tester);
      await tester.runAsync(
        () => _me.completeSignIn(
          via: SignInMethod.google,
          contact: 'g',
          name: 'A B',
        ),
      );
      await pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Get.to(() => const LoginSecurityScreen()),
            child: const Text('open'),
          ),
        ),
      );
      await _tap(tester, find.text('open'));
      await _tap(tester, find.text('Sign out'));
      expect(_me.signedIn, isFalse);
      expect(find.byType(LoginSecurityScreen), findsNothing);
    });

    testWidgets('Delete account asks first, and cancelling deletes nothing', (
      tester,
    ) async {
      await freshPhone(tester);
      await tester.runAsync(
        () => _me.completeSignIn(
          via: SignInMethod.google,
          contact: 'g',
          name: 'A B',
        ),
      );
      await pump(tester, const LoginSecurityScreen());
      await _tap(tester, find.text('Delete account'));
      expect(find.text('Delete your account?'), findsOneWidget);
      await _tap(tester, find.text('Cancel'));
      expect(_me.signedIn, isTrue);
    });

    testWidgets(
      'Delete account removes everything and starts again at the welcome screen',
      (tester) async {
        await freshPhone(tester);
        await tester.runAsync(() async {
          await _me.completeSignIn(
            via: SignInMethod.google,
            contact: 'g',
            name: 'A B',
          );
          await Get.find<SavedController>().toggle(
            Catalogue.service('activity-7')!,
          );
        });
        await pump(tester, const LoginSecurityScreen());
        await _tap(tester, find.text('Delete account'));
        await _tap(tester, find.text('Delete everything'));

        expect(find.byType(WelcomeScreen), findsOneWidget);
        expect(_me.signedIn, isFalse);
        expect(_me.onboardingDone, isFalse);
        expect(Get.find<SavedController>().items, isEmpty);
      },
    );
  });

  group('asking about notifications', () {
    testWidgets('once, with the reason, and not again', (tester) async {
      await freshPhone(tester);
      Future<void> pump() async {
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.getThemeData,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => NotificationPrimer.maybeAsk(context),
                child: const Text('ask'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pump();
      await _tap(tester, find.text('ask'));
      expect(find.text('Stay in the loop'), findsOneWidget);
      expect(find.text('ALLOW NOTIFICATIONS'), findsOneWidget);
      await _tap(tester, find.text('Not now'));
      expect(_me.notificationsAsked, isTrue);

      await _tap(tester, find.text('ask'));
      expect(
        find.text('Stay in the loop'),
        findsNothing,
        reason: 'we only ask once',
      );
      expect(
        (await tester.runAsync(AccountController.init))!.notificationsAsked,
        isTrue,
      );
    });
  });
}
