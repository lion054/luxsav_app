// A screenshot harness, not part of the app: shows one screen chosen by the
// `?page=` query, with dummy data, so pages can be captured and reviewed.
//
//   flutter build web -t tool/shots_main.dart --no-web-resources-cdn
//   (serve build/web, open /?page=today)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_checkout_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_curate_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart'
    as lux
    show DaySlot;
import 'package:luxsav_companion/modules/luxstay/luxstay_reserve_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_sample.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_occasion_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_suite_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstays_screen.dart';
import 'package:luxsav_companion/modules/club/luxury_club_sheet.dart';
import 'package:luxsav_companion/services/luxury_club.dart';
import 'package:luxsav_companion/modules/today/restaurant_sheet.dart';
import 'package:http/http.dart' as http;
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_feature.dart';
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
import 'package:luxsav_companion/modules/account/account_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_screen.dart';
import 'package:luxsav_companion/modules/home/home_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/modules/tanova/tanova_screen.dart';
import 'package:luxsav_companion/modules/trips/trips_screen.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:luxsav_companion/modules/discover/country_screen.dart';
import 'package:luxsav_companion/modules/discover/destination_screen.dart';
import 'package:luxsav_companion/modules/discover/search_screen.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';
import 'package:luxsav_companion/modules/onboarding/welcome_screen.dart';
import 'package:luxsav_companion/modules/plan/day_context.dart';
import 'package:luxsav_companion/modules/plan/plan_editor_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/day_map.dart';
import 'package:luxsav_companion/modules/tanova/day/day_options_screen.dart';
import 'package:luxsav_companion/modules/tanova/day/plan_my_day_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_chat_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_results_screen.dart';
import 'package:luxsav_companion/logic/controllers/wallet_controller.dart';
import 'package:luxsav_companion/modules/wallet/scan_pass_screen.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/services/wallet_pass_service.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/booking/booking_confirmation_screen.dart';
import 'package:luxsav_companion/modules/booking/booking_screen.dart';
import 'package:luxsav_companion/modules/discover/destination_chat_screen.dart';
import 'package:luxsav_companion/modules/discover/service_list_screen.dart';
import 'package:luxsav_companion/modules/onboarding/personalise_screen.dart';
import 'package:luxsav_companion/modules/profile/about_screen.dart';
import 'package:luxsav_companion/modules/profile/country_screen.dart'
    as profile;
import 'package:luxsav_companion/modules/profile/currency_screen.dart';
import 'package:luxsav_companion/modules/profile/hepl_center_screen.dart';
import 'package:luxsav_companion/modules/profile/login_security_screen.dart';
import 'package:luxsav_companion/modules/profile/notifications_screen.dart';
import 'package:luxsav_companion/modules/profile/settings_screen.dart';
import 'package:luxsav_companion/modules/profile/travel_companions_screen.dart';
import 'package:luxsav_companion/modules/tanova/tanova_day_trips_screen.dart';
import 'package:luxsav_companion/modules/trips/rate_sheet.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:luxsav_companion/services/day_planner.dart';
import 'package:luxsav_companion/services/location_service.dart';
import 'package:luxsav_companion/services/weather_service.dart';

import 'fakes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Catalogue.load();
  // ?source=portal shows the app on the portal's real answers, saved as
  // /portal_fixtures/*.json next to the built page (see tool/screenshots).
  if (Uri.base.queryParameters['source'] == 'portal') {
    Future<Map<String, dynamic>> get(String name) async =>
        jsonDecode(
              (await http.get(
                Uri.base.resolve('portal_fixtures/$name.json'),
              )).body,
            )
            as Map<String, dynamic>;
    final all = await get('destinations');
    final places = (all['destinations'] as List).cast<Map<String, dynamic>>();
    Catalogue.usePortal(
      PortalParser.parse(
        PortalSnapshot(
          destinations: all,
          catalogues: {
            for (final d in places)
              (d['id'] as num).toInt(): await get('catalogue_${d['id']}'),
          },
          fetchedAt: DateTime.now(),
        ),
      ),
    );
  }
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
  final club = await LuxuryClubController.start(_ShowcaseStore());
  for (var i = 0; i < PlanQuota.perWeek; i++) {
    await club.recordPlan(PlanKind.trip);
  }
  Get.put(club, permanent: true);
  await Get.putAsync<AccountController>(
    AccountController.init,
    permanent: true,
  );
  DayMap.tilesEnabled = true;
  NearYouController.tickerEnabled = false;

  final q = Uri.base.queryParameters;
  if (q['intro'] != '1') {
    (await SharedPreferences.getInstance()).setBool(
      'luxsav_meet_tanova_v1',
      true,
    );
  }
  final page = q['page'] ?? 'today';
  // See the phone the way Android or iPhone does (one wallet each).
  if (q['platform'] case final p? when p == 'android' || p == 'ios') {
    WalletController.platform = p == 'ios'
        ? TargetPlatform.iOS
        : TargetPlatform.android;
  }
  // The tickets as they look once LuxSav can sign wallet passes.
  if (q['walletlive'] == '1') {
    WalletPassService.current = PreviewWalletPassService(live: true);
  }
  // A ticket from elsewhere, added by scanning it.
  if (q['scanned'] == '1') {
    (await SharedPreferences.getInstance()).setStringList(
      'luxsav_scanned_passes_v1',
      [
        for (final p in [
          {
            'id': 'demo-flight',
            'title': 'Air Zimbabwe UM 322 · HRE → VFA',
            'value':
                'M1TRAVELLER/DEMO      EABC123 HREVFAUM 0322 263Y012A0001 100',
            'format': 'pdf417',
            'added': '2026-09-19T10:00:00Z',
          },
          {
            'id': 'demo-park',
            'title': 'Victoria Falls Rainforest entry',
            'value': 'VFRF-2026-09-20-00417',
            'format': 'qrCode',
            'added': '2026-09-19T10:05:00Z',
          },
        ])
          jsonEncode(p),
      ],
    );
  }
  final city = q['city'] ?? 'Harare';
  final hour = int.tryParse(q['hour'] ?? '') ?? 15;
  final dark = q['dark'] == '1';
  if (dark) Get.find<ThemeController>();

  // Where "now" is: a fixed afternoon in the chosen city (UTC+2).
  final placeNow = DateTime.utc(2026, 9, 20, hour, 10);
  final phone = placeNow.subtract(const Duration(hours: 2));
  final dest = Catalogue.destinations.firstWhere(
    (d) => d.name.toLowerCase().startsWith(city.toLowerCase()),
    orElse: () => Catalogue.destinations.first,
  );
  final near = NearYouController(
    location: FakeLocationService(
      LocationFix(LocationStatus.granted, dest.location ?? harare),
    ),
    weather: FakeWeatherService(
      fakeWeather(placeNow: placeNow, condition: WeatherCondition.partlyCloudy),
    ),
    clock: () => phone,
  );
  Get.put(near, permanent: true);
  await near.ensureLoaded();

  runApp(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.getThemeData,
      home: _page(page, dest, placeNow),
    ),
  );
}

Widget _page(String page, Destination dest, DateTime placeNow) {
  final store = Get.find<PlansController>();
  // Tab pages animate in; a still capture skips that.
  Widget tab(ShellTab t) => _Still(
    (c) => switch (t) {
      ShellTab.home => HomeScreen(animationController: c),
      ShellTab.discover => DiscoverScreen(animationController: c),
      ShellTab.tanova => TanovaScope(
        child: TanovaScreen(animationController: c),
      ),
      ShellTab.trips => TripsScreen(animationController: c),
      ShellTab.account => AccountScreen(animationController: c),
    },
  );

  switch (page) {
    case 'welcome':
      return const WelcomeScreen();
    case 'home':
      return tab(ShellTab.home);
    case 'discover':
      return tab(ShellTab.discover);
    case 'tanova':
      return tab(ShellTab.tanova);
    case 'trips':
      return tab(ShellTab.trips);
    case 'account':
      return tab(ShellTab.account);
    case 'country':
      return CountryScreen(
        country: Catalogue.countries.firstWhere((c) => c.name == dest.country),
      );
    case 'destination':
      return DestinationScreen(destination: dest);
    case 'search':
      return const SearchScreen();
    case 'service' || 'stay' when Uri.base.queryParameters['id'] != null:
      // ?id= opens that listing, e.g. activity-2.
      return ServiceDetailScreen(
        item: Catalogue.service(Uri.base.queryParameters['id']!)!,
      );
    case 'service':
      return ServiceDetailScreen(
        item:
            Catalogue.services(
              category: ServiceCategory.activity,
              destinationId: dest.id,
            ).firstWhere(
              (s) => s.image != null,
              orElse: () => Catalogue.services(
                category: ServiceCategory.activity,
                destinationId: dest.id,
              ).first,
            ),
      );
    case 'editor':
      return PlanEditorScreen(
        plan: store.byId('sample-vf-friends') ?? store.plans.first,
      );
    case 'results':
      final o = TanovaPlanner.build(
        destination: dest,
        days: 4,
        party: Party.adults(2),
        budget: 3000,
        start: DateTime(2026, 10, 12),
      );
      final ready = TanovaController()
        ..destination = dest
        ..party = Party.adults(2)
        ..budget = 3000
        ..dateRange = DateTimeRange(
          start: DateTime(2026, 10, 12),
          end: DateTime(2026, 10, 15),
        );
      return TanovaResultsScreen(
        packages: o,
        readyMade: ready.fittingPackages(),
      );
    case 'dtform':
      Get.put(TanovaController(), permanent: true)
        ..setTripType(TripType.dayTrip)
        ..pickDestination(dest)
        ..setTheme(DayTheme.dinnerDate);
      return tab(ShellTab.tanova);
    case 'dtresults':
      final trips = Get.put(TanovaController(), permanent: true)
        ..destination = dest
        ..budget = 100000
        ..day = DateTime(2026, 10, 12)
        ..setTheme(DayTheme.dinnerDate);
      return TanovaScope(
        child: TanovaDayTripsScreen(
          destination: dest,
          items: trips.dayTripOptions(),
          day: trips.day,
          party: Party.adults(2),
          theme: trips.theme,
          meals: trips.mealRestaurants(),
          windowLabel: 'Evening 17:00 – 22:00',
          onSeeFullDay: () {},
        ),
      );
    case 'planday':
      return const PlanMyDayScreen(whiteLabel: true);
    case 'options':
    case 'dayplan':
    case 'dinner':
    case 'dinnerplan':
      final dinner = page == 'dinner' || page == 'dinnerplan';
      final req = DayRequest(
        destination: dest,
        party: Party.adults(2),
        when: dinner ? DayWhen.evening : DayWhen.fullDay,
        theme: dinner ? DayTheme.dinnerDate : null,
        title: dinner ? 'Dinner date in ${dest.name}' : 'Today in ${dest.name}',
      );
      final wx = fakeWeather(placeNow: placeNow);
      final options = DayPlanner.build(req, wx, placeNow);
      if (page == 'options' || page == 'dinner') {
        return DayOptionsScreen(request: req, options: options);
      }
      return PlanEditorScreen(
        plan: options.first.plan,
        day: DayContext(weather: wx, placeNow: placeNow, me: dest.location),
      );
    case 'luxstays':
      return const LuxStaysScreen();
    case 'luxband':
      LuxStaysFeature.testStays = [_lodge(), _lodge(), _lodge(), _lodge()];
      return Scaffold(
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          children: const [LuxStaysFeature()],
        ),
      );
    case 'luxstay':
      return LuxStayScreen(stay: _lodge());
    case 'luxsuite':
      return LuxSuiteScreen(stay: _lodge(), suite: _lodge().suites.first);
    case 'luxreserve':
      return LuxStayReserveScreen(stay: _lodge());
    case 'luxoccasion':
      return LuxStayOccasionScreen(draft: _stayDraft());
    case 'luxcurate':
      return LuxStayCurateScreen(draft: _stayDraft());
    case 'luxcheckout':
      return LuxStayCheckoutScreen(draft: _stayDraft(filled: true));
    case 'luxrequested':
      return LuxStayRequestedScreen(draft: _stayDraft(filled: true));
    case 'club':
      return const Scaffold(
        backgroundColor: Colors.black54,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: LuxuryClubPanel(kind: PlanKind.trip),
          ),
        ),
      );
    case 'restaurant':
      final r = Catalogue.restaurantsFor(dest.id).firstOrNull;
      if (r == null) return const SizedBox.shrink();
      return RestaurantScreen(restaurant: r, placeNow: placeNow);
    case 'personalise':
      return const PersonaliseScreen();
    case 'about':
      return const AboutScreen();
    case 'companions':
      return const TravelCompanionsScreen();
    case 'settings':
      return const SettingsScreen();
    case 'currency':
      return const CurrencyScreen();
    case 'pcountry':
      return const profile.CountryScreen();
    case 'help':
      return const HeplCenterScreen();
    case 'notifications':
      return const NotificationsScreen();
    case 'security':
      return const LoginSecurityScreen();
    case 'servicelist':
      return const ServiceListScreen(category: ServiceCategory.activity);
    case 'daytrips':
      return TanovaDayTripsScreen(
        destination: dest,
        items: Catalogue.services(
          category: ServiceCategory.activity,
          destinationId: dest.id,
        ).take(8).toList(),
      );
    case 'dchat':
      return DestinationChatScreen(destination: dest);
    case 'stay':
      return ServiceDetailScreen(
        item: Catalogue.services(
          category: ServiceCategory.stay,
          destinationId: dest.id,
        ).first,
      );
    case 'transportlist':
      return ServiceListScreen(
        category: ServiceCategory.transport,
        destinationId: dest.id,
      );
    case 'hire':
      return ServiceDetailScreen(item: _hireShot(dest.id));
    case 'hirebook':
      return BookingScreen(
        title: 'Chauffeur-driven rental',
        subtitle: 'Victoria Falls, Zimbabwe',
        item: _hireShot(dest.id),
      );
    case 'transfer':
      return ServiceDetailScreen(item: _transferShot(dest.id));
    case 'transferbook':
      return BookingScreen(
        title: 'Transfers',
        subtitle: 'Victoria Falls, Zimbabwe',
        item: _transferShot(dest.id),
      );
    case 'transport':
      return ServiceDetailScreen(
        item: Catalogue.services(
          category: ServiceCategory.transport,
          destinationId: dest.id,
        ).first,
      );
    case 'booking':
      return const BookingScreen(
        title: 'Victoria Falls with friends',
        subtitle: 'Victoria Falls, Zimbabwe · 5 adults',
        lines: [
          (label: 'Day 1 · Chauffeured Car', amount: 150.0),
          (label: 'Day 2 · Zipline', amount: 176.0),
        ],
        total: 326,
      );
    case 'confirmation':
      return const BookingConfirmationScreen(
        title: 'Victoria Falls with friends',
        reference: 'LX-2026-0421',
        total: 4261,
      );
    case 'sheet_party':
      return _Sheet((c) => PartySheet.show(c, Party.adults(3)));
    case 'sheet_auth':
      return _Sheet(
        (c) => AuthGate.run(c, reason: 'To save this trip', action: () {}),
      );
    case 'sheet_rate':
      return _Sheet(
        (c) => showModalBottomSheet<void>(
          context: c,
          isScrollControlled: true,
          builder: (_) =>
              RateSheet(title: 'Bamba Tram', onSend: (_, _) async {}),
        ),
      );
    case 'tripfamily':
      return PlanEditorScreen(
        plan: store.plans.firstWhere((p) => p.id != 'sample-vf-friends'),
      );
    case 'wallet':
      return const WalletScreen();
    case 'scan':
      return const ScanPassScreen();
    case 'chat':
      return const TanovaChatScreen();
    default:
      return tab(ShellTab.home);
  }
}

/// The template lodge named by ?lodge= (its id without "sample-"), or the
/// first one.
LuxStay _lodge() {
  final id = Uri.base.queryParameters['lodge'];
  return LuxStaySample.all.firstWhere(
    (s) => s.id == 'sample-$id',
    orElse: () => LuxStaySample.mainCamp,
  );
}

/// A stay part-way through the booking path; [filled] has an occasion, a
/// few days chosen and an extra, as the last steps would see it.
StayDraft _stayDraft({bool filled = false}) {
  final stay = _lodge();
  final draft = StayDraft(
    stay: stay,
    suite: stay.suites.first,
    checkIn: DateTime(2027, 2, 12),
    nights: 3,
    party: const StayParty(),
  );
  if (filled) {
    draft
      ..occasion = StayOccasion.honeymoon
      ..note = 'One of us is vegetarian.';
    final afternoon = stay.experiences
        .where((e) => e.slots.contains(lux.DaySlot.afternoon))
        .first;
    final morning = stay.experiences
        .where((e) => e.slots.contains(lux.DaySlot.morning))
        .first;
    draft.plan.picks[(0, lux.DaySlot.afternoon)] = afternoon.id;
    draft.plan.picks[(1, lux.DaySlot.morning)] = morning.id;
    draft.plan.extras[stay.extras.last.id] = 1;
  }
  return draft;
}

/// Opens a sheet as soon as the page is up.
class _Sheet extends StatefulWidget {
  const _Sheet(this.open);

  final void Function(BuildContext) open;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand());
}

/// A tab page with its entry animation already finished.
class _Still extends StatefulWidget {
  const _Still(this.build);

  final Widget Function(AnimationController) build;

  @override
  State<_Still> createState() => _StillState();
}

class _StillState extends State<_Still> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1),
    value: 1,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: widget.build(_c));
}

/// A store selling #LuxuryClub at a long price, to see the sheet at its fullest.
class _ShowcaseStore extends NoClubStore {
  @override
  Future<ClubProduct?> product(String id) async =>
      ClubProduct(id: id, price: 'ZAR 39,99');
}


/// A car with driver as the portal sends one, for the transport pages.
ServiceItem _hireShot(int dest) => ServiceItem(
  id: 'transport-901',
  category: ServiceCategory.transport,
  subtype: 'chauffeured_car',
  name: 'Chauffeur-driven rental',
  destinationId: dest,
  price: 90,
  priceUnit: 'per_day',
  image: 'assets/images/luxsav_onboarding_transport.jpg',
  description:
      'A car and your own driver for the day: airport, falls, dinner and '
      'back, at your pace.',
  vehicles: const [
    Vehicle(
      'Mid SUV',
      30,
      4,
      id: 1,
      details: '4 passengers + driver · automatic · petrol',
      photos: [
        'assets/images/luxsav_onboarding_transport.jpg',
        'assets/images/splash_victoria_falls.jpg',
      ],
    ),
    Vehicle(
      'Minibus',
      80,
      14,
      id: 2,
      details: '14 passengers + driver · manual · diesel',
    ),
    Vehicle(
      'Hatchback',
      0,
      1,
      id: 3,
      details: '1 passenger + driver · 5 doors · automatic',
    ),
  ],
);

/// Airport and border transfers as the portal sends them.
ServiceItem _transferShot(int dest) => ServiceItem(
  id: 'transport-902',
  category: ServiceCategory.transport,
  subtype: 'route_transfers',
  name: 'Transfers',
  destinationId: dest,
  price: 85,
  priceUnit: 'per_person',
  image: 'assets/images/luxsav_onboarding_transport.jpg',
  description: 'Private transfers at a set fare, met on arrival.',
  routes: const [
    TransferRoute(
      1,
      'Victoria Falls → Gwango Heritage Resort',
      85,
      note: 'Minimum 2 guests.',
    ),
    TransferRoute(2, 'Livingstone → Gwango, Hwange', 115, childPrice: 60),
    TransferRoute(3, 'Gwango → Local area, up to 20 km', 10),
  ],
);
