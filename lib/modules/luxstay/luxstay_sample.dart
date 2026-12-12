import 'package:flutter/material.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';

/// Design samples for tests and the screenshot harness, never shown to a
/// traveller: the live lodges come from the portal (TheHideSeeder holds the
/// same words and rates). The Hide, Hwange National Park, Zimbabwe, from
/// thehide.com and The Hide's International Rack Rates 2026/2027.
///
/// Rates are per person per night in US dollars and include every meal and
/// drink, laundry, Wi-Fi, all activities, 15.5% VAT and the 2% tourism levy.
/// National park fees and the conservation fund are paid on top (the levy).
class LuxStaySample {
  LuxStaySample._();

  static const _p = 'assets/images/luxstays/';

  /// The Hide's seasons: high June to October, mid April and May, green
  /// November to March.
  static const _seasons = [
    StaySeason('peak', 'High', [(6, 1, 10, 31)]),
    StaySeason('mid', 'Mid', [(4, 1, 5, 31)]),
    StaySeason('green', 'Green', [(11, 1, 3, 31)], green: true),
  ];

  /// US$24 national park fees and US$20 conservation fund an adult a night;
  /// US$12 and US$10 a child.
  static const _levyAdult = 44.0;
  static const _levyChild = 22.0;

  static const _included = [
    Inclusion(
      Icons.restaurant_outlined,
      'All meals and snacks',
      'Breakfast, lunch, afternoon tea, dinner and bush breakfasts',
    ),
    Inclusion(
      Icons.wine_bar_outlined,
      'All drinks',
      'Wines from the cellar, spirits, beers, teas and coffee',
    ),
    Inclusion(
      Icons.landscape_outlined,
      'All activities',
      'Game drives, walks, night drives and birding, as many as you like',
    ),
    Inclusion(
      Icons.visibility_outlined,
      'The Waterhole Hide',
      'An underground hide at eye level with the elephants',
    ),
    Inclusion(
      Icons.local_laundry_service_outlined,
      'Laundry',
      'Washed and returned during your stay',
    ),
    Inclusion(Icons.wifi, 'Wi-Fi', 'In the main areas'),
    Inclusion(
      Icons.receipt_long_outlined,
      'Taxes',
      '15.5% VAT and the 2% tourism levy',
    ),
  ];

  static const _rhythm = [
    ('05:30', 'Tea or coffee brought to your veranda'),
    ('06:00', 'Out on foot or by vehicle, when the animals are moving'),
    ('10:30', 'Brunch, or a picnic breakfast in the bush'),
    ('12:00', 'The pool, a siesta or the Waterhole Hide'),
    ('15:30', 'Afternoon tea'),
    ('16:00', 'Afternoon drive, with sundowners'),
    ('19:30', 'Dinner, then a night drive if you like'),
  ];

  static const _drive = StayExperience(
    id: 'drive',
    title: 'Game drives',
    detail:
        'In open vehicles across Zimbabwe’s largest national park, in '
        'search of lion, wild dog, cheetah and the great herds of elephant.',
    photo: '${_p}hide_drive.jpg',
    slots: {DaySlot.morning, DaySlot.afternoon},
    duration: '3 to 4 hours',
  );

  static const _walk = StayExperience(
    id: 'walk',
    title: 'Walking safari',
    detail:
        'On foot with an armed, professional guide: tracks, termite '
        'cities, dung beetles and the toothbrush tree, and big game when '
        'it comes.',
    photo: '${_p}hide_walk.jpg',
    slots: {DaySlot.morning},
    duration: '3 hours',
  );

  static const _waterhole = StayExperience(
    id: 'waterhole',
    title: 'The Waterhole Hide',
    detail:
        'Down the steps from the deck, past the wine cellar and along a '
        'ten-metre tunnel to a window at the water’s edge. No guide needed.',
    photo: '${_p}hide_waterhole.jpg',
    slots: {DaySlot.morning, DaySlot.afternoon, DaySlot.evening},
    duration: 'Any time',
  );

  static const _birding = StayExperience(
    id: 'birding',
    title: 'Birding',
    detail:
        'More than 400 species are recorded in Hwange, from lilac-breasted '
        'rollers to raptors on the open vlei.',
    photo: '${_p}hide_birding.jpg',
    slots: {DaySlot.morning, DaySlot.afternoon},
    duration: '2 to 3 hours',
  );

  static const _nightDrive = StayExperience(
    id: 'night',
    title: 'Night drive',
    detail:
        'After dinner, with a spotlight: the nocturnal life you rarely see '
        'elsewhere, as the concession is private.',
    photo: '${_p}hide_lions.jpg',
    slots: {DaySlot.evening},
    duration: '1½ hours',
  );

  static const _dovesNest = StayExperience(
    id: 'doves',
    title: 'A night in The Dove’s Nest',
    detail:
        'A treehouse on the plain ten minutes from camp, for two: dinner '
        'and drinks on the lookout, an outdoor bath, a radio, and your '
        'guide back at dawn. Free with a stay of three nights or more.',
    photo: '${_p}hide_doves_bed.jpg',
    slots: {DaySlot.evening},
    duration: 'Overnight',
    oncePerStay: true,
  );

  static const _goodToKnowShared = [
    (
      'Park and conservation fees',
      'Paid on top: US\$24 national park fees and US\$20 conservation fund '
          'an adult a night; US\$12 and US\$10 a child aged 6 to 12. They '
          'can change without notice.',
    ),
    (
      'Getting there',
      'Fly into Victoria Falls, then two and a half to three hours by road '
          'to Hwange Main Camp, where The Hide meets you for a game drive of '
          'a little over an hour into camp. Or a 35-minute light-aircraft '
          'flight to Umtshibi airfield, 40 minutes from camp.',
    ),
    (
      'Weather',
      'May to August is dry, with warm days around 26°C and nights near '
          '7°C. October is the hottest month, past 40°C. The rains run from '
          'late November into March, with the green season’s lower rates.',
    ),
  ];

  static const mainCamp = LuxStay(
    id: 'the-hide-main-camp',
    name: 'The Hide',
    place: 'Hwange National Park',
    placePhoto: '${_p}place_hwange.jpg',
    country: 'Zimbabwe',
    style: 'Tented safari camp',
    offeredBy: 'The Hide',
    sample: true,
    deposit: 200,
    tagline: 'Ten tents on a private concession, facing the waterhole',
    promise:
        'Your tent, every meal and drink, and as many drives and walks as '
        'you like: one price, chosen once.',
    storyTitle: 'Where the elephants come to drink',
    rhythmTitle: 'Shaped around you',
    leisure: 'The Waterhole Hide, plunge pool, fire pit',
    story:
        'The Hide stands on a private five-square-kilometre concession on '
        'the eastern edge of Hwange National Park, and its waterhole is the '
        'only permanent water for a long way around. Elephant, giraffe, '
        'zebra, kudu and waterbuck come down to it all day; lion come in '
        'from time to time, and wild dog have made kills in full view of '
        'camp. Long voted Zimbabwe’s best tented safari camp, it is still '
        'family owned.\n\n'
        'Coffee arrives at your veranda with the first hornbills. Days are '
        'yours to shape: a walk at dawn, a drive after breakfast, the pool '
        'at noon, and after dinner a drive by spotlight. Under the deck, a '
        'tunnel past the wine cellar leads to a hide at the water’s edge, '
        'so the elephants are never far away.',
    photos: [
      '${_p}hide_main_deck.jpg',
      '${_p}hide_main_hero.jpg',
      '${_p}hide_main_firepit.jpg',
      '${_p}hide_main_tent.jpg',
      '${_p}hide_main_pool.jpg',
      '${_p}hide_main_dining.jpg',
      '${_p}hide_main_lounge.jpg',
    ],
    seasons: _seasons,
    levyAdult: _levyAdult,
    levyChild: _levyChild,
    suites: [
      Suite(
        id: 'deluxe',
        name: 'Deluxe Tent',
        summary:
            'A spacious tent with a private veranda over the waterhole, '
            'twin or double beds, and an indoor or outdoor bath.',
        photo: '${_p}hide_main_tent.jpg',
        photos: ['${_p}hide_main_firepit.jpg', '${_p}hide_main_deck.jpg'],
        basis: RateBasis.perPerson,
        rates: {'peak': 835, 'mid': 595, 'green': 467},
        sleeps: 2,
        bed: 'Twin or double',
        features: [
          'Private veranda with waterhole views',
          'Indoor and outdoor bath or shower',
          'Morning tea or coffee to your tent',
          'Fan-cooled in summer, hot water bottles in winter',
        ],
        amenities: [
          ('Sleep', ['Twin or double beds', 'Warm blankets in winter']),
          ('Bathroom', ['Bath and shower, inside or out']),
          ('Outdoors', ['Private veranda', 'Waterhole views']),
        ],
      ),
      Suite(
        id: 'honeymoon',
        name: 'Honeymoon Deluxe Tent',
        summary:
            'The deluxe tent for two, with an outdoor bath and the waterhole '
            'in front of you.',
        photo: '${_p}hide_main_firepit.jpg',
        photos: ['${_p}hide_doves_bath.jpg', '${_p}hide_main_deck.jpg'],
        basis: RateBasis.perPerson,
        rates: {'peak': 835, 'mid': 595, 'green': 467},
        sleeps: 2,
        bed: 'Double',
        features: [
          'Outdoor bath',
          'Private veranda with waterhole views',
          'A night in The Dove’s Nest with three nights or more',
        ],
      ),
      Suite(
        id: 'family',
        name: 'Family Deluxe Tent',
        summary:
            'A larger deluxe tent for two adults and two children aged 10 '
            'or over.',
        photo: '${_p}hide_main_deck.jpg',
        photos: ['${_p}hide_main_pool.jpg'],
        basis: RateBasis.perPerson,
        rates: {'peak': 835, 'mid': 595, 'green': 467},
        sleeps: 4,
        maxAdults: 2,
        bed: 'Double and two singles',
        features: [
          'Room for two children aged 10 and over',
          'Private veranda with waterhole views',
        ],
      ),
    ],
    included: _included,
    dayRhythm: _rhythm,
    experiences: [_drive, _walk, _waterhole, _birding, _nightDrive, _dovesNest],
    extras: [
      StayExtra(
        id: 'vehicle',
        title: 'Private vehicle and guide',
        detail: 'Your own vehicle and guide for every activity, a night.',
        price: 460,
        unit: ExtraUnit.perNight,
        icon: Icons.directions_car_filled_outlined,
        photo: '${_p}hide_drive.jpg',
      ),
      StayExtra(
        id: 'transfer',
        title: 'Road transfer from Victoria Falls',
        detail:
            'Victoria Falls to Hwange Main Camp and back, two or three '
            'guests. The Hide collects you there.',
        price: 260,
        unit: ExtraUnit.perPerson,
        icon: Icons.airport_shuttle_outlined,
      ),
    ],
    offers: [],
    goodToKnow: [
      (
        'Children',
        'Children 10 and over are welcome in the main camp: 10 to 12 pay '
            'half the adult rate sharing with adults, and from 13 the full '
            'rate. Families with younger children stay at Tom’s Little Hide '
            'or The Private Hide.',
      ),
      (
        'Travelling alone',
        'A 25% single supplement in the high season. In the green and mid '
            'seasons the first single room is free, then 25%.',
      ),
      (
        'The Dove’s Nest',
        'A free night in the treehouse for two, with a stay of three nights '
            'or more. Book it ahead: there is one.',
      ),
      ..._goodToKnowShared,
    ],
  );

  static const tomsLittleHide = LuxStay(
    id: 'toms-little-hide',
    name: 'Tom’s Little Hide',
    place: 'Hwange National Park',
    placePhoto: '${_p}place_hwange.jpg',
    country: 'Zimbabwe',
    style: 'Exclusive safari house',
    offeredBy: 'The Hide',
    sample: true,
    deposit: 200,
    tagline: 'A safari house for one family, with its own guide and pool',
    promise:
        'The whole house, your own guide and vehicle, every meal and drink '
        'and every activity, for your family alone.',
    storyTitle: 'A house of your own in the wild',
    rhythmTitle: 'Your family’s day, on your time',
    leisure: 'Splash pool, fire pit, waterhole views',
    story:
        'Built as a tribute to Tom Preston, Tom’s Little Hide is a '
        'safari house just along from The Hide, and only ever booked by '
        'one party at a time. Four en-suite rooms open onto a central '
        'dining room, a veranda, a splash pool and a fire pit, all looking '
        'out over the waterhole.\n\n'
        'Children of every age are welcome. Your own guide and vehicle go '
        'where you want, when you want, and the house keeps your hours: '
        'a night drive for the children to find bushbabies and the stars, '
        'and a quiet drink for the grown-ups when they set out with the '
        'guides.',
    photos: [
      '${_p}hide_toms_pool.jpg',
      '${_p}hide_toms_firepit.jpg',
      '${_p}hide_toms_bedroom.jpg',
      '${_p}hide_toms_dining.jpg',
      '${_p}hide_toms_lounge.jpg',
      '${_p}hide_toms_bath.jpg',
    ],
    seasons: _seasons,
    levyAdult: _levyAdult,
    levyChild: _levyChild,
    suites: [
      Suite(
        id: 'house',
        name: 'The whole house',
        summary:
            'Four en-suite rooms for up to six adults and four children, or '
            'eight adults. Booked by one party only.',
        photo: '${_p}hide_toms_pool.jpg',
        photos: [
          '${_p}hide_toms_bedroom.jpg',
          '${_p}hide_toms_twin.jpg',
          '${_p}hide_toms_bath.jpg',
        ],
        basis: RateBasis.perPerson,
        rates: {'peak': 910, 'mid': 662, 'green': 562},
        sleeps: 10,
        maxAdults: 8,
        bed: 'Four rooms, double or twin',
        units: 1,
        features: [
          'Four en-suite, mosquito-proofed rooms',
          'Central dining room and veranda',
          'Splash pool and fire pit',
          'Waterhole views',
        ],
        amenities: [
          ('Sleep', ['Double or twin rooms', 'Fans in summer']),
          ('Living', ['Dining room', 'Veranda', 'Fire pit']),
          ('Outdoors', ['Splash pool', 'Waterhole views']),
        ],
        privileges: ['Private guide and vehicle', 'Private dining and drinks'],
      ),
    ],
    included: [
      Inclusion(
        Icons.directions_car_filled_outlined,
        'Private guide and vehicle',
        'For every activity, on your own timetable',
      ),
      ..._included,
    ],
    dayRhythm: _rhythm,
    experiences: [_drive, _walk, _waterhole, _nightDrive, _birding, _dovesNest],
    extras: [
      StayExtra(
        id: 'transfer',
        title: 'Road transfer from Victoria Falls',
        detail:
            'Victoria Falls to Hwange Main Camp and back. The Hide collects '
            'you there.',
        price: 260,
        unit: ExtraUnit.perPerson,
        icon: Icons.airport_shuttle_outlined,
      ),
    ],
    offers: [],
    minNights: 2,
    goodToKnow: [
      (
        'Rates',
        'US\$562, 662 or 910 an adult a night for the first four adults '
            '(green, mid, high); US\$500, 600 or 850 for each adult after. '
            'Children US\$252, 300 or 425; under 5 stay free. At least four '
            'paying adults.',
      ),
      ('Children', 'Welcome at every age: the house is yours alone.'),
      ..._goodToKnowShared,
    ],
  );

  static const privateHide = LuxStay(
    id: 'the-private-hide',
    name: 'The Private Hide',
    place: 'Hwange National Park',
    placePhoto: '${_p}place_hwange.jpg',
    country: 'Zimbabwe',
    style: 'Private safari camp',
    offeredBy: 'The Hide',
    sample: true,
    deposit: 200,
    tagline: 'Your own camp at The Hide, with a pool deck and 360° views',
    promise:
        'A camp of your own: private dining, lounge and pool, your own guide '
        'and vehicle, every meal, drink and activity.',
    storyTitle: 'Where time stands still',
    rhythmTitle: 'Your camp’s day, your way',
    leisure: 'Splash pool, sun deck, fire pit',
    story:
        'The Private Hide turns a corner of The Hide into a camp of your '
        'own. Up to four of the deluxe tents, numbers 4 to 7, are set '
        'aside for you around a private dining and lounge area, a splash '
        'pool and a sun deck with views all the way round, and the '
        'waterhole close by.\n\n'
        'It suits couples who want the place to themselves, and families '
        'and friends gathering for a celebration. Children are welcome. '
        'Your guide and vehicle are yours alone, up to four outings a day, '
        'and dinner is served where and when you choose.',
    photos: [
      '${_p}hide_private_deck.jpg',
      '${_p}hide_private_sunset.jpg',
      '${_p}hide_private_lounge.jpg',
      '${_p}hide_private_viewing.jpg',
      '${_p}hide_private_elephants.jpg',
      '${_p}hide_private_food.jpg',
    ],
    seasons: _seasons,
    levyAdult: _levyAdult,
    levyChild: _levyChild,
    suites: [
      Suite(
        id: 'camp',
        name: 'The private camp',
        summary:
            'Deluxe tents 4 to 7 with your own dining, lounge and pool, for '
            'up to six adults and four children, or eight adults.',
        photo: '${_p}hide_private_lounge.jpg',
        photos: [
          '${_p}hide_main_tent.jpg',
          '${_p}hide_private_deck.jpg',
          '${_p}hide_private_bar.jpg',
        ],
        basis: RateBasis.perPerson,
        rates: {'peak': 1008, 'mid': 756, 'green': 650},
        sleeps: 10,
        maxAdults: 8,
        bed: 'Deluxe and family tents',
        units: 1,
        features: [
          'Private dining and lounge area',
          'Splash pool, sun loungers and deck',
          '360-degree views, waterhole nearby',
          'Fans in every tent, mosquito-proofed',
        ],
        privileges: [
          'Private guide and vehicle',
          'Exclusive dining and drinks',
        ],
      ),
    ],
    included: [
      Inclusion(
        Icons.directions_car_filled_outlined,
        'Private guide and vehicle',
        'Up to four outings a day',
      ),
      ..._included,
    ],
    dayRhythm: _rhythm,
    experiences: [_drive, _walk, _waterhole, _nightDrive, _birding, _dovesNest],
    extras: [
      StayExtra(
        id: 'transfer',
        title: 'Road transfer from Victoria Falls',
        detail:
            'Victoria Falls to Hwange Main Camp and back. The Hide collects '
            'you there.',
        price: 260,
        unit: ExtraUnit.perPerson,
        icon: Icons.airport_shuttle_outlined,
      ),
    ],
    offers: [],
    goodToKnow: [
      (
        'Rates',
        'US\$650, 756 or 1,008 an adult a night for the first two adults '
            '(green, mid, high); US\$500, 600 or 850 for each adult after. '
            'Children US\$252, 300 or 425; under 5 stay free. At least two '
            'paying adults.',
      ),
      ('Children', 'Welcome at every age: the camp is yours alone.'),
      ..._goodToKnowShared,
    ],
  );

  static const dovesNest = LuxStay(
    id: 'the-doves-nest',
    name: 'The Dove’s Nest',
    place: 'Hwange National Park',
    placePhoto: '${_p}place_hwange.jpg',
    country: 'Zimbabwe',
    style: 'Treehouse sleep-out',
    offeredBy: 'The Hide',
    sample: true,
    deposit: 200,
    tagline: 'A treehouse on the plain, one night of your stay at The Hide',
    promise:
        'Three nights or more at The Hide, every meal, drink and activity, '
        'and one night of them in the treehouse, for two.',
    storyTitle: 'A night with only the stars for company',
    rhythmTitle: 'Your night in the treehouse',
    leisure: 'Lookout platform, outdoor bath, private dinner',
    minNights: 3,
    story:
        'The Dove’s Nest is a treehouse in a great tree ten minutes from '
        'The Hide, looking over an open, tree-lined vlei and pan. It is '
        'The Hide’s gift to guests who stay three nights or more: one of '
        'those nights, for two, away from everything.\n\n'
        'After the afternoon game drive your guide brings you out, gives '
        'you a safety briefing and a radio, and leaves you to dinner and '
        'drinks on the lookout platform as the animals come to the pan. '
        'There is an outdoor bath and shower, and a canvas bedroom with '
        'gauze windows onto the night. At first light your guide collects '
        'you for breakfast back in camp. Your tent at The Hide stays yours '
        'throughout.',
    photos: [
      '${_p}hide_doves_bed.jpg',
      '${_p}hide_doves_tree.jpg',
      '${_p}hide_doves_deck.jpg',
      '${_p}hide_doves_room.jpg',
      '${_p}hide_doves_bath.jpg',
      '${_p}hide_doves_dinner.jpg',
    ],
    seasons: _seasons,
    levyAdult: _levyAdult,
    levyChild: _levyChild,
    suites: [
      Suite(
        id: 'doves',
        name: 'Deluxe Tent with a night in The Dove’s Nest',
        summary:
            'Your deluxe tent at The Hide for the whole stay, and one night '
            'of it in the treehouse. Three nights or more, for two.',
        photo: '${_p}hide_doves_bed.jpg',
        photos: [
          '${_p}hide_doves_tree.jpg',
          '${_p}hide_doves_bath.jpg',
          '${_p}hide_main_tent.jpg',
        ],
        basis: RateBasis.perPerson,
        rates: {'peak': 835, 'mid': 595, 'green': 467},
        sleeps: 2,
        bed: 'Double',
        features: [
          'One night in the treehouse, at no extra cost',
          'Private dinner and drinks on the lookout',
          'Outdoor bath and shower',
          'Canvas bedroom with gauze windows',
          'Radio to camp, and a dawn pick-up for breakfast',
        ],
        amenities: [
          ('The treehouse', ['Lookout platform', 'Canvas bedroom']),
          ('Bathroom', ['Outdoor bath', 'Outdoor shower']),
          ('At The Hide', ['Your deluxe tent for the whole stay']),
        ],
      ),
    ],
    included: [
      Inclusion(
        Icons.nights_stay_outlined,
        'A night in The Dove’s Nest',
        'With dinner and drinks on the lookout',
      ),
      ..._included,
    ],
    dayRhythm: [
      ('16:00', 'Afternoon game drive'),
      ('18:00', 'To the treehouse: a briefing and a radio'),
      ('18:30', 'Sundowners on the lookout as the pan comes alive'),
      ('19:30', 'A private dinner, then the outdoor bath'),
      ('05:30', 'Your guide collects you at first light'),
      ('07:00', 'Breakfast back at The Hide'),
    ],
    experiences: [_drive, _walk, _waterhole, _nightDrive, _birding],
    extras: [
      StayExtra(
        id: 'transfer',
        title: 'Road transfer from Victoria Falls',
        detail:
            'Victoria Falls to Hwange Main Camp and back, two or three '
            'guests. The Hide collects you there.',
        price: 260,
        unit: ExtraUnit.perPerson,
        icon: Icons.airport_shuttle_outlined,
      ),
    ],
    offers: [],
    goodToKnow: [
      (
        'How it works',
        'The Dove’s Nest is free with a stay of three nights or more at '
            'The Hide: you pay for your deluxe tent only. There is one '
            'treehouse, so the night depends on availability; we book it '
            'with your stay.',
      ),
      (
        'Who it suits',
        'Couples on honeymoon or an anniversary, and travellers alone. Two '
            'adults at most.',
      ),
      ..._goodToKnowShared,
    ],
  );

  static const all = [mainCamp, privateHide, tomsLittleHide, dovesNest];
}
