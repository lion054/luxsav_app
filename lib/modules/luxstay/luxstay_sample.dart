import 'package:flutter/material.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';

/// Made-up lodges to design LuxStays around, laid out like the full-board
/// contracts in hand (seasons, suites, child policy, levy, inclusions, extras,
/// offers). Their names and prices are invented; each is marked as a preview
/// and can't be booked. Real lodges come from the portal in phase 2.
///
/// They are deliberately different kinds of place (a safari lodge, a desert
/// resort, an island retreat, a wine estate, a mountain lodge), so the pages
/// are designed for full board in general and not for one of them.
class LuxStaySample {
  LuxStaySample._();

  static const _p = 'assets/images/catalogue/';

  static const kalunda = LuxStay(
    id: 'sample-kalunda',
    sample: true,
    name: 'Kalunda River Reserve',
    place: 'Victoria Falls',
    placePhoto: '${_p}dest_victoria_falls.jpg',
    country: 'Zimbabwe',
    style: 'Safari lodge',
    offeredBy: 'LuxSav',
    tagline: 'Sixteen suites on the Zambezi, 25 minutes from the Falls',
    promise:
        'Your suite, every meal, the house cellar, game drives, the river '
        'and the Falls: chosen once, settled once.',
    storyTitle: 'Where the river slows',
    rhythmTitle: 'The rhythm of the reserve',
    leisure: 'Pool, spa, your deck',
    story:
        'A private reserve on a quiet stretch of the Zambezi. Mornings begin '
        'with coffee on your deck as elephants cross the river, days unfold '
        'between game drives, the pool and long lunches, and evenings end '
        'with a sundowner on the water and dinner under the stars. Every '
        'meal, every drink from the house cellar and every activity on the '
        'reserve is part of your stay.',
    photos: [
      '${_p}stay_4_palm_river_lodge.jpg',
      '${_p}activity_8_sundowner_cruise_upper_zambezi.jpg',
      '${_p}stay_74_skydeck.jpg',
      '${_p}activity_9_elephant_encounter.jpg',
      '${_p}day_trip_16_hwange_national_park_full_day_safari.jpg',
    ],
    seasons: [
      StaySeason('peak', 'Peak', [(7, 1, 8, 31)]),
      StaySeason('high', 'High', [
        (4, 1, 6, 30),
        (9, 1, 9, 30),
        (12, 16, 1, 7),
      ]),
      StaySeason('mid', 'Mid', [
        (10, 1, 11, 30),
        (12, 1, 12, 15),
        (1, 8, 3, 31),
      ], green: true),
    ],
    levyAdult: 50,
    levyChild: 20,
    suites: [
      Suite(
        id: 'river',
        name: 'River Suite',
        summary:
            'Open-plan, on stilts over the riverbank, with a plunge pool and '
            'an outdoor shower.',
        photo: '${_p}stay_74_skydeck.jpg',
        photos: [
          '${_p}stay_2_victoria_falls_safari_lodge.jpg',
          '${_p}activity_8_sundowner_cruise_upper_zambezi.jpg',
        ],
        basis: RateBasis.perPerson,
        rates: {'peak': 1850, 'high': 1650, 'mid': 1250},
        sleeps: 3,
        maxAdults: 2,
        size: '120 m²',
        bed: 'King or twin',
        units: 16,
        features: [
          'Private plunge pool',
          'River-facing deck',
          'Indoor and outdoor shower',
          'Air-conditioning',
          'Stocked mini-bar',
        ],
        amenities: [
          ('Sleep', ['King or twin beds', 'Mosquito netting', 'Ceiling fan']),
          (
            'Bathroom',
            ['Freestanding bath', 'Twin basins', 'Robes and slippers'],
          ),
          ('Outdoors', ['Day bed on the deck', 'Outdoor dining table']),
          ('Comforts', ['Coffee machine', 'Wi-Fi', 'In-room safe']),
        ],
      ),
      Suite(
        id: 'family',
        name: 'River Family Suite',
        summary:
            'A River Suite with an adjoining children’s room, both en suite, '
            'and your own safari vehicle for the stay.',
        photo: '${_p}stay_4_palm_river_lodge.jpg',
        photos: [
          '${_p}stay_3_lokuthula_lodge.jpg',
          '${_p}activity_9_elephant_encounter.jpg',
        ],
        basis: RateBasis.perUnit,
        rates: {'peak': 6900, 'high': 6200, 'mid': 4600},
        sleeps: 4,
        maxAdults: 2,
        size: '190 m²',
        bed: 'King + two twins',
        units: 2,
        features: [
          'Two en-suite bedrooms',
          'Private plunge pool',
          'Children’s welcome pack',
          'Baby-sitting on request',
        ],
        amenities: [
          ('Sleep', ['King bed', 'Two twin beds', 'Cots on request']),
          (
            'Bathroom',
            ['Two bathrooms', 'Bath and shower', 'Children’s robes'],
          ),
          ('Outdoors', ['Fenced deck', 'Shaded sala']),
          ('Comforts', ['Games and books', 'Wi-Fi', 'Stocked mini-bar']),
        ],
        privileges: ['Private 4×4 safari vehicle', 'One private boat cruise'],
      ),
      Suite(
        id: 'villa',
        name: 'The River House',
        summary:
            'Four en-suite bedrooms, a private pool and your own host and '
            'chef. The reserve’s most private address.',
        photo: '${_p}stay_73_pamushana_cottage.jpg',
        photos: [
          '${_p}stay_5_victoria_falls_hotel.jpg',
          '${_p}stay_7_gerties_lodge.jpg',
        ],
        basis: RateBasis.perUnit,
        rates: {'peak': 13200, 'high': 11800, 'mid': 8500},
        sleeps: 8,
        maxAdults: 8,
        size: '640 m²',
        bed: 'Four bedrooms',
        units: 1,
        features: [
          'Four en-suite bedrooms',
          'Private pool and boma',
          'Dedicated host and chef',
          'Private dining anywhere on the reserve',
        ],
        amenities: [
          ('Sleep', ['Four king or twin rooms', 'Air-conditioning']),
          ('Living', ['Sitting room and library', 'Dining room', 'Fire pit']),
          ('Outdoors', ['Private pool', 'Boma', 'River lawn']),
          ('Service', ['Host', 'Chef', 'Daily housekeeping']),
        ],
        privileges: [
          'Private 4×4 safari vehicle',
          'Private transfers',
          'Private Tour of the Falls',
          'One private boat cruise',
        ],
      ),
    ],
    included: [
      Inclusion(
        Icons.restaurant_outlined,
        'All meals',
        'Breakfast, lunch, high tea and dinner',
      ),
      Inclusion(
        Icons.wine_bar_outlined,
        'House drinks',
        'Wines, spirits, beers and soft drinks',
      ),
      Inclusion(
        Icons.landscape_outlined,
        'Safari activities',
        'Game drives, walks and birding',
      ),
      Inclusion(
        Icons.sailing_outlined,
        'River cruise',
        'A sunrise or sunset cruise on the Zambezi',
      ),
      Inclusion(
        Icons.water_outlined,
        'Tour of the Falls',
        'Guided, park fees included',
      ),
      Inclusion(
        Icons.airport_shuttle_outlined,
        'Transfers',
        'From Victoria Falls airport, town and borders',
      ),
      Inclusion(
        Icons.local_laundry_service_outlined,
        'Laundry',
        'Returned the same day',
      ),
      Inclusion(
        Icons.health_and_safety_outlined,
        'Evacuation cover',
        'Emergency medical evacuation',
      ),
    ],
    dayRhythm: [
      ('05:45', 'Coffee and rusks on your deck'),
      ('06:15', 'Morning game drive or walk'),
      ('10:30', 'Brunch on the river terrace'),
      ('12:00', 'Pool, spa or a siesta'),
      ('15:30', 'High tea'),
      ('16:00', 'Afternoon drive or river cruise'),
      ('19:30', 'Dinner under the stars'),
    ],
    experiences: [
      StayExperience(
        id: 'drive_am',
        title: 'Morning game drive',
        detail:
            'Out at first light, when lions and wild dog are most active. '
            'Coffee stop in the bush.',
        photo: '${_p}day_trip_16_hwange_national_park_full_day_safari.jpg',
        slots: {DaySlot.morning},
        duration: '4 hours',
      ),
      StayExperience(
        id: 'walk',
        title: 'Guided bush walk',
        detail:
            'On foot with an armed guide: tracks, trees and the small things '
            'you miss from a vehicle.',
        photo: '${_p}activity_3_tour_of_victoria_falls_walking_tour.jpg',
        slots: {DaySlot.morning},
        duration: '3 hours',
        minAge: 16,
      ),
      StayExperience(
        id: 'falls',
        title: 'Tour of the Falls',
        detail:
            'A guided walk along the rainforest paths. Park fees included, '
            'once per guest.',
        photo: '${_p}activity_2_helicopter_flight_over_victoria_falls.jpg',
        slots: {DaySlot.morning, DaySlot.afternoon},
        duration: '3 hours',
        oncePerStay: true,
      ),
      StayExperience(
        id: 'fishing',
        title: 'Fishing on the Zambezi',
        detail: 'Catch-and-release for tigerfish and bream. Rods supplied.',
        photo: '${_p}day_trip_15_fishing_trip.jpg',
        slots: {DaySlot.morning, DaySlot.afternoon},
        duration: '3 hours',
      ),
      StayExperience(
        id: 'drive_pm',
        title: 'Afternoon game drive',
        detail:
            'Into the evening, with a sundowner stop and a spotlight on the '
            'way home.',
        photo: '${_p}activity_9_elephant_encounter.jpg',
        slots: {DaySlot.afternoon},
        duration: '3½ hours',
      ),
      StayExperience(
        id: 'cruise',
        title: 'Sunset river cruise',
        detail:
            'Drinks and canapés on the water as the sun goes down. One per '
            'stay; more when there is space.',
        photo: '${_p}activity_8_sundowner_cruise_upper_zambezi.jpg',
        slots: {DaySlot.afternoon},
        duration: '2½ hours',
        oncePerStay: true,
      ),
      StayExperience(
        id: 'boma',
        title: 'Boma dinner by the fire',
        detail: 'Drums, a fire and a feast under the stars.',
        photo: '${_p}stay_4_palm_river_lodge.jpg',
        slots: {DaySlot.evening},
        duration: 'Evening',
      ),
      StayExperience(
        id: 'stars',
        title: 'Stargazing on the deck',
        detail: 'A guide, a telescope and the southern sky.',
        photo: '${_p}activity_8_sundowner_cruise_upper_zambezi.jpg',
        slots: {DaySlot.evening},
        duration: '1 hour',
      ),
    ],
    extras: [
      StayExtra(
        id: 'vehicle',
        title: 'Private safari vehicle',
        detail:
            'Your own guide and 4×4 for every night, with one private cruise.',
        price: 650,
        unit: ExtraUnit.perNight,
        icon: Icons.directions_car_filled_outlined,
        photo: '${_p}day_trip_16_hwange_national_park_full_day_safari.jpg',
      ),
      StayExtra(
        id: 'boat',
        title: 'Private boat cruise',
        detail: 'The boat to yourselves, at sunrise or sunset.',
        price: 380,
        unit: ExtraUnit.perBooking,
        icon: Icons.sailing_outlined,
        photo: '${_p}activity_8_sundowner_cruise_upper_zambezi.jpg',
        maxCount: 4,
      ),
      StayExtra(
        id: 'heli',
        title: 'Helicopter arrival over the Falls',
        detail:
            'From the airport to the lodge by helicopter, over the Falls. '
            'Up to four guests.',
        price: 4200,
        unit: ExtraUnit.perBooking,
        icon: Icons.flight_outlined,
        photo: '${_p}activity_2_helicopter_flight_over_victoria_falls.jpg',
      ),
      StayExtra(
        id: 'angels',
        title: 'Flight of Angels',
        detail:
            'Swap the walking tour for a private tour and a helicopter '
            'flip over the Falls.',
        price: 460,
        unit: ExtraUnit.perPerson,
        icon: Icons.flight_takeoff_outlined,
      ),
      StayExtra(
        id: 'spa',
        title: 'Riverside massage',
        detail: 'Sixty minutes in the treatment sala above the river.',
        price: 140,
        unit: ExtraUnit.perPerson,
        icon: Icons.spa_outlined,
        maxCount: 3,
      ),
      StayExtra(
        id: 'dinner',
        title: 'Private bush dinner',
        detail:
            'A table for you alone, lanterns, a chef and the house '
            'champagne.',
        price: 220,
        unit: ExtraUnit.perPerson,
        icon: Icons.local_bar_outlined,
      ),
    ],
    offers: [
      StayOffer(
        id: 's3p2',
        title: 'Stay 3, pay 2',
        detail: 'In the green season: every third night is on us.',
        kind: OfferKind.payLess,
        stay: 3,
        pay: 2,
        greenOnly: true,
      ),
      StayOffer(
        id: 's4p3',
        title: 'Stay 4, pay 3',
        detail: 'Outside peak season: the fourth night is on us.',
        kind: OfferKind.payLess,
        stay: 4,
        pay: 3,
        notPeak: true,
      ),
      StayOffer(
        id: 's7p5',
        title: 'Stay 7, pay 5',
        detail: 'A week outside peak season, two nights on us.',
        kind: OfferKind.payLess,
        stay: 7,
        pay: 5,
        notPeak: true,
      ),
      StayOffer(
        id: 'honeymoon',
        title: 'Honeymoon',
        detail:
            'Within six months of your wedding, one of you stays at half the '
            'rate. Two nights or more.',
        kind: OfferKind.honeymoon,
      ),
    ],
    goodToKnow: [
      (
        'Children',
        'Welcome at every age. Under 6 stay free with their parents; 6 to '
            '16 pay half. Walks are for 16 and over.',
      ),
      (
        'Single travellers',
        'A 50% supplement applies when one person has a River Suite.',
      ),
      (
        'Conservation contribution',
        'US\$50 an adult and US\$20 a child a night, paid on top. It funds '
            'the reserve’s anti-poaching and research.',
      ),
      ('Minimum stay', 'Two nights.'),
      (
        'Not included',
        'Spa, premium wines and champagne, gratuities, and activities in '
            'Victoria Falls town.',
      ),
    ],
  );

  static const rimal = LuxStay(
    id: 'sample-rimal',
    sample: true,
    name: 'Rimal Dunes Retreat',
    place: 'Dubai',
    placePhoto: '${_p}dest_dubai.jpg',
    country: 'United Arab Emirates',
    style: 'Desert resort',
    offeredBy: 'LuxSav',
    tagline: 'Forty tented villas in a dune reserve, 50 minutes from Downtown',
    promise:
        'Your villa, every meal, the house cellar and the desert at dawn '
        'and dusk: chosen once, settled once.',
    storyTitle: 'Where the city gives way to sand',
    rhythmTitle: 'The rhythm of the desert',
    leisure: 'Your pool, the spa, a book in the shade',
    deposit: 300,
    story:
        'A low camp of tented villas inside a protected dune reserve, close '
        'enough to see the skyline at night and far enough to hear nothing. '
        'Days are shaped by the heat: out on the sand at first light, in the '
        'shade or the water through the middle of the day, and back among '
        'the dunes as they turn gold. Every meal, every drink from the house '
        'cellar and every activity in the reserve is part of your stay.',
    photos: [
      '${_p}day_trip_122_dubai_desert_safari.jpg',
      '${_p}activity_126_the_view_at_the_palm_jumeirah_dubai.jpg',
      '${_p}dest_dubai.jpg',
      '${_p}activity_117_burj_khalifa_ticket.jpg',
    ],
    seasons: [
      StaySeason('peak', 'Peak', [(12, 15, 1, 7)]),
      StaySeason('high', 'High', [(10, 1, 12, 14), (1, 8, 4, 30)]),
      StaySeason('mid', 'Summer', [(5, 1, 9, 30)], green: true),
    ],
    levyAdult: 25,
    levyChild: 10,
    suites: [
      Suite(
        id: 'dune',
        name: 'Dune Pool Villa',
        summary:
            'A tented villa facing open dunes, with a temperature-controlled '
            'pool and a deck for breakfast.',
        photo: '${_p}day_trip_122_dubai_desert_safari.jpg',
        photos: ['${_p}activity_126_the_view_at_the_palm_jumeirah_dubai.jpg'],
        basis: RateBasis.perPerson,
        rates: {'peak': 1450, 'high': 1150, 'mid': 780},
        sleeps: 3,
        maxAdults: 2,
        size: '95 m²',
        bed: 'King or twin',
        units: 34,
        features: [
          'Private temperature-controlled pool',
          'Dune-facing deck',
          'Walk-in rain shower',
          'Air-conditioning',
          'Stocked mini-bar',
        ],
        amenities: [
          ('Sleep', ['King or twin beds', 'Blackout blinds', 'Pillow menu']),
          ('Bathroom', ['Freestanding bath', 'Twin basins', 'Robes']),
          ('Outdoors', ['Shaded day bed', 'Telescope on request']),
          ('Comforts', ['Coffee machine', 'Wi-Fi', 'In-room safe']),
        ],
      ),
      Suite(
        id: 'family',
        name: 'Two-Bedroom Family Villa',
        summary:
            'Two bedrooms either side of a shared sitting room, a larger '
            'pool and a ranger for the children.',
        photo: '${_p}dest_dubai.jpg',
        photos: ['${_p}day_trip_122_dubai_desert_safari.jpg'],
        basis: RateBasis.perUnit,
        rates: {'peak': 5200, 'high': 4300, 'mid': 2900},
        sleeps: 5,
        maxAdults: 4,
        size: '210 m²',
        bed: 'King + two twins',
        units: 5,
        features: [
          'Two en-suite bedrooms',
          'Private pool',
          'Junior ranger programme',
          'Baby-sitting on request',
        ],
        amenities: [
          ('Sleep', ['King bed', 'Two twin beds', 'Cot or extra bed']),
          ('Living', ['Sitting room', 'Dining table for six']),
          ('Outdoors', ['Fenced pool deck', 'Fire bowl']),
          ('Comforts', ['Games and films', 'Wi-Fi', 'Stocked mini-bar']),
        ],
        privileges: ['Private 4×4 and guide for one drive a day'],
      ),
      Suite(
        id: 'residence',
        name: 'The Majlis Residence',
        summary:
            'Three bedrooms around a courtyard, a 20-metre pool and a host '
            'and chef of your own.',
        photo: '${_p}activity_116_qasr_al_watan_abu_dhabi.jpg',
        photos: ['${_p}activity_126_the_view_at_the_palm_jumeirah_dubai.jpg'],
        basis: RateBasis.perUnit,
        rates: {'peak': 9800, 'high': 8200, 'mid': 5600},
        sleeps: 6,
        maxAdults: 6,
        size: '520 m²',
        bed: 'Three bedrooms',
        units: 1,
        features: [
          'Three en-suite bedrooms',
          'Private 20-metre pool',
          'Dedicated host and chef',
          'Private majlis and dining tent',
        ],
        amenities: [
          ('Sleep', ['Three king or twin rooms', 'Air-conditioning']),
          ('Living', ['Majlis', 'Dining tent', 'Courtyard']),
          ('Outdoors', ['Pool', 'Fire pit', 'Dune terrace']),
          ('Service', ['Host', 'Chef', 'Daily housekeeping']),
        ],
        privileges: [
          'Private 4×4 and guide',
          'Private transfers',
          'One private dune dinner',
        ],
      ),
    ],
    included: [
      Inclusion(
        Icons.restaurant_outlined,
        'All meals',
        'Breakfast, lunch, afternoon tea and dinner',
      ),
      Inclusion(
        Icons.wine_bar_outlined,
        'House drinks',
        'Wines, spirits, mocktails and soft drinks',
      ),
      Inclusion(
        Icons.terrain_outlined,
        'Desert drives',
        'Dune drives at sunrise and sunset',
      ),
      Inclusion(
        Icons.pets_outlined,
        'Falconry',
        'A falcon display and wildlife walks',
      ),
      Inclusion(
        Icons.hiking_outlined,
        'Camel trek',
        'A guided trek through the reserve',
      ),
      Inclusion(
        Icons.spa_outlined,
        'Spa access',
        'Hammam, steam room and lap pool',
      ),
      Inclusion(
        Icons.airport_shuttle_outlined,
        'Transfers',
        'From Dubai airport and city hotels',
      ),
      Inclusion(
        Icons.local_laundry_service_outlined,
        'Laundry',
        'Returned the same day',
      ),
    ],
    dayRhythm: [
      ('05:30', 'Coffee and dates on your deck'),
      ('06:00', 'Sunrise dune drive or walk'),
      ('09:00', 'Breakfast in the dune tent'),
      ('11:00', 'Pool, hammam or a siesta'),
      ('16:00', 'Afternoon tea'),
      ('16:45', 'Falconry, camels or the dunes at sunset'),
      ('20:00', 'Dinner under the stars'),
    ],
    experiences: [
      StayExperience(
        id: 'dunes_am',
        title: 'Sunrise dune drive',
        detail:
            'Out before the heat with a ranger, to find oryx and gazelle in '
            'the first light.',
        photo: '${_p}day_trip_122_dubai_desert_safari.jpg',
        slots: {DaySlot.morning},
        duration: '2½ hours',
      ),
      StayExperience(
        id: 'falcon',
        title: 'Falconry at first light',
        detail: 'A falconer flies his birds; you may fly one too.',
        photo: '${_p}activity_126_the_view_at_the_palm_jumeirah_dubai.jpg',
        slots: {DaySlot.morning, DaySlot.afternoon},
        duration: '1½ hours',
      ),
      StayExperience(
        id: 'camel',
        title: 'Camel trek at sunset',
        detail:
            'Through the dunes to a carpet, a fire and a cold drink as the '
            'sun goes. One per stay; more when there is space.',
        photo: '${_p}day_trip_122_dubai_desert_safari.jpg',
        slots: {DaySlot.afternoon},
        duration: '2 hours',
        minAge: 6,
        oncePerStay: true,
      ),
      StayExperience(
        id: 'dunes_pm',
        title: 'Sunset dune drive',
        detail: 'The dunes as they turn gold, with a sundowner stop.',
        photo: '${_p}activity_126_the_view_at_the_palm_jumeirah_dubai.jpg',
        slots: {DaySlot.afternoon},
        duration: '2½ hours',
      ),
      StayExperience(
        id: 'dinner',
        title: 'Dinner in the dunes',
        detail: 'Lanterns, a grill and a table set in the sand.',
        photo: '${_p}dest_dubai.jpg',
        slots: {DaySlot.evening},
        duration: 'Evening',
      ),
      StayExperience(
        id: 'stars',
        title: 'Stargazing with an astronomer',
        detail: 'A telescope, a rug and the desert sky.',
        photo: '${_p}activity_117_burj_khalifa_ticket.jpg',
        slots: {DaySlot.evening},
        duration: '1 hour',
      ),
    ],
    extras: [
      StayExtra(
        id: 'vehicle',
        title: 'Private 4×4 and guide',
        detail: 'Your own ranger and vehicle, every night of the stay.',
        price: 520,
        unit: ExtraUnit.perNight,
        icon: Icons.directions_car_filled_outlined,
        photo: '${_p}day_trip_122_dubai_desert_safari.jpg',
      ),
      StayExtra(
        id: 'balloon',
        title: 'Hot-air balloon at sunrise',
        detail: 'An hour over the dunes, with breakfast on landing.',
        price: 380,
        unit: ExtraUnit.perPerson,
        icon: Icons.air_outlined,
      ),
      StayExtra(
        id: 'city',
        title: 'A day in the city, with a driver',
        detail: 'Downtown and the Burj Khalifa, with tickets to the top.',
        price: 450,
        unit: ExtraUnit.perBooking,
        icon: Icons.location_city_outlined,
        photo: '${_p}activity_117_burj_khalifa_ticket.jpg',
      ),
      StayExtra(
        id: 'spa',
        title: 'Hammam ritual',
        detail: 'Ninety minutes: scrub, steam and massage.',
        price: 190,
        unit: ExtraUnit.perPerson,
        icon: Icons.spa_outlined,
        maxCount: 3,
      ),
      StayExtra(
        id: 'private_dinner',
        title: 'Private dune dinner',
        detail: 'A dune to yourselves, a chef and the house champagne.',
        price: 260,
        unit: ExtraUnit.perPerson,
        icon: Icons.local_bar_outlined,
      ),
    ],
    offers: [
      StayOffer(
        id: 's3p2',
        title: 'Stay 3, pay 2',
        detail: 'In summer: every third night is on us.',
        kind: OfferKind.payLess,
        stay: 3,
        pay: 2,
        greenOnly: true,
      ),
      StayOffer(
        id: 's4p3',
        title: 'Stay 4, pay 3',
        detail: 'Outside peak season: the fourth night is on us.',
        kind: OfferKind.payLess,
        stay: 4,
        pay: 3,
        notPeak: true,
      ),
      StayOffer(
        id: 'honeymoon',
        title: 'Honeymoon',
        detail:
            'Within six months of your wedding, one of you stays at half the '
            'rate. Two nights or more.',
        kind: OfferKind.honeymoon,
      ),
    ],
    goodToKnow: [
      (
        'Children',
        'Welcome at every age. Under 6 stay free with their parents; 6 to '
            '16 pay half. Camel treks are for 6 and over.',
      ),
      (
        'Single travellers',
        'A 50% supplement applies when one person has a Dune Pool Villa.',
      ),
      (
        'Conservation contribution',
        'US\$25 an adult and US\$10 a child a night, paid on top. It funds '
            'the reserve’s wildlife and dune restoration.',
      ),
      ('Minimum stay', 'Two nights.'),
      (
        'Not included',
        'Spa treatments, premium wines and champagne, gratuities, and '
            'outings in the city.',
      ),
    ],
  );

  static const pwani = LuxStay(
    id: 'sample-pwani',
    sample: true,
    name: 'Pwani Reef Retreat',
    place: 'Zanzibar',
    placePhoto: '${_p}dest_zanzibar.jpg',
    country: 'Tanzania',
    style: 'Island retreat',
    offeredBy: 'LuxSav',
    tagline: 'Twelve beach villas on a quiet lagoon on the east coast',
    promise:
        'Your villa, every meal, the house cellar, the reef and the dhow at '
        'sunset: chosen once, settled once.',
    storyTitle: 'Where the tide sets the day',
    rhythmTitle: 'The rhythm of the lagoon',
    leisure: 'The beach, a hammock, your plunge pool',
    deposit: 250,
    story:
        'Twelve thatched villas on a white beach inside the reef. The tide '
        'goes out half a mile and comes back turquoise, and the day follows '
        'it: the reef and the sandbank while the water is in, the village, '
        'the spice farms and long lunches while it is out. Every meal, '
        'every drink from the house cellar and every activity on the water '
        'is part of your stay.',
    photos: [
      '${_p}dest_zanzibar.jpg',
      '${_p}activity_75_chumbe_island_coral_park.jpg',
      '${_p}activity_74_sunset_dhow_cruise.jpg',
      '${_p}day_trip_113_scuba_diving_with_orpheus_dive.jpg',
      '${_p}activity_72_spice_tour.jpg',
    ],
    seasons: [
      StaySeason('peak', 'Peak', [(7, 1, 8, 31), (12, 20, 1, 5)]),
      StaySeason('high', 'High', [
        (6, 1, 6, 30),
        (9, 1, 10, 31),
        (1, 6, 2, 29),
      ]),
      StaySeason('mid', 'Green', [(3, 1, 5, 31), (11, 1, 12, 19)], green: true),
    ],
    levyAdult: 15,
    levyChild: 5,
    suites: [
      Suite(
        id: 'beach',
        name: 'Beach Villa',
        summary:
            'Steps from the sand, under thatch, with a plunge pool and an '
            'outdoor shower in a walled garden.',
        photo: '${_p}dest_zanzibar.jpg',
        photos: ['${_p}activity_74_sunset_dhow_cruise.jpg'],
        basis: RateBasis.perPerson,
        rates: {'peak': 980, 'high': 820, 'mid': 560},
        sleeps: 3,
        maxAdults: 2,
        size: '110 m²',
        bed: 'King or twin',
        units: 9,
        features: [
          'Private plunge pool',
          'Direct beach access',
          'Outdoor shower garden',
          'Air-conditioning',
          'Stocked mini-bar',
        ],
        amenities: [
          ('Sleep', ['King or twin beds', 'Mosquito netting', 'Ceiling fan']),
          ('Bathroom', ['Stone bath', 'Twin basins', 'Kikoi robes']),
          ('Outdoors', ['Beach loungers', 'Hammock', 'Dining terrace']),
          ('Comforts', ['Coffee machine', 'Wi-Fi', 'In-room safe']),
        ],
      ),
      Suite(
        id: 'family',
        name: 'Lagoon Family Villa',
        summary:
            'Two bedrooms and a shaded sitting room around a larger pool, '
            'with a nanny on call.',
        photo: '${_p}activity_75_chumbe_island_coral_park.jpg',
        photos: ['${_p}dest_zanzibar.jpg'],
        basis: RateBasis.perUnit,
        rates: {'peak': 3600, 'high': 3000, 'mid': 2100},
        sleeps: 5,
        maxAdults: 4,
        size: '220 m²',
        bed: 'King + two twins',
        units: 2,
        features: [
          'Two en-suite bedrooms',
          'Private pool',
          'Children’s snorkel kit',
          'Baby-sitting on request',
        ],
        amenities: [
          ('Sleep', ['King bed', 'Two twin beds', 'Cot or extra bed']),
          ('Living', ['Open sitting room', 'Dining table for six']),
          ('Outdoors', ['Fenced pool', 'Beach sala']),
          ('Comforts', ['Games and books', 'Wi-Fi', 'Stocked mini-bar']),
        ],
        privileges: ['One private dhow cruise'],
      ),
      Suite(
        id: 'house',
        name: 'The Dhow House',
        summary:
            'Four bedrooms on their own stretch of beach, with a boat, a '
            'skipper, a host and a chef.',
        photo: '${_p}activity_77_zanzibar_palace_museum.jpg',
        photos: ['${_p}activity_74_sunset_dhow_cruise.jpg'],
        basis: RateBasis.perUnit,
        rates: {'peak': 6800, 'high': 5600, 'mid': 3900},
        sleeps: 8,
        maxAdults: 8,
        size: '580 m²',
        bed: 'Four bedrooms',
        units: 1,
        features: [
          'Four en-suite bedrooms',
          'Private pool and beach',
          'Dedicated host and chef',
          'Your own dhow and skipper',
        ],
        amenities: [
          ('Sleep', ['Four king or twin rooms', 'Air-conditioning']),
          ('Living', ['Sitting room', 'Rooftop terrace', 'Dining room']),
          ('Outdoors', ['Pool', 'Beach sala', 'Fire pit']),
          ('Service', ['Host', 'Chef', 'Daily housekeeping']),
        ],
        privileges: [
          'Private dhow and skipper',
          'Private transfers',
          'One private sandbank picnic',
        ],
      ),
    ],
    included: [
      Inclusion(
        Icons.restaurant_outlined,
        'All meals',
        'Breakfast, lunch, tea and dinner',
      ),
      Inclusion(
        Icons.wine_bar_outlined,
        'House drinks',
        'Wines, spirits, beers and soft drinks',
      ),
      Inclusion(
        Icons.scuba_diving_outlined,
        'Reef and lagoon',
        'Snorkelling, kayaks and paddle boards',
      ),
      Inclusion(
        Icons.sailing_outlined,
        'Dhow cruise',
        'A sunset cruise under sail',
      ),
      Inclusion(Icons.eco_outlined, 'Spice farm', 'A guided visit and tasting'),
      Inclusion(
        Icons.soup_kitchen_outlined,
        'Cooking class',
        'Swahili dishes with the chef',
      ),
      Inclusion(
        Icons.airport_shuttle_outlined,
        'Transfers',
        'From Zanzibar airport and the ferry',
      ),
      Inclusion(
        Icons.local_laundry_service_outlined,
        'Laundry',
        'Returned the same day',
      ),
    ],
    dayRhythm: [
      ('06:30', 'Coffee on the beach as the dhows go out'),
      ('07:30', 'Snorkel the reef or walk the tide'),
      ('09:30', 'Breakfast under the palms'),
      ('12:30', 'Lunch, then the pool or a hammock'),
      ('15:30', 'Spice farm, village or cooking class'),
      ('17:30', 'Sunset from a dhow'),
      ('19:30', 'Dinner on the sand'),
    ],
    experiences: [
      StayExperience(
        id: 'snorkel',
        title: 'Snorkel the reef',
        detail: 'By boat to the coral gardens, with a marine guide.',
        photo: '${_p}day_trip_113_scuba_diving_with_orpheus_dive.jpg',
        slots: {DaySlot.morning},
        duration: '2½ hours',
        minAge: 6,
      ),
      StayExperience(
        id: 'sandbank',
        title: 'Sandbank picnic',
        detail:
            'A sandbank that appears at low tide, a parasol and lunch from '
            'the grill. Once per stay.',
        photo: '${_p}activity_75_chumbe_island_coral_park.jpg',
        slots: {DaySlot.morning},
        duration: '4 hours',
        oncePerStay: true,
      ),
      StayExperience(
        id: 'spice',
        title: 'Spice farm visit',
        detail: 'Clove, vanilla and nutmeg on the tree, and a tasting.',
        photo: '${_p}activity_72_spice_tour.jpg',
        slots: {DaySlot.morning, DaySlot.afternoon},
        duration: '3 hours',
        oncePerStay: true,
      ),
      StayExperience(
        id: 'cooking',
        title: 'Swahili cooking class',
        detail: 'Coconut curry and chapati with the chef, then eat it.',
        photo: '${_p}activity_79_zanzibari_cooking_class.jpg',
        slots: {DaySlot.morning, DaySlot.afternoon},
        duration: '2 hours',
      ),
      StayExperience(
        id: 'dhow',
        title: 'Sunset dhow cruise',
        detail:
            'Under sail along the reef with a drink in hand. One per stay; '
            'more when there is space.',
        photo: '${_p}activity_74_sunset_dhow_cruise.jpg',
        slots: {DaySlot.afternoon},
        duration: '2 hours',
        oncePerStay: true,
      ),
      StayExperience(
        id: 'barbecue',
        title: 'Seafood barbecue on the beach',
        detail: 'The day’s catch over coals, lanterns in the sand.',
        photo: '${_p}activity_73_forodhani_night_market.jpg',
        slots: {DaySlot.evening},
        duration: 'Evening',
      ),
      StayExperience(
        id: 'taarab',
        title: 'Taarab music evening',
        detail: 'Zanzibar’s own music, played on the terrace.',
        photo: '${_p}activity_77_zanzibar_palace_museum.jpg',
        slots: {DaySlot.evening},
        duration: '1½ hours',
      ),
    ],
    extras: [
      StayExtra(
        id: 'dhow',
        title: 'Private dhow',
        detail: 'The dhow to yourselves, at sunrise or sunset.',
        price: 320,
        unit: ExtraUnit.perBooking,
        icon: Icons.sailing_outlined,
        photo: '${_p}activity_74_sunset_dhow_cruise.jpg',
        maxCount: 3,
      ),
      StayExtra(
        id: 'fishing',
        title: 'Deep-sea fishing charter',
        detail: 'A half day beyond the reef for up to four.',
        price: 780,
        unit: ExtraUnit.perBooking,
        icon: Icons.phishing_outlined,
        photo: '${_p}day_trip_88_deep_sea_fishing.jpg',
      ),
      StayExtra(
        id: 'dive',
        title: 'Two-tank scuba dive',
        detail: 'With a dive master; equipment supplied.',
        price: 160,
        unit: ExtraUnit.perPerson,
        icon: Icons.scuba_diving_outlined,
      ),
      StayExtra(
        id: 'stonetown',
        title: 'Stone Town, privately guided',
        detail: 'The old town, the market and lunch on a rooftop.',
        price: 95,
        unit: ExtraUnit.perPerson,
        icon: Icons.account_balance_outlined,
        photo: '${_p}activity_77_zanzibar_palace_museum.jpg',
      ),
      StayExtra(
        id: 'spa',
        title: 'Beach massage',
        detail: 'Sixty minutes in the sala above the tide line.',
        price: 110,
        unit: ExtraUnit.perPerson,
        icon: Icons.spa_outlined,
        maxCount: 3,
      ),
    ],
    offers: [
      StayOffer(
        id: 's3p2',
        title: 'Stay 3, pay 2',
        detail: 'In the green season: every third night is on us.',
        kind: OfferKind.payLess,
        stay: 3,
        pay: 2,
        greenOnly: true,
      ),
      StayOffer(
        id: 's7p5',
        title: 'Stay 7, pay 5',
        detail: 'A week outside peak season, two nights on us.',
        kind: OfferKind.payLess,
        stay: 7,
        pay: 5,
        notPeak: true,
      ),
      StayOffer(
        id: 'honeymoon',
        title: 'Honeymoon',
        detail:
            'Within six months of your wedding, one of you stays at half the '
            'rate. Two nights or more.',
        kind: OfferKind.honeymoon,
      ),
    ],
    goodToKnow: [
      (
        'Children',
        'Welcome at every age. Under 6 stay free with their parents; 6 to '
            '16 pay half. Snorkelling trips are for 6 and over.',
      ),
      (
        'Single travellers',
        'A 50% supplement applies when one person has a Beach Villa.',
      ),
      (
        'Conservation contribution',
        'US\$15 an adult and US\$5 a child a night, paid on top. It funds '
            'the lagoon’s reef and turtle projects.',
      ),
      ('Minimum stay', 'Three nights.'),
      (
        'Not included',
        'Diving, spa, premium wines and champagne, gratuities, and outings '
            'to Stone Town.',
      ),
    ],
    minNights: 3,
  );

  static const silverkloof = LuxStay(
    id: 'sample-silverkloof',
    sample: true,
    name: 'Silverkloof Wine Estate',
    place: 'Cape Town',
    placePhoto: '${_p}dest_capetown.jpg',
    country: 'South Africa',
    style: 'Wine estate',
    offeredBy: 'LuxSav',
    tagline: 'Ten vineyard suites in the winelands, 45 minutes from the city',
    promise:
        'Your suite, every meal, the estate’s own cellar and a day on the '
        'peninsula: chosen once, settled once.',
    storyTitle: 'Where the valley narrows',
    rhythmTitle: 'The rhythm of the estate',
    leisure: 'The pool, the library, a walk in the vines',
    deposit: 200,
    story:
        'A working wine farm under the mountains, with ten suites in the '
        'old farm buildings. Mornings are for the vines and the peninsula, '
        'afternoons for the cellar and the pool, and dinner is four '
        'courses from the kitchen garden with the wines made a hundred '
        'metres away. Every meal, every estate wine and every activity on '
        'the farm is part of your stay.',
    photos: [
      '${_p}day_trip_62_cape_winelands_full_day_tour.jpg',
      '${_p}dest_capetown.jpg',
      '${_p}activity_59_table_mountain_aerial_cableway.jpg',
      '${_p}day_trip_58_full_day_cape_peninsula_tour.jpg',
      '${_p}activity_56_signal_hill_sunset_tour.jpg',
    ],
    seasons: [
      StaySeason('peak', 'Peak', [(12, 15, 1, 15)]),
      StaySeason('high', 'High', [(10, 1, 12, 14), (1, 16, 4, 30)]),
      StaySeason('mid', 'Winter', [(5, 1, 9, 30)], green: true),
    ],
    levyAdult: 0,
    levyChild: 0,
    suites: [
      Suite(
        id: 'vineyard',
        name: 'Vineyard Suite',
        summary:
            'In the old cellar building, with a fireplace and a terrace '
            'that opens straight onto the vines.',
        photo: '${_p}day_trip_62_cape_winelands_full_day_tour.jpg',
        photos: ['${_p}activity_56_signal_hill_sunset_tour.jpg'],
        basis: RateBasis.perPerson,
        rates: {'peak': 720, 'high': 590, 'mid': 420},
        sleeps: 3,
        maxAdults: 2,
        size: '70 m²',
        bed: 'King or twin',
        units: 7,
        features: [
          'Wood-burning fireplace',
          'Vineyard terrace',
          'Bath with a mountain view',
          'Under-floor heating',
          'Estate wines in the room',
        ],
        amenities: [
          ('Sleep', ['King or twin beds', 'Percale linen', 'Electric blanket']),
          ('Bathroom', ['Bath and rain shower', 'Twin basins', 'Robes']),
          ('Outdoors', ['Terrace with loungers', 'Picnic rug']),
          ('Comforts', ['Coffee machine', 'Wi-Fi', 'In-room safe']),
        ],
      ),
      Suite(
        id: 'cottage',
        name: 'Orchard Cottage',
        summary:
            'A two-bedroom cottage in the orchard, with a kitchen, a garden '
            'and its own plunge pool.',
        photo: '${_p}activity_55_township_cultural_tour.jpg',
        photos: ['${_p}day_trip_62_cape_winelands_full_day_tour.jpg'],
        basis: RateBasis.perUnit,
        rates: {'peak': 2600, 'high': 2100, 'mid': 1500},
        sleeps: 4,
        maxAdults: 4,
        size: '140 m²',
        bed: 'King + two twins',
        units: 2,
        features: [
          'Two en-suite bedrooms',
          'Private plunge pool',
          'Kitchen and fireplace',
          'Baby-sitting on request',
        ],
        amenities: [
          ('Sleep', ['King bed', 'Two twin beds', 'Cot on request']),
          ('Living', ['Sitting room', 'Kitchen', 'Fireplace']),
          ('Outdoors', ['Walled garden', 'Plunge pool', 'Braai']),
          ('Comforts', ['Games and books', 'Wi-Fi', 'Estate wines']),
        ],
      ),
      Suite(
        id: 'manor',
        name: 'The Manor House',
        summary:
            'The farm’s original homestead: four bedrooms, a cellar of its '
            'own and a host and chef.',
        photo: '${_p}dest_capetown.jpg',
        photos: ['${_p}activity_59_table_mountain_aerial_cableway.jpg'],
        basis: RateBasis.perUnit,
        rates: {'peak': 5400, 'high': 4500, 'mid': 3200},
        sleeps: 8,
        maxAdults: 8,
        size: '460 m²',
        bed: 'Four bedrooms',
        units: 1,
        features: [
          'Four en-suite bedrooms',
          'Private pool and garden',
          'Dedicated host and chef',
          'Private cellar and tasting room',
        ],
        amenities: [
          ('Sleep', ['Four king or twin rooms', 'Under-floor heating']),
          ('Living', ['Drawing room', 'Library', 'Dining room']),
          ('Outdoors', ['Pool', 'Rose garden', 'Fire pit']),
          ('Service', ['Host', 'Chef', 'Daily housekeeping']),
        ],
        privileges: [
          'Private driver for the peninsula day',
          'Private transfers',
          'One private cellar dinner',
        ],
      ),
    ],
    included: [
      Inclusion(
        Icons.restaurant_outlined,
        'All meals',
        'Farm breakfast, lunch, tea and a four-course dinner',
      ),
      Inclusion(
        Icons.wine_bar_outlined,
        'Estate wines',
        'The estate’s wines, spirits and soft drinks',
      ),
      Inclusion(
        Icons.liquor_outlined,
        'Cellar tastings',
        'With the winemaker, as often as you like',
      ),
      Inclusion(
        Icons.directions_bike_outlined,
        'Bikes and walks',
        'E-bikes and guided walks in the vines',
      ),
      Inclusion(
        Icons.map_outlined,
        'Peninsula day',
        'A guided day to Cape Point, once per stay',
      ),
      Inclusion(
        Icons.pool_outlined,
        'Pool and sauna',
        'Heated pool, sauna and gym',
      ),
      Inclusion(
        Icons.airport_shuttle_outlined,
        'Transfers',
        'From Cape Town airport and the city',
      ),
      Inclusion(
        Icons.local_laundry_service_outlined,
        'Laundry',
        'Returned the same day',
      ),
    ],
    dayRhythm: [
      ('07:30', 'Coffee on your terrace'),
      ('08:00', 'A walk or ride through the vines'),
      ('09:30', 'Farm breakfast'),
      ('11:00', 'Cellar tasting with the winemaker'),
      ('13:00', 'Lunch from the kitchen garden'),
      ('15:00', 'The pool, or a picnic on the hill'),
      ('19:30', 'Four courses and the estate’s wines'),
    ],
    experiences: [
      StayExperience(
        id: 'walk',
        title: 'Vineyard walk with the winemaker',
        detail: 'Through the blocks before the heat, tasting as you go.',
        photo: '${_p}day_trip_62_cape_winelands_full_day_tour.jpg',
        slots: {DaySlot.morning},
        duration: '2 hours',
      ),
      StayExperience(
        id: 'peninsula',
        title: 'Cape Peninsula day',
        detail:
            'Chapman’s Peak, Cape Point and the penguins, with a guide and '
            'lunch. Once per stay.',
        photo: '${_p}day_trip_58_full_day_cape_peninsula_tour.jpg',
        slots: {DaySlot.morning},
        duration: 'Full day',
        oncePerStay: true,
      ),
      StayExperience(
        id: 'table',
        title: 'Table Mountain by cableway',
        detail: 'A morning on the mountain, tickets and driver included.',
        photo: '${_p}activity_59_table_mountain_aerial_cableway.jpg',
        slots: {DaySlot.morning},
        duration: '4 hours',
        oncePerStay: true,
      ),
      StayExperience(
        id: 'cellar',
        title: 'Cellar tour and tasting',
        detail: 'From the press to the barrel room, then six wines.',
        photo: '${_p}day_trip_62_cape_winelands_full_day_tour.jpg',
        slots: {DaySlot.morning, DaySlot.afternoon},
        duration: '1½ hours',
        minAge: 18,
      ),
      StayExperience(
        id: 'picnic',
        title: 'Sunset picnic on the hill',
        detail: 'A hamper, a rug and the valley turning gold.',
        photo: '${_p}activity_56_signal_hill_sunset_tour.jpg',
        slots: {DaySlot.afternoon},
        duration: '2 hours',
      ),
      StayExperience(
        id: 'chef',
        title: 'Chef’s table',
        detail: 'Six courses at the kitchen pass, each with its wine.',
        photo: '${_p}activity_73_forodhani_night_market.jpg',
        slots: {DaySlot.evening},
        duration: 'Evening',
        minAge: 12,
      ),
      StayExperience(
        id: 'fireside',
        title: 'Fireside tasting',
        detail: 'Older vintages from the library cellar, by the fire.',
        photo: '${_p}dest_capetown.jpg',
        slots: {DaySlot.evening},
        duration: '1 hour',
        minAge: 18,
      ),
    ],
    extras: [
      StayExtra(
        id: 'heli',
        title: 'Helicopter over the peninsula',
        detail: 'Forty minutes from the estate to Cape Point and back.',
        price: 340,
        unit: ExtraUnit.perPerson,
        icon: Icons.flight_outlined,
        photo:
            '${_p}activity_51_helicopter_tour_over_cape_town_and_robben_island.jpg',
      ),
      StayExtra(
        id: 'driver',
        title: 'Private driver for a day',
        detail: 'To the other estates, the coast or the city.',
        price: 380,
        unit: ExtraUnit.perBooking,
        icon: Icons.directions_car_filled_outlined,
        maxCount: 3,
      ),
      StayExtra(
        id: 'safari',
        title: 'A day on safari',
        detail: 'A private reserve two hours away, with lunch.',
        price: 290,
        unit: ExtraUnit.perPerson,
        icon: Icons.landscape_outlined,
        photo: '${_p}day_trip_52_full_day_safari_tour_from_cape_town.jpg',
      ),
      StayExtra(
        id: 'spa',
        title: 'Vinotherapy massage',
        detail: 'Seventy-five minutes in the garden treatment room.',
        price: 120,
        unit: ExtraUnit.perPerson,
        icon: Icons.spa_outlined,
        maxCount: 3,
      ),
      StayExtra(
        id: 'cellar_dinner',
        title: 'Private cellar dinner',
        detail: 'A table among the barrels and the winemaker’s reserve.',
        price: 180,
        unit: ExtraUnit.perPerson,
        icon: Icons.local_bar_outlined,
      ),
    ],
    offers: [
      StayOffer(
        id: 's3p2',
        title: 'Stay 3, pay 2',
        detail: 'In winter: every third night is on us.',
        kind: OfferKind.payLess,
        stay: 3,
        pay: 2,
        greenOnly: true,
      ),
      StayOffer(
        id: 's4p3',
        title: 'Stay 4, pay 3',
        detail: 'Outside peak season: the fourth night is on us.',
        kind: OfferKind.payLess,
        stay: 4,
        pay: 3,
        notPeak: true,
      ),
      StayOffer(
        id: 'honeymoon',
        title: 'Honeymoon',
        detail:
            'Within six months of your wedding, one of you stays at half the '
            'rate. Two nights or more.',
        kind: OfferKind.honeymoon,
      ),
    ],
    goodToKnow: [
      (
        'Children',
        'Welcome at every age. Under 6 stay free with their parents; 6 to '
            '16 pay half. Tastings are for 18 and over.',
      ),
      (
        'Single travellers',
        'A 50% supplement applies when one person has a Vineyard Suite.',
      ),
      ('Minimum stay', 'Two nights.'),
      (
        'Not included',
        'Spa treatments, library vintages, gratuities, and outings beyond '
            'the peninsula day.',
      ),
    ],
  );

  static const nyangani = LuxStay(
    id: 'sample-nyangani',
    sample: true,
    name: 'Nyangani Ridge Lodge',
    place: 'Nyanga',
    placePhoto: '${_p}dest_inyanga.jpg',
    country: 'Zimbabwe',
    style: 'Mountain lodge',
    offeredBy: 'LuxSav',
    tagline: 'Eight stone suites in the Eastern Highlands, above the falls',
    promise:
        'Your suite, every meal, the house cellar, the trout streams and '
        'the mountain paths: chosen once, settled once.',
    storyTitle: 'Where the mist lifts late',
    rhythmTitle: 'The rhythm of the highlands',
    leisure: 'The fire, the library, a walk to the dam',
    deposit: 200,
    story:
        'Stone and thatch on a ridge in the Eastern Highlands, with trout '
        'streams below and the country’s highest falls a walk away. The '
        'air is cool, the fires are lit by four, and the days are spent '
        'on foot, on horseback or with a rod. Every meal, every drink from '
        'the house cellar and every activity on the estate is part of '
        'your stay.',
    photos: [
      '${_p}stay_73_pamushana_cottage.jpg',
      '${_p}dest_inyanga.jpg',
      '${_p}stay_72_pungwe_drift_cottages.jpg',
      '${_p}stay_71_mutarazi_cottages.jpg',
    ],
    seasons: [
      StaySeason('peak', 'Peak', [(8, 1, 8, 31), (12, 16, 1, 5)]),
      StaySeason('high', 'High', [(4, 1, 7, 31), (9, 1, 10, 31)]),
      StaySeason('mid', 'Green', [(11, 1, 12, 15), (1, 6, 3, 31)], green: true),
    ],
    levyAdult: 10,
    levyChild: 5,
    suites: [
      Suite(
        id: 'ridge',
        name: 'Ridge Suite',
        summary:
            'Stone-walled, with a fireplace, a deep bath and a veranda '
            'that looks down the valley.',
        photo: '${_p}stay_72_pungwe_drift_cottages.jpg',
        photos: ['${_p}dest_inyanga.jpg'],
        basis: RateBasis.perPerson,
        rates: {'peak': 480, 'high': 390, 'mid': 290},
        sleeps: 3,
        maxAdults: 2,
        size: '60 m²',
        bed: 'King or twin',
        units: 6,
        features: [
          'Wood-burning fireplace',
          'Valley veranda',
          'Deep bath',
          'Hot-water bottles at turndown',
          'Stocked mini-bar',
        ],
        amenities: [
          ('Sleep', ['King or twin beds', 'Wool blankets', 'Electric blanket']),
          ('Bathroom', ['Bath and shower', 'Heated towel rail', 'Robes']),
          ('Outdoors', ['Veranda chairs', 'Walking sticks and maps']),
          ('Comforts', ['Tea and coffee tray', 'Wi-Fi', 'In-room safe']),
        ],
      ),
      Suite(
        id: 'cottage',
        name: 'Stone Cottage',
        summary:
            'Two bedrooms, a sitting room with a fire and a garden that '
            'runs down to the stream.',
        photo: '${_p}stay_73_pamushana_cottage.jpg',
        photos: ['${_p}stay_71_mutarazi_cottages.jpg'],
        basis: RateBasis.perUnit,
        rates: {'peak': 1500, 'high': 1250, 'mid': 900},
        sleeps: 4,
        maxAdults: 4,
        size: '120 m²',
        bed: 'King + two twins',
        units: 2,
        features: [
          'Two en-suite bedrooms',
          'Sitting room with a fireplace',
          'Stream-side garden',
          'Baby-sitting on request',
        ],
        amenities: [
          ('Sleep', ['King bed', 'Two twin beds', 'Cot on request']),
          ('Living', ['Sitting room', 'Fireplace', 'Kitchenette']),
          ('Outdoors', ['Garden', 'Braai', 'Stream bench']),
          ('Comforts', ['Games and books', 'Wi-Fi', 'Stocked mini-bar']),
        ],
      ),
    ],
    included: [
      Inclusion(
        Icons.restaurant_outlined,
        'All meals',
        'Breakfast, lunch, tea and dinner by the fire',
      ),
      Inclusion(
        Icons.wine_bar_outlined,
        'House drinks',
        'Wines, spirits, beers and soft drinks',
      ),
      Inclusion(
        Icons.hiking_outlined,
        'Guided hikes',
        'Ridge, forest and waterfall trails',
      ),
      Inclusion(
        Icons.phishing_outlined,
        'Trout fishing',
        'Rods, flies and a ghillie',
      ),
      Inclusion(
        Icons.water_outlined,
        'The falls',
        'Mutarazi Falls and the skywalk, once per stay',
      ),
      Inclusion(
        Icons.bedroom_baby_outlined,
        'Horse riding',
        'Out-rides for every level',
      ),
      Inclusion(
        Icons.airport_shuttle_outlined,
        'Transfers',
        'From Mutare and the Nyanga airstrip',
      ),
      Inclusion(
        Icons.local_laundry_service_outlined,
        'Laundry',
        'Returned the same day',
      ),
    ],
    dayRhythm: [
      ('06:30', 'Tea brought to your veranda'),
      ('07:00', 'A ridge walk as the mist lifts'),
      ('09:30', 'Breakfast by the window'),
      ('11:00', 'The stream with a rod, or the falls'),
      ('13:30', 'Lunch on the lawn'),
      ('15:30', 'A ride, then tea and scones by the fire'),
      ('19:30', 'Dinner, and the stars from the ridge'),
    ],
    experiences: [
      StayExperience(
        id: 'ridge',
        title: 'Sunrise ridge walk',
        detail: 'An hour up to the viewpoint, with coffee at the top.',
        photo: '${_p}stay_71_mutarazi_cottages.jpg',
        slots: {DaySlot.morning},
        duration: '2½ hours',
      ),
      StayExperience(
        id: 'falls',
        title: 'Mutarazi Falls and the skywalk',
        detail:
            'The country’s highest falls from a bridge across the gorge. '
            'Fees included, once per guest.',
        photo: '${_p}dest_inyanga.jpg',
        slots: {DaySlot.morning, DaySlot.afternoon},
        duration: '4 hours',
        minAge: 8,
        oncePerStay: true,
      ),
      StayExperience(
        id: 'trout',
        title: 'Trout fishing',
        detail: 'On the estate’s stream and dams. Rods and flies supplied.',
        photo: '${_p}stay_72_pungwe_drift_cottages.jpg',
        slots: {DaySlot.morning, DaySlot.afternoon},
        duration: '3 hours',
      ),
      StayExperience(
        id: 'ride',
        title: 'Afternoon out-ride',
        detail: 'On horseback through the pines and open moorland.',
        photo: '${_p}stay_71_mutarazi_cottages.jpg',
        slots: {DaySlot.afternoon},
        duration: '2 hours',
        minAge: 8,
      ),
      StayExperience(
        id: 'fire',
        title: 'Fireside dinner',
        detail: 'Trout from the stream and a fire in the hearth.',
        photo: '${_p}stay_73_pamushana_cottage.jpg',
        slots: {DaySlot.evening},
        duration: 'Evening',
      ),
      StayExperience(
        id: 'stars',
        title: 'Stargazing on the ridge',
        detail: 'Blankets, a flask and a very dark sky.',
        photo: '${_p}dest_inyanga.jpg',
        slots: {DaySlot.evening},
        duration: '1 hour',
      ),
    ],
    extras: [
      StayExtra(
        id: 'zip',
        title: 'Skyline zip over the gorge',
        detail: 'Across the Mutarazi gorge, beside the falls.',
        price: 80,
        unit: ExtraUnit.perPerson,
        icon: Icons.paragliding_outlined,
        photo: '${_p}dest_inyanga.jpg',
      ),
      StayExtra(
        id: 'guide',
        title: 'Private guide for a day',
        detail: 'To Mount Nyangani, the forts or the tea estates.',
        price: 150,
        unit: ExtraUnit.perBooking,
        icon: Icons.hiking_outlined,
        maxCount: 3,
      ),
      StayExtra(
        id: 'picnic',
        title: 'Private picnic at the falls',
        detail: 'A hamper carried in, and the view to yourselves.',
        price: 60,
        unit: ExtraUnit.perPerson,
        icon: Icons.local_bar_outlined,
      ),
      StayExtra(
        id: 'spa',
        title: 'Fireside massage',
        detail: 'Sixty minutes in your suite, by the fire.',
        price: 70,
        unit: ExtraUnit.perPerson,
        icon: Icons.spa_outlined,
        maxCount: 3,
      ),
    ],
    offers: [
      StayOffer(
        id: 's3p2',
        title: 'Stay 3, pay 2',
        detail: 'In the green season: every third night is on us.',
        kind: OfferKind.payLess,
        stay: 3,
        pay: 2,
        greenOnly: true,
      ),
      StayOffer(
        id: 's4p3',
        title: 'Stay 4, pay 3',
        detail: 'Outside peak season: the fourth night is on us.',
        kind: OfferKind.payLess,
        stay: 4,
        pay: 3,
        notPeak: true,
      ),
      StayOffer(
        id: 'honeymoon',
        title: 'Honeymoon',
        detail:
            'Within six months of your wedding, one of you stays at half the '
            'rate. Two nights or more.',
        kind: OfferKind.honeymoon,
      ),
    ],
    goodToKnow: [
      (
        'Children',
        'Welcome at every age. Under 6 stay free with their parents; 6 to '
            '16 pay half. The skywalk and rides are for 8 and over.',
      ),
      (
        'Single travellers',
        'A 50% supplement applies when one person has a Ridge Suite.',
      ),
      (
        'Conservation contribution',
        'US\$10 an adult and US\$5 a child a night, paid on top. It funds '
            'trail upkeep and the streams’ trout hatchery.',
      ),
      ('Minimum stay', 'Two nights.'),
      (
        'Not included',
        'Spa, premium wines and champagne, gratuities, and outings beyond '
            'the estate.',
      ),
    ],
  );

  static const all = [kalunda, rimal, pwani, silverkloof, nyangani];
}
