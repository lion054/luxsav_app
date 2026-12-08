import 'package:flutter/material.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';

/// One made-up lodge to design LuxStays around, laid out like the full-board
/// contracts in hand (seasons, suites, child policy, levy, inclusions, extras,
/// offers). Its name and prices are invented; it is marked as a preview and
/// can't be booked. Real lodges come from the portal in phase 2.
class LuxStaySample {
  LuxStaySample._();

  static const _p = 'assets/images/catalogue/';

  static const kalunda = LuxStay(
    id: 'sample-kalunda',
    sample: true,
    name: 'Kalunda River Reserve',
    place: 'Victoria Falls',
    country: 'Zimbabwe',
    offeredBy: 'LuxSav',
    tagline: 'Sixteen suites on the Zambezi, 25 minutes from the Falls',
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
      ),
      Suite(
        id: 'family',
        name: 'River Family Suite',
        summary:
            'A River Suite with an adjoining children’s room, both en suite, '
            'and your own safari vehicle for the stay.',
        photo: '${_p}stay_4_palm_river_lodge.jpg',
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
        privileges: ['Private 4×4 safari vehicle', 'One private boat cruise'],
      ),
      Suite(
        id: 'villa',
        name: 'The River House',
        summary:
            'Four en-suite bedrooms, a private pool and your own host and '
            'chef. The reserve’s most private address.',
        photo: '${_p}stay_73_pamushana_cottage.jpg',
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

  static const all = [kalunda];
}
