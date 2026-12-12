// A layout audit: every screen and sheet, at several phone widths and text
// sizes, with the app's real fonts, looking for overflow (text or content
// spilling past its box). Images and icon fonts are not loaded, so this checks
// text layout, not pictures; the screenshots cover those.
//
// Run it and read the printed report:
//   flutter test test/layout_audit_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:luxsav_companion/modules/club/luxury_club_sheet.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/sample_data.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/logic/controllers/saved_controller.dart';
import 'package:luxsav_companion/logic/controllers/shell_controller.dart';
import 'package:luxsav_companion/logic/controllers/theme_provider.dart';
import 'package:luxsav_companion/logic/controllers/travellers_controller.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/auth/customer_auth_sheet.dart';
import 'package:luxsav_companion/modules/booking/payment_wait_sheet.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/modules/booking/booking_confirmation_screen.dart';
import 'package:luxsav_companion/modules/booking/booking_screen.dart';
import 'package:luxsav_companion/modules/bottom_tab/bottom_tab_screen.dart';
import 'package:luxsav_companion/modules/discover/country_screen.dart';
import 'package:luxsav_companion/modules/discover/destination_chat_screen.dart';
import 'package:luxsav_companion/modules/discover/destination_screen.dart';
import 'package:luxsav_companion/modules/discover/image_viewer_screen.dart';
import 'package:luxsav_companion/modules/discover/search_screen.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';
import 'package:luxsav_companion/modules/discover/service_list_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_checkout_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_curate_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart'
    show StayDraft, StayOccasion, StayParty;
import 'package:luxsav_companion/modules/luxstay/luxstay_occasion_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_reserve_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_sample.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_suite_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart'
    show seasonColor;
import 'package:luxsav_companion/modules/luxstay/luxstays_screen.dart';
import 'package:luxsav_companion/modules/onboarding/personalise_screen.dart';
import 'package:luxsav_companion/modules/onboarding/welcome_screen.dart';
import 'package:luxsav_companion/modules/plan/day_context.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/profile/about_screen.dart';
import 'package:luxsav_companion/modules/profile/country_screen.dart'
    as profile;
import 'package:luxsav_companion/modules/profile/currency_screen.dart';
import 'package:luxsav_companion/modules/profile/hepl_center_screen.dart';
import 'package:luxsav_companion/modules/profile/login_security_screen.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:luxsav_companion/modules/plan/share_trip_sheet.dart';
import 'package:luxsav_companion/modules/profile/notification_settings_screen.dart';
import 'package:luxsav_companion/modules/profile/notifications_screen.dart';
import 'package:luxsav_companion/modules/profile/policy_screen.dart';
import 'package:luxsav_companion/modules/trips/trip_import_screen.dart';
import 'package:luxsav_companion/services/weather_service.dart';
import 'package:luxsav_companion/widgets/lux_pickers.dart';
import 'package:luxsav_companion/modules/profile/settings_screen.dart';
import 'package:luxsav_companion/modules/profile/travel_companions_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/day_options_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/plan_my_day_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_chat_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/modules/tanova/tanova_day_trips_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_results_screen.dart';
import 'package:luxsav_companion/modules/trips/rate_sheet.dart';
import 'package:luxsav_companion/modules/today/restaurant_sheet.dart';
import 'package:luxsav_companion/models/restaurant.dart';
import 'package:luxsav_companion/modules/wallet/scan_pass_screen.dart';
import 'package:luxsav_companion/logic/controllers/scanned_passes_controller.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/location_service.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_weather.dart';

Future<void> _loadFonts() async {
  Future<ByteData> bytes(String f) async => ByteData.view(
    Uint8List.fromList(await File('assets/fonts/$f').readAsBytes()).buffer,
  );
  final inter = FontLoader('Inter');
  for (final f in [
    'Inter-400.ttf',
    'Inter-500.ttf',
    'Inter-600.ttf',
    'Inter-700.ttf',
  ]) {
    inter.addFont(bytes(f));
  }
  await inter.load();
  final serif = FontLoader('CormorantGaramond');
  for (final f in [
    'CormorantGaramond-300.ttf',
    'CormorantGaramond-400.ttf',
    'CormorantGaramond-400-Italic.ttf',
    'CormorantGaramond-500.ttf',
    'CormorantGaramond-600.ttf',
  ]) {
    serif.addFont(bytes(f));
  }
  await serif.load();
}

final _placeNow = DateTime.utc(2026, 9, 20, 9, 10);

/// Shows a sheet as soon as the screen is up.
class _SheetHost extends StatefulWidget {
  const _SheetHost(this.open);

  final void Function(BuildContext) open;

  @override
  State<_SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<_SheetHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.open(context);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand());
}

/// The forecast the audit runs on, kept while one screen does without it.
WeatherSnapshot? _forecast;

/// A stay part-way through the LuxStays booking path.
StayDraft _stay() => StayDraft(
  stay: LuxStaySample.mainCamp,
  suite: LuxStaySample.mainCamp.suites.first,
  checkIn: DateTime(2027, 2, 12),
  nights: 3,
  party: const StayParty(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final findings =
      <String, Map<String, Set<String>>>{}; // screen -> where -> sizes

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'luxsav_meet_tanova_v1': true});
    await _loadFonts();
    await Catalogue.load();
    await SampleData.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
    await Get.putAsync<ThemeController>(ThemeController.init, permanent: true);
    await Get.putAsync<SavedController>(SavedController.init, permanent: true);
    await Get.putAsync<CurrencyController>(
      CurrencyController.init,
      permanent: true,
    );
    await Get.putAsync<PlansController>(PlansController.init, permanent: true);
    await Get.putAsync<TravellersController>(
      TravellersController.init,
      permanent: true,
    );
    Get.put(ShellController(), permanent: true);
    Get.put(AccountController(), permanent: true);
    final club = await LuxuryClubController.start(_ShowcaseStore());
    for (var i = 0; i < PlanQuota.perWeek; i++) {
      await club.recordPlan(PlanKind.trip);
    }
    Get.put(club, permanent: true);
    NearYouController.tickerEnabled = false;
    final near = NearYouController(
      location: FakeLocationService(
        LocationFix(
          LocationStatus.granted,
          Catalogue.destinations.first.location,
        ),
      ),
      weather: FakeWeatherService(fakeWeather(placeNow: _placeNow)),
      clock: () => _placeNow.subtract(const Duration(hours: 2)),
    );
    Get.put(near, permanent: true);
    await near.ensureLoaded();
  });

  Destination dest(String n) =>
      Catalogue.destinations.firstWhere((d) => d.name == n);
  ServiceItem service(String city) =>
      Catalogue.services(
        category: ServiceCategory.activity,
        destinationId: dest(city).id,
      ).firstWhere(
        (s) => s.image != null,
        orElse: () => Catalogue.services(
          category: ServiceCategory.activity,
          destinationId: dest(city).id,
        ).first,
      );

  final screens = <String, Widget Function()>{
    'welcome': () => const WelcomeScreen(),
    'personalise': () => const PersonaliseScreen(),
    'tab: home': () {
      Get.find<ShellController>().tab = ShellTab.home;
      return const BottomTabScreen();
    },
    'tab: discover': () {
      Get.find<ShellController>().tab = ShellTab.discover;
      return const BottomTabScreen();
    },
    'tab: tanova': () {
      Get.find<ShellController>().tab = ShellTab.tanova;
      return const BottomTabScreen();
    },
    'tab: tanova (day-trip form)': () {
      Get.find<ShellController>().tab = ShellTab.tanova;
      Get.put(TanovaController(), permanent: true)
        ..setTripType(TripType.dayTrip)
        ..pickDestination(dest('Victoria Falls'))
        ..setTheme(DayTheme.dinnerDate);
      return const BottomTabScreen();
    },
    'tab: trips': () {
      Get.find<ShellController>().tab = ShellTab.trips;
      return const BottomTabScreen();
    },
    'tab: account': () {
      Get.find<ShellController>().tab = ShellTab.account;
      return const BottomTabScreen();
    },
    'luxstays: all lodges': () =>
        const LuxStaysScreen(stays: LuxStaySample.all),
    'luxstays: lodge': () => const LuxStayScreen(stay: LuxStaySample.mainCamp),
    'luxstays: lodge, long names': () =>
        const LuxStayScreen(stay: LuxStaySample.tomsLittleHide),
    'luxstays: suite': () => LuxSuiteScreen(
      stay: LuxStaySample.mainCamp,
      suite: LuxStaySample.mainCamp.suites.last,
    ),
    'luxstays: reserve': () =>
        const LuxStayReserveScreen(stay: LuxStaySample.mainCamp),
    'luxstays: occasion': () => LuxStayOccasionScreen(
      draft: _stay()..occasion = StayOccasion.honeymoon,
    ),
    'luxstays: days': () => LuxStayCurateScreen(draft: _stay()..magicTouch()),
    'luxstays: review': () => LuxStayCheckoutScreen(
      draft: _stay()
        ..occasion = StayOccasion.honeymoon
        ..note = 'One of us is vegetarian, and we arrive late.'
        ..magicTouch(),
    ),
    'luxstays: requested': () => LuxStayRequestedScreen(draft: _stay()),
    'sheet: stay dates': () => _SheetHost(
      (c) => LuxDatePicker.pickRange(
        c,
        first: DateTime(2026, 9, 20),
        last: DateTime(2028, 3, 20),
        initial: DateTimeRange(
          start: DateTime(2026, 10, 1),
          end: DateTime(2026, 10, 2),
        ),
        minNights: 2,
        shortNote: 'Kalunda River Reserve asks for 2 nights or more.',
        dayDot: (d) => seasonColor(LuxStaySample.mainCamp.seasonOn(d)),
        legend: [
          for (final season in LuxStaySample.mainCamp.seasons)
            (seasonColor(season), '${season.name} US\$1,850'),
        ],
      ),
    ),
    'plan my day: no forecast': () {
      // A place whose weather didn't arrive: the page says so and offers
      // the way on, instead of one line and nothing to do.
      final near = Get.find<NearYouController>();
      _forecast ??= near.weather;
      near
        ..weather = null
        ..status = NearYouStatus.weatherUnavailable;
      addTearDown(
        () => near
          ..weather = _forecast
          ..status = NearYouStatus.ready,
      );
      return const PlanMyDayScreen(whiteLabel: true);
    },
    'search': () => const SearchScreen(),
    'country (discover)': () =>
        CountryScreen(country: Catalogue.countries.first),
    'destination: Victoria Falls': () =>
        DestinationScreen(destination: dest('Victoria Falls')),
    'destination: Harare': () => DestinationScreen(destination: dest('Harare')),
    'service list': () =>
        const ServiceListScreen(category: ServiceCategory.activity),
    'service detail: Victoria Falls': () =>
        ServiceDetailScreen(item: service('Victoria Falls')),
    'service detail: Harare': () =>
        ServiceDetailScreen(item: service('Harare')),
    'service detail: stay': () => ServiceDetailScreen(
      item: Catalogue.services(
        category: ServiceCategory.stay,
        destinationId: dest('Victoria Falls').id,
      ).first,
    ),
    'service detail: transport': () => ServiceDetailScreen(
      item: Catalogue.services(
        category: ServiceCategory.transport,
        destinationId: dest('Victoria Falls').id,
      ).first,
    ),
    'image viewer': () =>
        ImageViewerScreen(images: [dest('Victoria Falls').image!]),
    'destination chat': () =>
        DestinationChatScreen(destination: dest('Victoria Falls')),
    'tanova chat': () => const TanovaChatScreen(),
    'tanova results': () => TanovaResultsScreen(
      packages: TanovaPlanner.build(
        destination: dest('Victoria Falls'),
        days: 4,
        party: Party.adults(2),
        budget: 3000,
        start: DateTime(2026, 10, 12),
      ),
      readyMade: Catalogue.services(
        category: ServiceCategory.package,
        destinationId: dest('Victoria Falls').id,
      ).take(5).toList(),
    ),
    'tanova day trips': () => TanovaDayTripsScreen(
      destination: dest('Victoria Falls'),
      items: Catalogue.services(
        category: ServiceCategory.activity,
        destinationId: dest('Victoria Falls').id,
      ).take(6).toList(),
    ),
    'tanova day trips: dinner date': () => TanovaDayTripsScreen(
      destination: dest('Victoria Falls'),
      items: Catalogue.services(
        category: ServiceCategory.activity,
        destinationId: dest('Victoria Falls').id,
      ).take(4).toList(),
      theme: DayTheme.dinnerDate,
      meals: Catalogue.restaurantsFor(
        dest('Victoria Falls').id,
      ).take(6).toList(),
    ),
    'tanova day trips: only meals': () => TanovaDayTripsScreen(
      destination: dest('Victoria Falls'),
      items: const [],
      day: DateTime(2026, 10, 12),
      party: Party.adults(2),
      theme: DayTheme.nightOut,
      windowLabel: 'Evening 17:00 – 22:00',
      meals: Catalogue.restaurantsFor(
        dest('Victoria Falls').id,
      ).take(6).toList(),
      onSeeFullDay: () {},
    ),
    'day options: dinner date': () {
      final req = DayRequest(
        destination: dest('Victoria Falls'),
        party: Party.adults(2),
        when: DayWhen.evening,
        theme: DayTheme.dinnerDate,
        title: 'Dinner date in Victoria Falls',
      );
      return DayOptionsScreen(
        request: req,
        options: DayPlanner.build(
          req,
          fakeWeather(placeNow: _placeNow),
          _placeNow,
        ),
      );
    },
    'restaurant': () => RestaurantScreen(
      restaurant: Catalogue.restaurantsFor(dest('Victoria Falls').id).first,
    ),
    'restaurant: everything known': () => RestaurantScreen(
      placeNow: _placeNow,
      restaurant: Restaurant.fromJson({
        'id': -4,
        'name': 'The Lookout Café at the Edge of the Batoka Gorge',
        'cuisine': 'African, Mediterranean, Steak house',
        'price_band': 3,
        'price_text': 'About US\$35 per person',
        'summary': 'Tables on a deck over the gorge, with the bridge in view.',
        'hours_by_day': {
          for (final d in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat'])
            d: '07:30-22:00',
          'sun': null,
        },
        'phone': '+263 77 000 0000',
        'whatsapp': '+263 77 000 0000',
        'email': 'hello@example.com',
        'url': 'https://example.com',
        'menu_url': 'https://example.com/menu',
        'dietary': ['Vegetarian', 'Vegan', 'Halal'],
        'delivery': true,
        'takeaway': true,
        'outdoor': true,
        'menu': [
          {
            'name': 'Bream with lemon butter and a very long description',
            'course': 'main',
            'price': 24,
          },
          {'name': 'Malva pudding', 'course': 'dessert', 'price': 8},
        ],
        'source': 'openstreetmap',
      }, dest('Victoria Falls').id),
    ),
    'search: packages': () =>
        const SearchScreen(initialCategory: ServiceCategory.package),
    'luxury club: week used': () =>
        const Scaffold(body: LuxuryClubPanel(kind: PlanKind.trip)),
    'luxury club: opened from account': () =>
        const Scaffold(body: LuxuryClubPanel()),
    'plan my day (tanova)': () => const PlanMyDayScreen(),
    'plan my day (white label)': () => const PlanMyDayScreen(whiteLabel: true),
    'day options': () {
      final req = DayRequest(
        destination: dest('Victoria Falls'),
        party: Party.adults(2),
        when: DayWhen.fullDay,
        title: 'Today in Victoria Falls',
      );
      return DayOptionsScreen(
        request: req,
        options: DayPlanner.build(
          req,
          fakeWeather(placeNow: _placeNow),
          _placeNow,
        ),
      );
    },
    'day options (white label)': () {
      final req = DayRequest(
        destination: dest('Victoria Falls'),
        party: Party.adults(2),
        when: DayWhen.fullDay,
        title: 'Today in Victoria Falls',
      );
      return DayOptionsScreen(
        request: req,
        whiteLabel: true,
        options: DayPlanner.build(
          req,
          fakeWeather(placeNow: _placeNow),
          _placeNow,
        ),
      );
    },
    'plan editor: trip': () => PlanEditorScreen(
      plan: Get.find<PlansController>().byId('sample-vf-friends')!,
    ),
    'plan editor: family trip': () => PlanEditorScreen(
      plan: Get.find<PlansController>().plans.firstWhere(
        (p) => p.id != 'sample-vf-friends',
      ),
    ),
    'plan editor: day out': () {
      final req = DayRequest(
        destination: dest('Victoria Falls'),
        party: Party.adults(2),
        when: DayWhen.fullDay,
        title: 'Today in Victoria Falls',
      );
      final wx = fakeWeather(placeNow: _placeNow);
      final o = DayPlanner.build(req, wx, _placeNow).first;
      return PlanEditorScreen(
        plan: o.plan,
        day: DayContext(weather: wx, placeNow: _placeNow),
      );
    },
    'wallet': () => const WalletScreen(),
    'booking': () => const BookingScreen(
      title: 'Victoria Falls with friends',
      subtitle: 'Victoria Falls, Zimbabwe · 5 adults',
      lines: [
        (label: 'Day 1 · Chauffeured Car', amount: 150.0),
        (label: 'Day 2 · Zipline', amount: 176.0),
      ],
      total: 326,
    ),
    'booking confirmation': () => const BookingConfirmationScreen(
      title: 'Victoria Falls with friends',
      reference: 'LX-2026-0421',
      total: 4261,
    ),
    'about': () => const AboutScreen(),
    'companions': () => const TravelCompanionsScreen(),
    'settings': () => const SettingsScreen(),
    'currency': () => const CurrencyScreen(),
    'profile country': () => const profile.CountryScreen(),
    'help centre': () => const HeplCenterScreen(),
    'notifications': () {
      final inbox = NotificationsController.find();
      inbox.welcome();
      inbox.bookingConfirmed(
        Get.find<PlansController>().byId('sample-vf-friends')!,
        'LX-2026-0421',
      );
      return const NotificationsScreen();
    },
    'notification settings': () => const NotificationSettingsScreen(),
    'policies': () => const PoliciesScreen(),
    'policy: privacy': () => const PolicyScreen(kind: PolicyKind.privacy),
    'policy: what\'s what': () =>
        const PolicyScreen(kind: PolicyKind.whatsWhat),
    'import a trip': () {
      TripImportScreen.cameraEnabled = false;
      return const TripImportScreen();
    },
    'wallet: add a ticket': () {
      ScanPassScreen.cameraEnabled = false;
      return const ScanPassScreen();
    },
    'wallet: scanned pass (boarding pass)': () => PassScreen(
      pass: ScannedPass(
        id: 'p1',
        title: 'Flight to Victoria Falls',
        value: 'M1MOYO/TARIRO EABC123 HREVFAFN 0123 340Y012A0001 100',
        format: 'pdf417',
        added: DateTime(2026, 12, 1),
      ),
    ),
    'wallet: scanned pass (park entry)': () => PassScreen(
      pass: ScannedPass(
        id: 'p2',
        title: 'Rainforest entry',
        value: '0123456789012',
        format: 'code128',
        added: DateTime(2026, 12, 1),
      ),
    ),
    'service detail: package': () => ServiceDetailScreen(
      item: Catalogue.services(
        category: ServiceCategory.package,
        destinationId: dest('Victoria Falls').id,
      ).firstWhere((s) => s.id == 'package-465'),
    ),
    'service list: transport': () =>
        const ServiceListScreen(category: ServiceCategory.transport),
    'service list: stays': () =>
        const ServiceListScreen(category: ServiceCategory.stay),
    'service list: packages': () =>
        const ServiceListScreen(category: ServiceCategory.package),
    'plan editor: trip with transport': () => PlanEditorScreen(
      plan: TanovaPlanner.build(
        destination: dest('Victoria Falls'),
        days: 4,
        party: Party.adults(3),
        budget: 9000,
        start: DateTime(2026, 10, 12),
      ).last.plan,
    ),
    'sheet: share trip': () => _SheetHost(
      (c) => ShareTripSheet.show(
        c,
        Get.find<PlansController>().byId('sample-vf-friends')!,
      ),
    ),
    'sheet: date range': () => _SheetHost(
      (c) => LuxDatePicker.pickRange(
        c,
        first: DateTime(2026, 9, 20),
        last: DateTime(2028, 3, 20),
      ),
    ),
    'sheet: single day': () => _SheetHost(
      (c) => LuxDatePicker.pickDay(
        c,
        first: DateTime(2026, 9, 20),
        last: DateTime(2028, 3, 20),
      ),
    ),
    'sheet: time': () =>
        _SheetHost((c) => LuxTimePicker.show(c, initialMinutes: 8 * 60 + 30)),
    'login & security': () => const LoginSecurityScreen(),
    'sheet: party': () =>
        _SheetHost((c) => PartySheet.show(c, Party.adults(3))),
    'sheet: sign in': () => _SheetHost(
      (c) => AuthGate.run(c, reason: 'To save this trip', action: () {}),
    ),
    'real sign in form': () => Scaffold(
      body: SizedBox(
        height: 700,
        child: CustomerAuthSheet(reason: 'Sign in to book.'),
      ),
    ),
    'waiting for payment': () => Scaffold(
      body: PaymentWaitSheet(
        token: 't',
        steps: const [
          PaymentStart(
            code: 'a',
            url: 'https://x.test/a',
            amount: 1,
            currency: 'USD',
          ),
          PaymentStart(
            code: 'b',
            url: 'https://x.test/b',
            amount: 1,
            currency: 'USD',
          ),
        ],
        bookings: const [],
      ),
    ),
    'sheet: rate': () => _SheetHost(
      (c) => showModalBottomSheet<void>(
        context: c,
        isScrollControlled: true,
        builder: (_) => RateSheet(title: 'Bamba Tram', onSend: (_, _) async {}),
      ),
    ),
  };

  const widths = [320.0, 360.0, 390.0, 430.0];
  const scales = [1.0, 1.3, 1.6];

  for (final entry in screens.entries) {
    testWidgets('audit: ${entry.key}', (tester) async {
      for (final w in widths) {
        for (final scale in scales) {
          final size = '${w.toInt()}px @${scale}x';
          tester.view.physicalSize = Size(w, 3200);
          tester.view.devicePixelRatio = 1;
          final old = FlutterError.onError;
          FlutterError.onError = (d) {
            final s = d.toString();
            if (!s.contains('overflowed')) return;
            final m = RegExp(
              r'(\w+):file:///[^\s]*/lib/([^\s]+?):(\d+):\d+',
            ).firstMatch(s);
            final by = RegExp(
              r'overflowed by ([\d.]+) pixels on the (\w+)',
            ).firstMatch(s);
            final where = m == null
                ? 'unknown'
                : '${m.group(2)}:${m.group(3)} (${m.group(1)})';
            final key =
                '$where ${by == null ? '' : 'by ${by.group(1)} ${by.group(2)}'}';
            ((findings[entry.key] ??= {})[key] ??= {}).add(size);
          };
          try {
            await tester.pumpWidget(
              MediaQuery(
                data: MediaQueryData(
                  size: Size(w, 3200),
                  textScaler: TextScaler.linear(scale),
                ),
                child: GetMaterialApp(
                  theme: AppTheme.getThemeData,
                  home: entry.value(),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 700));
            await tester.pump(const Duration(milliseconds: 700));
            await tester.pump(const Duration(milliseconds: 700));
            if (entry.key.startsWith('sheet:') &&
                find.byType(BottomSheet).evaluate().isEmpty) {
              ((findings[entry.key] ??= {})['the sheet did not open'] ??= {})
                  .add(size);
            }
          } catch (e) {
            ((findings[entry.key] ??=
                        {})['THREW: ${e.toString().split('\n').first}'] ??=
                    {})
                .add(size);
          } finally {
            FlutterError.onError = old;
            tester.takeException();
          }
        }
      }
      addTearDown(tester.view.reset);
    });
  }

  // Runs last: the screens above have all been checked by now.
  testWidgets('audit: no screen overflows at any size', (tester) async {
    expect(
      findings,
      isEmpty,
      reason: 'see /tmp/layout_audit_report.txt or the audit output above',
    );
  });

  tearDownAll(() {
    final b = StringBuffer('\n===== LAYOUT AUDIT =====\n');
    if (findings.isEmpty) b.writeln('No overflows found.');
    for (final e in findings.entries) {
      b.writeln('\n${e.key}');
      for (final f in e.value.entries) {
        b.writeln('   ${f.key}   [${f.value.join(', ')}]');
      }
    }
    final report = b.toString();
    File('/tmp/layout_audit_report.txt').writeAsStringSync(report);
    debugPrint(report);
  });
}

/// A store selling #LuxuryClub at a long price, to see the sheet at its fullest.
class _ShowcaseStore extends NoClubStore {
  @override
  Future<ClubProduct?> product(String id) async =>
      ClubProduct(id: id, price: 'ZAR 39,99');
}
