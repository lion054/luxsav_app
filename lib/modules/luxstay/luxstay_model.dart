import 'package:flutter/material.dart';

/// A fully inclusive (full board) luxury stay, shaped like the contracts the
/// lodges send us: seasons, suites priced per person sharing or per unit, a
/// child policy, a conservation levy, what the rate includes, the
/// experiences guests choose from each day, paid extras, and offers.
///
/// Design preview only: one sample lives in the app ([LuxStaySample]); in
/// phase 2 the portal sends these and this model reads them.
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
    this.minNights = 2,
    this.offeredBy,
    this.sample = false,
  });

  final String id;
  final String name;
  final String place;
  final String country;
  final String tagline;
  final String story;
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
  final int minNights;
  final String? offeredBy;

  /// A design sample: shown with a "Preview" mark and never booked.
  final bool sample;

  /// The lowest per-person-sharing rate of the year, for "from".
  double get fromPrice => suites
      .where((s) => s.basis == RateBasis.perPerson)
      .expand((s) => s.rates.values)
      .fold(double.infinity, (a, b) => b < a ? b : a);

  StaySeason seasonOn(DateTime day) =>
      seasons.firstWhere((s) => s.covers(day), orElse: () => seasons.last);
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
  });

  final String id;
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

  /// False when the party is too big for the suite.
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
    final adultsPaying = party.adults;
    final halfChildren = party.childAges.where((a) => a >= 6 && a <= 16).length;
    final adultChildren = party.childAges.where((a) => a > 16).length;
    final single =
        suite.basis == RateBasis.perPerson &&
        party.adults == 1 &&
        halfChildren + adultChildren == 0;
    final fits =
        party.size <= suite.sleeps &&
        party.adults + adultChildren <= suite.maxAdults;

    final nights = <NightLine>[];
    for (var i = 0; i < nightCount; i++) {
      final d = DateTime(checkIn.year, checkIn.month, checkIn.day + i);
      final s = stay.seasonOn(d);
      final r = suite.rates[s.id] ?? 0;
      final amount = suite.basis == RateBasis.perUnit
          ? r
          : single
          ? r * 1.5
          : r * (adultsPaying + adultChildren) + r * 0.5 * halfChildren;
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

/// What the traveller chose for each day, and the extras they added.
class StayPlan {
  StayPlan();

  /// (day index, slot) → experience id; absent = at leisure.
  final Map<(int, DaySlot), String> picks = {};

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
