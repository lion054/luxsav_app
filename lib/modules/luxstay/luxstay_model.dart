import 'package:flutter/material.dart';

/// The icon for a name the portal sends with an inclusion or an extra.
IconData stayIcon(String name) => switch (name) {
  'restaurant' => Icons.restaurant_outlined,
  'wine' => Icons.wine_bar_outlined,
  'landscape' => Icons.landscape_outlined,
  'visibility' => Icons.visibility_outlined,
  'laundry' => Icons.local_laundry_service_outlined,
  'wifi' => Icons.wifi,
  'receipt' => Icons.receipt_long_outlined,
  'car' => Icons.directions_car_filled_outlined,
  'nights' => Icons.nights_stay_outlined,
  'transfer' => Icons.airport_shuttle_outlined,
  'spa' => Icons.spa_outlined,
  'pool' => Icons.pool_outlined,
  'flight' => Icons.flight_outlined,
  _ => Icons.check_circle_outline,
};

/// A fully inclusive (full board) luxury stay, shaped like the contracts the
/// lodges send us: seasons, suites priced per person sharing or per unit, a
/// child policy, a conservation levy, what the rate includes, the
/// experiences guests choose from each day, paid extras, and offers.
///
/// The portal sends these with each place's catalogue (a stay's `luxstay`)
/// and prices a booking the same way [StayQuote] does; [LuxStaySample] holds
/// design samples for tests and screenshots only.
class LuxStay {
  const LuxStay({
    required this.id,
    required this.name,
    required this.place,
    required this.country,
    required this.tagline,
    required this.story,
    required this.photos,
    required this.seasons,
    required this.suites,
    required this.included,
    required this.dayRhythm,
    required this.experiences,
    required this.extras,
    required this.offers,
    required this.goodToKnow,
    required this.levyAdult,
    required this.levyChild,
    required this.style,
    required this.promise,
    required this.storyTitle,
    required this.rhythmTitle,
    this.leisure = 'Pool, spa, your terrace',
    this.deposit = 0,
    this.depositPercent = 0,
    this.minNights = 2,
    this.offeredBy,
    this.placePhoto,
    this.sample = false,
    this.hotelId,
    this.minChildAge = 0,
    this.childFreeBelow = 6,
    this.childHalfTo = 16,
    this.singleSupplement = 0.5,
  });

  /// A lodge as the portal sends it in a catalogue stay's `luxstay`.
  factory LuxStay.fromJson(Map<String, dynamic> j) {
    double n(Object? v, [double or = 0]) => (v as num?)?.toDouble() ?? or;
    List<Map<String, dynamic>> rows(Object? v) => [
      for (final e in (v as List? ?? const []))
        Map<String, dynamic>.from(e as Map),
    ];
    List<(String, String)> pairs(Object? v) => [
      for (final e in (v as List? ?? const []))
        if (e is List && e.length >= 2) ('${e[0]}', '${e[1]}'),
    ];
    Map<String, double> rates(Object? v) => {
      for (final e in ((v as Map?) ?? const {}).entries)
        '${e.key}': (e.value as num).toDouble(),
    };
    final photos = [for (final p in (j['photos'] as List? ?? const [])) '$p'];
    final cover = photos.isEmpty ? '' : photos.first;
    return LuxStay(
      id: '${j['id']}',
      hotelId: (j['hotel_id'] as num?)?.toInt(),
      name: '${j['name'] ?? ''}',
      place: '${j['place'] ?? ''}',
      country: '${j['country'] ?? ''}',
      placePhoto: j['place_photo'] as String?,
      offeredBy: j['offered_by'] as String?,
      style: '${j['style'] ?? ''}',
      tagline: '${j['tagline'] ?? ''}',
      promise: '${j['promise'] ?? ''}',
      storyTitle: '${j['story_title'] ?? ''}',
      story: '${j['story'] ?? ''}',
      rhythmTitle: '${j['rhythm_title'] ?? ''}',
      leisure: '${j['leisure'] ?? ''}',
      photos: photos,
      seasons: [
        for (final s in rows(j['seasons']))
          StaySeason('${s['id']}', '${s['name'] ?? s['id']}', [
            for (final r in (s['ranges'] as List? ?? const []))
              if (r is List && r.length == 4)
                (
                  (r[0] as num).toInt(),
                  (r[1] as num).toInt(),
                  (r[2] as num).toInt(),
                  (r[3] as num).toInt(),
                ),
          ], green: s['green'] == true),
      ],
      suites: [
        for (final r in rows(j['suites']))
          Suite(
            id: '${r['id']}',
            roomId: (r['id'] as num?)?.toInt(),
            name: '${r['name'] ?? ''}',
            summary: '${r['summary'] ?? ''}',
            photo: (r['photo'] as String?) ?? cover,
            photos: [for (final p in (r['photos'] as List? ?? const [])) '$p'],
            basis: r['basis'] == 'per_unit'
                ? RateBasis.perUnit
                : RateBasis.perPerson,
            rates: rates(r['rates']),
            childRates: r['child_rates'] == null
                ? null
                : rates(r['child_rates']),
            extraAdultsAfter: ((r['extra_adults'] as Map?)?['after'] as num?)
                ?.toInt(),
            extraAdultRates: rates((r['extra_adults'] as Map?)?['rates']),
            roomType: (r['room_type'] as String?)?.trim(),
            plan: (r['plan'] as String?)?.trim(),
            singleRates: r['single_rates'] == null
                ? null
                : rates(r['single_rates']),
            sleeps: (r['sleeps'] as num?)?.toInt() ?? 2,
            maxAdults: (r['max_adults'] as num?)?.toInt() ?? 2,
            size: r['size'] as String?,
            bed: r['bed'] as String?,
            units: (r['units'] as num?)?.toInt(),
            features: [
              for (final f in (r['features'] as List? ?? const [])) '$f',
            ],
            privileges: [
              for (final f in (r['privileges'] as List? ?? const [])) '$f',
            ],
            amenities: [
              for (final a in (r['amenities'] as List? ?? const []))
                if (a is List && a.length >= 2)
                  ('${a[0]}', [for (final i in (a[1] as List)) '$i']),
            ],
          ),
      ],
      included: [
        for (final i in rows(j['included']))
          Inclusion(
            stayIcon('${i['icon'] ?? ''}'),
            '${i['title'] ?? ''}',
            '${i['detail'] ?? ''}',
          ),
      ],
      dayRhythm: pairs(j['day_rhythm']),
      experiences: [
        for (final e in rows(j['experiences']))
          StayExperience(
            id: '${e['id']}',
            title: '${e['title'] ?? ''}',
            detail: '${e['detail'] ?? ''}',
            photo: (e['photo'] as String?) ?? cover,
            slots: {
              for (final s in (e['slots'] as List? ?? const []))
                ...DaySlot.values.where((d) => d.name == s),
            },
            duration: '${e['duration'] ?? ''}',
            minAge: (e['min_age'] as num?)?.toInt() ?? 0,
            oncePerStay: e['once_per_stay'] == true,
          ),
      ],
      extras: [
        for (final e in rows(j['extras']))
          StayExtra(
            id: '${e['id']}',
            title: '${e['title'] ?? ''}',
            detail: '${e['detail'] ?? ''}',
            price: n(e['price']),
            unit: switch (e['unit']) {
              'per_person' => ExtraUnit.perPerson,
              'per_night' => ExtraUnit.perNight,
              'per_booking' => ExtraUnit.perBooking,
              _ => ExtraUnit.perStay,
            },
            icon: stayIcon('${e['icon'] ?? ''}'),
            photo: e['photo'] as String?,
            maxCount: (e['max'] as num?)?.toInt() ?? 1,
          ),
      ],
      offers: [
        for (final o in rows(j['offers']))
          StayOffer(
            id: '${o['id'] ?? o['title']}',
            title: '${o['title'] ?? ''}',
            detail: '${o['detail'] ?? ''}',
            kind: o['kind'] == 'honeymoon'
                ? OfferKind.honeymoon
                : OfferKind.payLess,
            stay: (o['stay'] as num?)?.toInt() ?? 0,
            pay: (o['pay'] as num?)?.toInt() ?? 0,
            greenOnly: o['green_only'] == true,
            notPeak: o['not_peak'] == true,
            perPersonOnly: o['per_person_only'] != false,
          ),
      ],
      goodToKnow: pairs(j['good_to_know']),
      levyAdult: n(j['levy_adult']),
      levyChild: n(j['levy_child']),
      deposit: n(j['deposit']),
      depositPercent: n(j['deposit_percent']),
      minNights: (j['min_nights'] as num?)?.toInt() ?? 1,
      minChildAge: (j['min_child_age'] as num?)?.toInt() ?? 0,
      childFreeBelow: (j['child_free_below'] as num?)?.toInt() ?? 6,
      childHalfTo: (j['child_half_to'] as num?)?.toInt() ?? 16,
      singleSupplement: n(j['single_supplement'], 0.5),
    );
  }

  /// The portal's hotel id: what a booking is made against. Null for a
  /// design sample, which is never booked.
  final int? hotelId;

  /// The youngest child the lodge takes (0: any age).
  final int minChildAge;

  /// Children younger than this stay free; up to [childHalfTo] they pay the
  /// child rate (half, unless the suite has its own); older, as adults.
  final int childFreeBelow;
  final int childHalfTo;

  /// What one adult alone pays on top of the per-person rate (0.25 = 25%).
  final double singleSupplement;

  final String id;
  final String name;
  final String place;
  final String country;

  /// A photograph of [place] itself, for where lodges are browsed by place.
  final String? placePhoto;
  final String tagline;

  /// What kind of place it is, in two or three words: "Safari lodge".
  final String style;

  /// One line on what full board means here, in this lodge's own terms.
  final String promise;

  /// The heading over [story], and over [dayRhythm].
  final String storyTitle;
  final String rhythmTitle;
  final String story;

  /// What a free morning or afternoon looks like here.
  final String leisure;
  final List<String> photos;
  final List<StaySeason> seasons;
  final List<Suite> suites;
  final List<Inclusion> included;
  final List<(String, String)> dayRhythm;
  final List<StayExperience> experiences;
  final List<StayExtra> extras;
  final List<StayOffer> offers;
  final List<(String, String)> goodToKnow;

  /// Conservation contribution per night, charged on top of the rate.
  final double levyAdult;
  final double levyChild;

  /// The hold fee: paid now, credited to the stay, while LuxSav secures it
  /// (or finds the closest alternatives). The balance follows confirmation.
  final double deposit;

  /// The hold as a share of the stay (10 = 10%), used instead of [deposit]
  /// when set.
  final double depositPercent;

  /// The hold for a stay costing [total].
  double holdFor(double total) => depositPercent > 0
      ? (total * depositPercent / 100 * 100).roundToDouble() / 100
      : deposit;
  final int minNights;
  final String? offeredBy;

  /// A design sample: shown with a "Preview" mark and never booked.
  final bool sample;

  /// The lowest per-person-sharing rate of the year, for "from".
  double get fromPrice => suites
      .where((s) => s.basis == RateBasis.perPerson)
      .expand((s) => s.rates.values)
      .fold(double.infinity, (a, b) => b < a ? b : a);

  /// Each room once (a Gwango chalet sold room only, with breakfast or full
  /// board is one room): the plan priced per person from the least, else
  /// its first.
  List<Suite> get roomTypes {
    final byRoom = <String, List<Suite>>{};
    for (final x in suites) {
      (byRoom[x.roomName] ??= []).add(x);
    }
    return [
      for (final plans in byRoom.values)
        (plans.where((x) => x.basis == RateBasis.perPerson).toList()
                  ..sort((a, b) => a.fromRate.compareTo(b.fromRate)))
                .firstOrNull ??
            plans.first,
    ];
  }

  /// Whether rooms here come with a choice of meal plan.
  bool get hasMealPlans => suites.any((x) => x.plan?.isNotEmpty ?? false);

  StaySeason seasonOn(DateTime day) =>
      seasons.firstWhere((s) => s.covers(day), orElse: () => seasons.last);

  /// Whether [query] names this lodge or where it is.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      name,
      place,
      country,
      style,
    ].any((t) => t.toLowerCase().contains(q));
  }
}

/// Peak, High, Mid…: a name and the days of the year it covers, any year.
class StaySeason {
  const StaySeason(this.id, this.name, this.ranges, {this.green = false});

  final String id;
  final String name;

  /// (from month, from day, to month, to day); a range may cross New Year.
  final List<(int, int, int, int)> ranges;

  /// The quiet months the lodges discount (Stay 3, pay 2…).
  final bool green;

  bool covers(DateTime d) {
    final k = d.month * 100 + d.day;
    for (final (fm, fd, tm, td) in ranges) {
      final a = fm * 100 + fd, b = tm * 100 + td;
      if (a <= b ? (k >= a && k <= b) : (k >= a || k <= b)) return true;
    }
    return false;
  }
}

enum RateBasis { perPerson, perUnit }

class Suite {
  const Suite({
    required this.id,
    required this.name,
    required this.summary,
    required this.photo,
    required this.basis,
    required this.rates,
    required this.sleeps,
    required this.features,
    this.size,
    this.bed,
    this.maxAdults = 2,
    this.units,
    this.privileges = const [],
    this.photos = const [],
    this.amenities = const [],
    this.roomId,
    this.childRates,
    this.extraAdultsAfter,
    this.extraAdultRates = const {},
    this.singleRates,
    this.roomType,
    this.plan,
  });

  final String id;

  /// The portal's room id: what a booking selects.
  final int? roomId;

  /// Season id → what a child paying the child rate pays a night; null: half.
  final Map<String, double>? childRates;

  /// Adults after this many pay [extraAdultRates] instead (a house or camp
  /// priced for its first few adults).
  final int? extraAdultsAfter;
  final Map<String, double> extraAdultRates;

  /// What one adult alone pays a night, by season, where the lodge prices a
  /// single guest itself rather than with the stay's supplement.
  final Map<String, double>? singleRates;

  /// The room this is and the meal plan it comes with (Gwango's Bush Chalet,
  /// bed and breakfast): rooms of one type are shown once, their plans as
  /// options. Null for a suite sold one way only.
  final String? roomType;
  final String? plan;

  /// The room a guest sees: its type, else its own name.
  String get roomName => (roomType?.isNotEmpty ?? false) ? roomType! : name;
  final String name;
  final String summary;
  final String photo;
  final RateBasis basis;

  /// Season id → USD. Per person sharing per night, or per unit per night.
  final Map<String, double> rates;
  final int sleeps;
  final int maxAdults;
  final String? size;
  final String? bed;
  final int? units;
  final List<String> features;

  /// What this suite adds to the lodge's inclusions (a private vehicle…).
  final List<String> privileges;

  /// More photographs of the suite, after [photo].
  final List<String> photos;

  /// Everything in the suite, grouped: ("Bathroom", ["Rain shower", …]).
  final List<(String, List<String>)> amenities;

  List<String> get gallery => [
    photo,
    for (final p in photos)
      if (p != photo) p,
  ];

  /// The lowest nightly rate of the year.
  double get fromRate => rates.values.reduce((a, b) => a < b ? a : b);
}

class Inclusion {
  const Inclusion(this.icon, this.title, this.detail);
  final IconData icon;
  final String title;
  final String detail;
}

enum DaySlot { morning, afternoon, evening }

/// Something guests do at the lodge at no extra cost, chosen day by day.
class StayExperience {
  const StayExperience({
    required this.id,
    required this.title,
    required this.detail,
    required this.photo,
    required this.slots,
    required this.duration,
    this.minAge = 0,
    this.oncePerStay = false,
  });

  final String id;
  final String title;
  final String detail;
  final String photo;
  final Set<DaySlot> slots;
  final String duration;
  final int minAge;

  /// Included once (the Falls tour, the river cruise); more on request.
  final bool oncePerStay;
}

enum ExtraUnit { perStay, perPerson, perNight, perBooking }

/// Paid on top of the inclusive rate: a private vehicle, a helicopter…
class StayExtra {
  const StayExtra({
    required this.id,
    required this.title,
    required this.detail,
    required this.price,
    required this.unit,
    required this.icon,
    this.photo,
    this.maxCount = 1,
  });

  final String id;
  final String title;
  final String detail;
  final double price;
  final ExtraUnit unit;
  final IconData icon;
  final String? photo;

  /// How many can be added (private cruises: one per night…).
  final int maxCount;
}

enum OfferKind { payLess, honeymoon }

class StayOffer {
  const StayOffer({
    required this.id,
    required this.title,
    required this.detail,
    required this.kind,
    this.stay = 0,
    this.pay = 0,
    this.greenOnly = false,
    this.notPeak = false,
    this.perPersonOnly = true,
  });

  final String id;
  final String title;
  final String detail;
  final OfferKind kind;

  /// Stay [stay] nights, pay [pay].
  final int stay;
  final int pay;
  final bool greenOnly;
  final bool notPeak;
  final bool perPersonOnly;
}

/// Who is coming: adults, and each child's age (the lodges price by age).
class StayParty {
  const StayParty({this.adults = 2, this.childAges = const []});

  final int adults;
  final List<int> childAges;

  int get size => adults + childAges.length;
  int get youngest =>
      childAges.isEmpty ? 99 : childAges.reduce((a, b) => a < b ? a : b);

  StayParty copyWith({int? adults, List<int>? childAges}) => StayParty(
    adults: adults ?? this.adults,
    childAges: childAges ?? this.childAges,
  );
}

/// One night of the stay and what it costs.
class NightLine {
  const NightLine(this.date, this.season, this.amount);
  final DateTime date;
  final StaySeason season;
  final double amount;
}

/// The price of a suite for some nights and a party, worked out the way the
/// lodges' rate sheets say: children 0–5 free, 6–16 half, a lone adult pays
/// a 50% single supplement; the levy per head per night; the best offer the
/// dates qualify for, and the honeymoon offer on top when asked.
class StayQuote {
  StayQuote._({
    required this.nights,
    required this.offer,
    required this.offerSaving,
    required this.honeymoonSaving,
    required this.levy,
    required this.singleSupplement,
    required this.fits,
  });

  final List<NightLine> nights;
  final StayOffer? offer;
  final double offerSaving;
  final double honeymoonSaving;
  final double levy;
  final bool singleSupplement;

  /// False when the party is too big for the suite, or a child is younger
  /// than the lodge takes.
  final bool fits;

  double get rooms => nights.fold(0, (a, n) => a + n.amount);
  double get total => rooms - offerSaving - honeymoonSaving + levy;

  static StayQuote of(
    LuxStay stay,
    Suite suite,
    DateTime checkIn,
    int nightCount,
    StayParty party, {
    bool honeymoon = false,
  }) {
    // The same sum as the portal's LuxStayQuote, which the booking charges.
    final halfChildren = party.childAges
        .where((a) => a >= stay.childFreeBelow && a <= stay.childHalfTo)
        .length;
    final adultChildren = party.childAges
        .where((a) => a > stay.childHalfTo)
        .length;
    final paying = party.adults + adultChildren;
    final single =
        suite.basis == RateBasis.perPerson &&
        party.adults == 1 &&
        halfChildren + adultChildren == 0;
    final fits =
        party.size <= suite.sleeps &&
        paying <= suite.maxAdults &&
        party.childAges.every((a) => a >= stay.minChildAge);
    final after = suite.extraAdultsAfter ?? paying;

    final nights = <NightLine>[];
    for (var i = 0; i < nightCount; i++) {
      final d = DateTime(checkIn.year, checkIn.month, checkIn.day + i);
      final s = stay.seasonOn(d);
      final r = suite.rates[s.id] ?? 0;
      final extra = suite.extraAdultRates[s.id] ?? r;
      final child = suite.childRates?[s.id] ?? r * 0.5;
      final amount = suite.basis == RateBasis.perUnit
          ? r
          : single
          ? (suite.singleRates?[s.id] ?? r * (1 + stay.singleSupplement))
          : r * (paying < after ? paying : after) +
                extra * (paying > after ? paying - after : 0) +
                child * halfChildren;
      nights.add(NightLine(d, s, amount));
    }

    // The best "stay N, pay M" the dates allow: the cheapest nights are free.
    StayOffer? best;
    var bestSaving = 0.0;
    for (final o in stay.offers.where((o) => o.kind == OfferKind.payLess)) {
      if (o.perPersonOnly && suite.basis != RateBasis.perPerson) continue;
      if (nightCount < o.stay) continue;
      if (o.greenOnly && !nights.every((n) => n.season.green)) continue;
      if (o.notPeak && nights.any((n) => n.season.id == 'peak')) continue;
      final free = (nightCount ~/ o.stay) * (o.stay - o.pay);
      final cheapest = [for (final n in nights) n.amount]..sort();
      final saving = cheapest.take(free).fold(0.0, (a, b) => a + b);
      if (saving > bestSaving) {
        best = o;
        bestSaving = saving;
      }
    }

    // Honeymoon: two adults on their own; one pays half, on what is left
    // after the offer, so a quarter of the suite comes off.
    var honey = 0.0;
    if (honeymoon &&
        stay.offers.any((o) => o.kind == OfferKind.honeymoon) &&
        suite.basis == RateBasis.perPerson &&
        party.adults == 2 &&
        party.childAges.isEmpty &&
        nightCount >= stay.minNights) {
      honey = (nights.fold(0.0, (a, n) => a + n.amount) - bestSaving) * 0.25;
    }

    final levy =
        nightCount *
        ((party.adults + adultChildren) * stay.levyAdult +
            (party.childAges.length - adultChildren) * stay.levyChild);

    return StayQuote._(
      nights: nights,
      offer: best,
      offerSaving: bestSaving,
      honeymoonSaving: honey,
      levy: levy,
      singleSupplement: single,
      fits: fits,
    );
  }
}

/// What the stay is for. A honeymoon can carry the lodge's offer; the others
/// tell the lodge what to prepare.
enum StayOccasion { none, honeymoon, anniversary, birthday, proposal, family }

/// How the traveller goes about it. [hold]: the hold fee now, credited to
/// the stay, while LuxSav does all it can to secure it or find the closest
/// alternatives. [full]: the request goes through as it is with nothing paid
/// yet, and the whole stay is paid within [StayDraft.hoursToSettle] hours of
/// it being confirmed.
enum StayPayment { full, hold }

/// A stay being put together, carried from one step of the booking path to
/// the next: dates, party, suite, occasion, each day, extras, how to pay.
class StayDraft {
  StayDraft({
    required this.stay,
    required this.suite,
    required this.checkIn,
    required this.nights,
    required this.party,
    this.occasion = StayOccasion.none,
    this.note = '',
    this.payment = StayPayment.hold,
    StayPlan? plan,
  }) : plan = plan ?? StayPlan();

  final LuxStay stay;
  final Suite suite;
  final DateTime checkIn;
  final int nights;
  final StayParty party;
  StayOccasion occasion;

  /// Anything the lodge should know (a diet, a surprise).
  String note;
  StayPayment payment;
  final StayPlan plan;

  DateTime get checkOut =>
      DateTime(checkIn.year, checkIn.month, checkIn.day + nights);

  /// The lodge's honeymoon offer: two adults on their own, in a suite
  /// priced per person.
  bool get honeymoonEligible =>
      stay.offers.any((o) => o.kind == OfferKind.honeymoon) &&
      party.adults == 2 &&
      party.childAges.isEmpty &&
      suite.basis == RateBasis.perPerson &&
      nights >= stay.minNights;

  StayQuote get quote => StayQuote.of(
    stay,
    suite,
    checkIn,
    nights,
    party,
    honeymoon: occasion == StayOccasion.honeymoon,
  );

  double get extras => plan.extrasTotal(stay, party, nights);
  double get total => quote.total + extras;

  /// The parts of [day] there is time for: arrival has the afternoon and
  /// evening, departure the morning, the days between all three.
  List<DaySlot> slotsOn(int day) => day == 0
      ? const [DaySlot.afternoon, DaySlot.evening]
      : day == nights
      ? const [DaySlot.morning]
      : DaySlot.values;

  /// Whether the party may do [e] at all (its youngest is old enough).
  bool allows(StayExperience e) => e.minAge == 0 || party.youngest >= e.minAge;

  /// Fills every part of the stay still at leisure with something the rate
  /// includes, spread over the dates: nothing twice in a day, nothing
  /// repeated while something else is untried, the once-per-stay ones once.
  /// What the traveller chose by hand is kept; what an earlier touch placed
  /// is dealt again, differently for each [turn]. Returns how many it placed.
  int magicTouch({int turn = 0}) {
    plan.placed
      ..forEach(plan.picks.remove)
      ..clear();
    final used = <String, int>{};
    for (final id in plan.picks.values) {
      used[id] = (used[id] ?? 0) + 1;
    }
    final all = stay.experiences;
    for (var day = 0; day <= nights; day++) {
      for (final slot in slotsOn(day)) {
        if (plan.picks.containsKey((day, slot))) continue;
        final today = {for (final s in DaySlot.values) ?plan.picks[(day, s)]};
        final options = [
          for (var i = 0; i < all.length; i++)
            if (all[i].slots.contains(slot) &&
                allows(all[i]) &&
                !today.contains(all[i].id) &&
                !(all[i].oncePerStay && (used[all[i].id] ?? 0) > 0))
              i,
        ];
        if (options.isEmpty) continue;
        int rank(int i) => (i + turn) % all.length;
        options.sort((a, b) {
          final least = (used[all[a].id] ?? 0).compareTo(used[all[b].id] ?? 0);
          if (least != 0) return least;
          // The ones a stay has only once are what people come for.
          final once =
              (all[b].oncePerStay ? 1 : 0) - (all[a].oncePerStay ? 1 : 0);
          return once != 0 ? once : rank(a).compareTo(rank(b));
        });
        final id = all[options.first].id;
        plan.picks[(day, slot)] = id;
        plan.placed.add((day, slot));
        used[id] = (used[id] ?? 0) + 1;
      }
    }
    return plan.placed.length;
  }

  /// How long there is to pay once the stay is confirmed.
  static const hoursToSettle = 24;

  /// Whether a hold is offered: the lodge has a hold fee below the total.
  bool get canHold => hold > 0 && hold < total;

  /// The hold fee for this stay: fixed, or a share of the total.
  double get hold => stay.holdFor(total);

  /// What is paid now: the hold fee, or nothing for a full request.
  double get dueWithRequest =>
      payment == StayPayment.hold && canHold ? hold : 0;

  /// What is paid once the stay is confirmed.
  double get balance => total - dueWithRequest;
}

/// What the traveller chose for each day, and the extras they added.
class StayPlan {
  StayPlan();

  /// (day index, slot) → experience id; absent = at leisure.
  final Map<(int, DaySlot), String> picks = {};

  /// The picks "Magic touch" made, as opposed to the traveller's own.
  final Set<(int, DaySlot)> placed = {};

  /// Extra id → how many.
  final Map<String, int> extras = {};

  double extrasTotal(LuxStay stay, StayParty party, int nights) {
    var t = 0.0;
    for (final e in stay.extras) {
      final n = extras[e.id] ?? 0;
      if (n == 0) continue;
      t +=
          n *
          switch (e.unit) {
            ExtraUnit.perStay || ExtraUnit.perBooking => e.price,
            ExtraUnit.perPerson => e.price * party.size,
            ExtraUnit.perNight => e.price * nights,
          };
    }
    return t;
  }
}
